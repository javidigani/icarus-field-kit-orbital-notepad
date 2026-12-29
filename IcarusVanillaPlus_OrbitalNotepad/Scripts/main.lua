-- IcarusVanillaPlus_OrbitalNotepad
-- Adds a TO-DO LIST button to the Orbital Exchange screen. It opens a plain text notepad
-- that every player with this mod can read and change. The server keeps one list for each
-- prospect, so the same mod folder goes on the players' PCs and on the server.

local Renamed = require("renamed")
if Renamed.oldCopyIsOn(debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]") or ".") then
    print("[IcarusVanillaPlus_OrbitalNotepad] " .. Renamed.MESSAGE .. "\n")
    return
end

local Tracker = require("tracker")
local Notes = require("notes")
local Client = require("client")
local Server = require("server")
local Chat = require("chat")
local Store = require("store")
local Exchange = require("exchange")
local Window = require("window")
local UI = require("ui")

local SLOW_SECONDS = 0.2        -- how often to read the text box and the shared text
local ASK_SECONDS = 1.5         -- how often to ask the server for changes while the window is open
local NO_ANSWER_SECONDS = 3       -- after this long, the server probably doesn't have the mod
local SERVER_START_MS = 1000

local function log(msg) print("[IcarusVanillaPlus_OrbitalNotepad] " .. msg .. "\n") end
for _, part in ipairs({ Tracker, Client, Server, Chat, Store, Exchange, Window, UI, require("fonts"), require("keep") }) do part.log = log end

local source = debug.getinfo(1, "S").source:gsub("^@", "")
Store.folder = source:match("^(.*)[/\\][Ss]cripts[/\\]") or "."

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

local world = nil
local note = nil                -- the list of this prospect; kept after closing, so unsaved text is not lost
local exchange = nil            -- path of the exchange whose screen was last open
local screenWasOpen = false
local firstAsk = nil            -- when the server was first asked in this world
local nextAsk, nextSlow = 0, 0
local wantClose = false
local lastStatus = nil

local function sender(pc) return function(text) Client.save(pc, exchange, text) end end

-- Brings the note up to date with the server's last answer.
local function updateNote(pc, now)
    local text = Client.text()
    if not text then return end
    if not note then note = Notes.new(text) end
    note:update(text, now, sender(pc))
end

local function show(now) Window.show(note, now - firstAsk > NO_ANSWER_SECONDS) end

local function closeWindow(pc, why)
    if note then
        if Window.alive() then note.draft = Window.text() or note.draft end
        note:save(os.clock(), sender(pc))
    end
    Window.close()
    log("notepad closed (" .. why .. ")")
end

local function openWindow(pc, screen, now)
    updateNote(pc, now)
    Window.open(pc, Exchange.model(screen))
    show(now)
    nextAsk, nextSlow, lastStatus = now, now, nil
    log("notepad opened")
end

local function updateWindow(pc, now)
    if now >= nextAsk then
        nextAsk = now + ASK_SECONDS
        Client.ask(pc, exchange)
    end
    -- Before updateNote(), so that a change from someone else never replaces fresh typing.
    if note then note.draft = Window.text() or note.draft end
    updateNote(pc, now)
    show(now)
    local status = note and note:status() or "no answer yet"
    if status ~= lastStatus then lastStatus = status; log("status: " .. status) end
end

local function tick()
    local pc = localController()
    if not pc then return end
    local w = pc:GetWorld()
    local address = valid(w) and w:GetAddress() or nil
    if address ~= world then
        world, note, exchange, screenWasOpen, firstAsk = address, nil, nil, false, nil
        Window.forget()
        Exchange.forget()
        Client.forget()
        if address then Exchange.onWorld() end
    end
    if not address then return end

    local now = os.clock()
    local screen, clicked = Exchange.update(pc, Window.isOpen())
    -- Ask as soon as the screen opens, so the answer is usually there before the click.
    if screen and not screenWasOpen then
        exchange = Exchange.actorPath(screen)
        if exchange then
            firstAsk = firstAsk or now
            Client.ask(pc, exchange)
        end
    end
    screenWasOpen = screen ~= nil
    if Window.isOpen() then
        if not Window.alive() then
            Window.forget()
            closeWindow(pc, "the game removed it")
        elseif not screen or wantClose then
            closeWindow(pc, screen and "Esc" or "exchange closed")
        else
            local action = Window.clicked()
            if action or now >= nextSlow then
                nextSlow = now + SLOW_SECONDS
                updateWindow(pc, now)
            end
            if action == "close" then
                closeWindow(pc, "button")
            elseif action == "save" and note then
                note:save(now, sender(pc))
                -- Right away: the text box is read back as typing, and saving can add lines to the draft.
                show(now)
            end
        end
    elseif clicked and exchange then
        openWindow(pc, screen, now)
    elseif note and now >= nextSlow then
        -- A write can still be on its way after the window closed.
        nextSlow = now + SLOW_SECONDS
        updateNote(pc, now)
    end
    wantClose = false
end

local lastError = nil
local function safeTick()
    local ok, err = pcall(tick)
    err = not ok and tostring(err) or nil
    if err and err ~= lastError then log("error: " .. err) end
    lastError = err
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

log("loaded")
