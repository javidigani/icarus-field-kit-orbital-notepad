-- IcarusVanillaPlus_OrbitalNotepad
-- A to-do list with tasks for yourself and tasks for everyone on the server. A TO-DO LIST button
-- on the Orbital Exchange screen opens it, and the open tasks stay on the screen while you play.
-- The server keeps the tasks for everyone, so the same mod folder goes on the players' PCs and on
-- the server. A player's own tasks never leave their PC.
-- Settings are in IcarusVanillaPlus_OrbitalNotepad_settings.txt in ue4ss\Mods (options.lua).

local Renamed = require("renamed")
if Renamed.oldCopyIsOn(debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]") or ".") then
    print("[IcarusVanillaPlus_OrbitalNotepad] " .. Renamed.MESSAGE .. "\n")
    return
end

local OPTIONS = {
    { "HUD", true, "false keeps the tasks off the screen; the list on the exchange still works" },
    { "KEY", "F6", "The key that hides and shows the tasks on the screen: F1-F12 or a letter (UE4SS opens its console with F10)" },
    { "MAX_ROWS", 8, "Most tasks shown on the screen at once; the rest is counted as \"+N more\"" },
    { "LEFT", false, "true shows the tasks at the left edge of the screen instead of the right" },
    { "TOP", 24, "How far down the tasks start, in percent of the screen's height" },
}

local Tracker = require("tracker")
local Notes = require("notes")
local Tasks = require("tasks")
local Client = require("client")
local Server = require("server")
local Chat = require("chat")
local Store = require("store")
local Exchange = require("exchange")
local Window = require("window")
local Hud = require("hud")
local Bar = require("bar")
local Options = require("options")
local UI = require("ui")

local SLOW_SECONDS = 0.2        -- how often to look for changes in the tasks
local ASK_SECONDS = 1.5         -- how often to ask the server while the window is open
local NO_ANSWER_SECONDS = 3     -- after this long, the server probably doesn't have the mod
local FIRST_ASK_SECONDS = 5     -- how often to ask in a new world until the server answers...
local FIRST_ASKS = 6            -- ...and how many times. After that, only at an exchange.
local CHECK_SECONDS = 60        -- the server tells about changes by itself; this is in case one got lost
local RETRY_SECONDS = 10        -- how long to wait after the server didn't take a change
local SERVER_START_MS = 1000

local function log(msg) print("[IcarusVanillaPlus_OrbitalNotepad] " .. msg .. "\n") end
for _, part in ipairs({ Tracker, Client, Server, Chat, Store, Exchange, Window, Hud, Options, UI,
    require("fonts"), require("keep") }) do part.log = log end

local source = debug.getinfo(1, "S").source:gsub("^@", "")
Store.folder = source:match("^(.*)[/\\][Ss]cripts[/\\]") or "."

local cfg = Options.load(Store.folder, OPTIONS)
local place = { rows = math.max(1, math.floor(cfg.MAX_ROWS)), left = cfg.LEFT, top = cfg.TOP }

local valid = UI.valid

-- The engine object lives as long as the game, so it is safe to keep. Everything else is
-- looked up again on each use, because the game frees objects on its own.
-- A dedicated server has no local player, so there only the server half does anything.
local engine = nil
local function localController()
    if not valid(engine) then engine = FindFirstOf("GameEngine") end
    if not valid(engine) then return nil end
    local ok, pc = pcall(function() return engine.GameViewport.GameInstance.LocalPlayers[1].PlayerController end)
    return ok and valid(pc) and pc or nil
end

local hudOn = true              -- switched with the key
local world = nil
local note = nil                -- the tasks for everyone, with changes that are not saved yet
local mineProblem = nil         -- why the player's own tasks can't be used in this world
local exchange = nil            -- path of the exchange whose screen was last open
local screenWasOpen = false
local firstAsk = nil            -- when an exchange was first opened in this world
local asks = 0                  -- how often the server was asked in this world
local nextAsk, nextSlow, retryAt = 0, 0, 0
local typed = ""                -- what was left in the line when the window closed
local problem = nil             -- why the last button did nothing
local wantClose, wantSwitch = false, false
local lastStatus = nil

local function sender(pc) return function(text) Client.save(pc, exchange, text) end end

local function ask(pc, now, wait)
    nextAsk = now + wait
    if Client.ask(pc, exchange) then asks = asks + 1 end
end

-- The player's own list, or nil. A damaged file is only reported once.
local function myList(pc)
    if mineProblem then return nil end
    local known, prospect = pcall(UI.prospect, pc)
    if not known then return nil end            -- still loading
    local ok, list = pcall(function() return Store.mine:get(prospect) end)
    if ok then return list, prospect end
    mineProblem = "Your own tasks can't be read. UE4SS.log says why."
    log("error: " .. tostring(list))
end

-- Brings the tasks for everyone up to date with the server's last answer, and saves changes.
local function updateNote(pc, now)
    local text = Client.text()
    if not text then return end
    if not note then note = Notes.new(text) end
    local failed = note.failed
    note:update(text, now, sender(pc))
    if note.failed and not failed then retryAt = now + RETRY_SECONDS end
    if not note.failed or now >= retryAt then note:save(now, sender(pc)) end
end

-- change: gets the text of a list and returns the new text.
local function changeMine(pc, change)
    local list, prospect = myList(pc)
    if not list then problem = "Your own tasks can't be changed right now."; return false end
    local text = change(list.text)
    if #text > Notes.MAX_BYTES and #text > #list.text then problem = "full"; return false end
    local ok, err = pcall(function() Store.mine:set(prospect, list.rev, text) end)
    if ok then return true end
    problem = "Your own tasks could not be saved. UE4SS.log says why."
    log("error: " .. tostring(err))
    return false
end

local function changeEveryone(pc, now, change)
    if not note then problem = "no answer"; return false end
    local text = change(note.draft)
    if #text > Notes.MAX_BYTES and #text > #note.draft then problem = "full"; return false end
    note.draft = text
    note:save(now, sender(pc))
    updateNote(pc, now)         -- alone or as the host, the answer is already there
    return true
end

local PROBLEMS = {
    full = "This list is full. Remove ticked tasks first.",
    long = "That task is too long. Use up to " .. Tasks.MAX_BYTES .. " characters.",
    ["no answer"] = "The server hasn't sent the tasks for everyone yet.",
}
local STATUS = {
    saved = { "Tick a task when it's done.", UI.MUTED },
    unsaved = { "Saving...", UI.CREAM },
    changed_by_other = { "Saving...", UI.CREAM },
    saving = { "Saving...", UI.CREAM },
    failed = { "The server didn't take the change. Trying again soon.", UI.RED },
    too_long = { PROBLEMS.full, UI.RED },
}

local function show(pc, now)
    local list = myList(pc)
    local mine, everyone = { tasks = Tasks.parse(list and list.text or "") }, { tasks = {} }
    if mineProblem then
        mine.notice = mineProblem
    elseif #mine.tasks == 0 then
        mine.notice = "Nothing yet. Only you see these tasks."
    end
    if note then
        everyone.tasks = Tasks.parse(note.draft)
        if #everyone.tasks == 0 then everyone.notice = "Nothing yet. All players see these tasks and can tick them." end
    elseif now - firstAsk > NO_ANSWER_SECONDS then
        everyone.notice = "This server doesn't have the Orbital Notepad mod, so only your own tasks work here."
    else
        everyone.notice = "Loading..."
    end
    local status = note and note:status() or "saved"
    local text, color = table.unpack(STATUS[status])
    if problem then text, color = PROBLEMS[problem] or problem, UI.RED end
    local stamp = table.concat({ list and list.text or "", mine.notice or "", note and note.draft or "", everyone.notice or "" }, "\0")
    Window.show(mine, everyone, stamp, note ~= nil, text, color)
    status = note and status or "no answer yet"
    if status ~= lastStatus then lastStatus = status; log("status: " .. status) end
end

local function closeWindow(why)
    if Window.alive() then typed = Window.typed() end
    Window.close()
    log("list closed (" .. why .. ")")
end

local function openWindow(pc, screen, now)
    updateNote(pc, now)
    Window.open(pc, Exchange.model(screen))
    Window.setTyped(typed)
    problem, lastStatus = nil, nil
    show(pc, now)
    nextAsk, nextSlow = now, now
    log("list opened")
end

local function add(pc, now, forEveryone)
    local text = Window.typed()
    if not text:find("%S") then Window.setTyped(""); return end
    local added = false
    if Tasks.tooLong(text) then
        problem = "long"
    else
        local function change(list) return Tasks.add(list, text) end
        if forEveryone then added = changeEveryone(pc, now, change) else added = changeMine(pc, change) end
    end
    -- Not added: the text stays, but on one line, because a new line in it counts as Enter.
    Window.setTyped(added and "" or (text:gsub("%s*\n%s*", " ")))
end

local function act(pc, now, action, name, index, task)
    problem = nil
    if action == "add mine" or action == "add everyone" then
        add(pc, now, action == "add everyone")
    elseif action == "tick" then
        local function change(list) return Tasks.toggle(list, index, task) end
        if name == "mine" then changeMine(pc, change) else changeEveryone(pc, now, change) end
    elseif action == "clear" then
        changeMine(pc, Tasks.clearDone)
        if note then changeEveryone(pc, now, Tasks.clearDone) end
    end
end

local function updateWindow(pc, screen, now)
    if not Window.alive() then
        Window.forget()
        return closeWindow("the game removed it")
    end
    if not screen or wantClose then return closeWindow(screen and "Esc" or "exchange closed") end
    local action, name, index, task = Window.action()
    if action == "close" then return closeWindow("button") end
    if action then act(pc, now, action, name, index, task) end
    if action or now >= nextSlow then
        nextSlow = now + SLOW_SECONDS
        if now >= nextAsk then ask(pc, now, ASK_SECONDS) end
        updateNote(pc, now)
        show(pc, now)
    end
end

-- The tasks on the screen while playing. They are hidden in menus and while the player is dead.
local function updateHud(pc)
    if not cfg.HUD then return end
    if not hudOn or pc.bShowMouseCursor == true or not valid(pc.Pawn) then return Hud.hide() end
    local list = myList(pc)
    local mine, everyone = list and list.text or "", note and note.draft or ""
    Hud.show(pc, Tasks.open(mine), Tasks.open(everyone), mine .. "\0" .. everyone, place, cfg.KEY)
end

local function tick()
    local pc = localController()
    if not pc then return end
    local w = pc:GetWorld()
    local address = valid(w) and w:GetAddress() or nil
    if address ~= world then
        world, note, mineProblem, exchange, screenWasOpen, firstAsk = address, nil, nil, nil, false, nil
        asks, nextAsk, retryAt, typed = 0, 0, 0, ""
        Window.forget()
        Hud.forget()
        Exchange.forget()
        Client.forget()
        if address then Exchange.onWorld() end
    end
    if not address then return end

    if wantSwitch then
        wantSwitch, hudOn, nextSlow = false, not hudOn, 0
        log("tasks on the screen " .. (hudOn and "on" or "off"))
    end
    local now = os.clock()
    local screen, clicked = Exchange.update(pc, Window.isOpen())
    -- Ask as soon as the screen opens, so the answer is usually there before the click.
    if screen and not screenWasOpen then
        exchange = Exchange.actorPath(screen)
        firstAsk = firstAsk or now
        ask(pc, now, CHECK_SECONDS)
    end
    screenWasOpen = screen ~= nil
    if Window.isOpen() then
        updateWindow(pc, screen, now)
    elseif clicked then
        openWindow(pc, screen, now)
    elseif now >= nextSlow then
        nextSlow = now + SLOW_SECONDS
        -- On the title screen and while loading there is no prospect to ask about yet.
        if now >= nextAsk and valid(pc.Pawn) and pcall(UI.prospect, pc) then
            if Client.text() then
                ask(pc, now, CHECK_SECONDS)
            elseif asks < FIRST_ASKS then
                ask(pc, now, FIRST_ASK_SECONDS)
            end
        end
        updateNote(pc, now)
        updateHud(pc)
    end
    wantClose = false
end

local lastError = nil
local function safeTick()
    local ok, err = pcall(tick)
    err = not ok and tostring(err) or nil
    if err and err ~= lastError then log("error: " .. err) end
    lastError = err
    Bar.tell(cfg.HUD and cfg.KEY or "", Hud.isShown())
end

Client.start()
LoopInGameThreadWithDelay(SERVER_START_MS, function() Server.start(); Chat.start() end)
if EngineTickAvailable then
    LoopInGameThreadAfterFrames(1, safeTick)
else
    LoopInGameThreadWithDelay(16, safeTick)
end

-- Runs outside the game thread, so it only leaves a mark for the next tick.
-- A dedicated server may have no keyboard to listen to.
pcall(RegisterKeyBind, Key.ESCAPE, function() wantClose = true end)
if cfg.HUD and Key[cfg.KEY] then
    pcall(RegisterKeyBind, Key[cfg.KEY], function() wantSwitch = true end)
elseif cfg.HUD then
    log("unknown KEY in the settings: " .. cfg.KEY)
end

log("loaded")
