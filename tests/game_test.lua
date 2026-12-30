-- Runs the whole mod against a stand-in for the game: a server that answers late,
-- a second player and an Orbital Exchange screen. It checks the flow, not how the game draws it.
package.path = "IcarusVanillaPlus_OrbitalNotepad/Scripts/?.lua;" .. package.path

local objects, serial, time = {}, 0, 0
os.clock = function() return time end
FName = function(s) return { ToString = function() return s end } end
FText = FName
local methods = {}
local function object(class, path, fields)
    serial = serial + 1
    path = path or ("/T." .. class .. "_" .. serial)
    local o = fields or {}
    o.class_, o.path_, o.id_, o.children = class, path, serial, {}
    objects[path] = o
    return setmetatable(o, { __index = function(_, k) return methods[k] end })
end
local function noop() end
for _, k in ipairs({ "SetColorAndOpacity", "SetFont", "SetBrushColor", "SetPadding", "SetSize", "SetWidthOverride",
    "SetHeightOverride", "SetVerticalAlignment", "SetHorizontalAlignment", "SetAnchors", "SetAlignment", "SetAutoSize",
    "SetHintText", "SetClipping", "SetKeyboardFocus", "SetPosition", "SetOffsets" }) do methods[k] = noop end
function methods:IsValid() return objects[self.path_] == self end
function methods:GetFullName() return self.class_ .. " " .. self.path_ end
function methods:GetClass() local c = self.class_; return object("Class", "/Class." .. c, { name = c }) end
function methods:GetFName() return FName(self.name or self.path_) end
function methods:GetAddress() return self.id_ end
function methods:GetWorld() return self.world end
function methods:GetParent() return self.parent end
function methods:GetOuter() return self.outer end
function methods:IsVisible() return self.visible ~= false end
function methods:IsInViewport() return self.viewport == true end
function methods:AddToViewport() self.viewport = true end
function methods:RemoveFromParent() self.viewport = false end
function methods:SetVisibility(v) self.vis = v end
function methods:SetText(t) self.Text = t end
function methods:GetText() return self.Text end
function methods:GetChildrenCount() return #self.children end
function methods:AddChild(c)
    self.children[#self.children + 1] = c; c.parent = self; c.Slot = object("Slot"); return c.Slot
end
methods.AddChildToCanvas, methods.AddChildToVerticalBox, methods.AddChildToHorizontalBox =
    methods.AddChild, methods.AddChild, methods.AddChild
function methods:K2_GetActorLocation() return self.at end
function methods:SetRenderOpacity(v) self.opacity = v end
function methods:IsChecked() return self.checked == true end
function methods:SetIsChecked(v) self.checked = v end
function methods:IsPressed() return self.pressed == true end
function methods:IsHovered() return true end

local notify = {}
NotifyOnNewObject = function(class, fn) notify[#notify + 1] = fn end
local function announce(o) for _, fn in ipairs(notify) do fn(o) end end
FindFirstOf = function(c) for _, o in pairs(objects) do if o.class_ == c then return o end end end
FindAllOf = function(c)
    local l = {}
    for _, o in pairs(objects) do if o.class_ == c then l[#l + 1] = o end end
    return #l > 0 and l or nil
end
StaticFindObject = function(p)
    if p:find("^/Script/UMG%.%u") and not objects[p] then object("Class", p, { name = p:match("%.(.+)$") }) end
    return objects[p]
end
local font = object("Font", "/Game/Fonts/Industry.Font_Industry")
local function slateFont() return { FontObject = font, TypefaceFontName = FName("Book"), Size = 1 } end
local editBox
local IMAGES = { "UncheckedImage", "UncheckedHoveredImage", "UncheckedPressedImage", "CheckedImage", "CheckedHoveredImage", "CheckedPressedImage" }
StaticConstructObject = function(cls, outer)
    local o = object(cls.name, nil, { outer = outer, Font = slateFont(), Text = FText("") })
    if cls.name == "MultiLineEditableText" then
        o.WidgetStyle = { Font = slateFont(), ColorAndOpacity = { SpecifiedColor = {} } }
        editBox = o
    end
    if cls.name == "CheckBox" then
        o.WidgetStyle = {}
        for _, name in ipairs(IMAGES) do o.WidgetStyle[name] = {} end
    end
    return o
end
local made = {}
object("Lib", "/Script/UMG.Default__WidgetBlueprintLibrary", { Create = function(_, _, cls)
    local b = object(cls.name, nil, { ImageButton = object("Button"), Text = FText("") })
    made[#made + 1] = b
    return b
end })

local hooks, queue, serverOn = {}, {}, true
local after = {}
RegisterHook = function(path, fn, post) hooks[path], after[path] = fn, post end
local SIGN = "/Game/BP/Player/BP_NetworkProxyComponentSurvival.BP_NetworkProxyComponentSurvival_C:Proxy_UpdateSignText"
local MESSAGE = "/Script/Engine.PlayerController:ClientMessage"
object("Function", SIGN)
local CHAT = "/Script/Icarus.IcarusPlayerController:ServerSendChatMessage"
object("Function", CHAT)
local function param(v) return { get = function() return v end } end
local model = object("BP_Exotic_Delivery_Interface_C", "/Game/BP/Objects/World/Items/Deployables/MissionCommunication/"
    .. "BP_Exotic_Delivery_Interface.Default__BP_Exotic_Delivery_Interface_C")
local exchange = object("BP_Exotic_Delivery_Interface_C", nil, { at = { X = 1, Y = 2, Z = 3 } })
local world = object("World", nil, { GameState = { ReplicatedActiveProspect = { ProspectID = FText("Test") } } })
local writes = 0

-- A player's controller. Requests and answers arrive a little later, as on a real server.
local function player(onMessage)
    local proxy, pc = object("Proxy"), object("PC", nil, { world = world, Pawn = object("Pawn"), bShowMouseCursor = false })
    pc.BP_NetworkProxyComponent = proxy
    pc.HasAuthority = function() return true end
    proxy.GetOwner = function() return pc end
    proxy.Proxy_UpdateSignText = function(_, text, color, target, icon)
        if text:ToString():find(" set ") then writes = writes + 1 end
        queue[#queue + 1] = function()
            if serverOn and hooks[SIGN] then hooks[SIGN](param(proxy), param(text), param(color), param(target), param(icon)) end
        end
    end
    pc.ClientMessage = function(_, text, kind)
        queue[#queue + 1] = function() onMessage(param(pc), param(FText(text)), param(kind)) end
    end
    return pc
end
local pc = player(function(...) hooks[MESSAGE](...) end)
object("GameEngine", nil, { GameViewport = { GameInstance = { LocalPlayers = { { PlayerController = pc } } } } })

local realPrint, logged = print, {}
print = function(s) logged[#logged + 1] = s end
local tick, escape
EngineTickAvailable = true
local startServer
LoopInGameThreadWithDelay = function(_, fn) startServer = fn end
local ticks = {}
LoopInGameThreadAfterFrames = function(_, fn) ticks[#ticks + 1] = fn end
tick = function() for _, fn in ipairs(ticks) do fn() end end
local variables = {}
ModRef = { GetSharedVariable = function(_, k) return variables[k] end, SetSharedVariable = function(_, k, v) variables[k] = v end }
Key = { ESCAPE = 1, F2 = 2 }
local keys = {}
RegisterKeyBind = function(key, fn) local before = keys[key]; keys[key] = function() if before then before() end; fn() end end
-- The mod runs from a copy, because it writes its files beside its own folder.
local folder = os.tmpname(); os.remove(folder)
os.execute("mkdir -p " .. folder .. " && cp -r IcarusVanillaPlus_OrbitalNotepad " .. folder)
dofile(folder .. "/IcarusVanillaPlus_OrbitalNotepad/Scripts/main.lua")
escape = keys[1]
local MINE, EVERYONE = folder .. "/IcarusVanillaPlus_OrbitalNotepad_my_list_Test.txt", folder .. "/IcarusVanillaPlus_OrbitalNotepad_list_Test.txt"
local function read(name) local f = io.open(name, "rb"); if not f then return nil end; local t = f:read("a"); f:close(); return (t:gsub("^version %d+\n", "")) end
local Protocol = require("protocol")

local function run(seconds) for _ = 1, seconds * 20 do time = time + 0.05; startServer(); tick(); local q = queue; queue = {}; for _, fn in ipairs(q) do fn() end end end
local function click(b) b.ImageButton.pressed = true; run(0.1); b.ImageButton.pressed = false; run(0.1) end
local function check(ok, what) if not ok then error(what .. "\n" .. table.concat(logged), 2) end end
local function typed() return editBox.Text:ToString() end

local function each(class, fn) for _, o in pairs(objects) do if o.class_ == class then local r = fn(o); if r then return r end end end end
-- Whether a text is on screen: nothing around it is collapsed, and its widget is in the viewport.
local function visible(w)
    while w do
        if w.vis == 1 or w.vis == 2 then return false end
        if w.parent then w = w.parent else break end
    end
    local tree = w.outer
    return tree and tree.outer and tree.outer.viewport == true and tree.outer.vis ~= 1
end
local function sees(text) return each("TextBlock", function(o) return o.Text:ToString() == text and visible(o) end) or false end

-- A friend with the mod, seen from the server.
local friendSees, heard = nil, 0
local friend = player(function(_, text) friendSees = Protocol.unpackAnswer(text:get():ToString()); heard = heard + 1 end)
local function friendAsks(text)
    friend.BP_NetworkProxyComponent:Proxy_UpdateSignText(FText(Protocol.packRequest(9, friendSees and friendSees.rev or 0, text)), {}, exchange, {})
    run(0.2)
    return friendSees.text
end

-- On the title screen there is a pawn, but no prospect and nothing to send a request with.
local real, realProxy = world, pc.BP_NetworkProxyComponent
pc.world, pc.BP_NetworkProxyComponent = object("World", nil, { GameState = {} }), object("Trivial")
run(10); check(not table.concat(logged):find("error"), "quiet on the title screen")
pc.world, pc.BP_NetworkProxyComponent = real, realProxy

-- In a new world the mod asks by itself a few times, then leaves a server without the mod alone.
local asked = 0
local realSend = pc.BP_NetworkProxyComponent.Proxy_UpdateSignText
pc.BP_NetworkProxyComponent.Proxy_UpdateSignText = function(self, text, color, target, icon)
    asked = asked + 1
    check(target:IsValid(), "aimed at something")
    return realSend(self, text, color, target, icon)
end
serverOn = false; run(120)
check(asked == 6, "asks 6 times, not " .. asked)

local screen = object("UMG_Exotic_Transport_Interface_C", nil, { viewport = true, LinkedActor = exchange })
local tree = object("WidgetTree", nil, { outer = screen })
local function gameButton() return object("UMG_BasicButton_2_C", nil, { ImageButton = object("Button"), Width = 400, Height = 75, Text_Size = 24 }) end
-- As on the real screen: two buttons in a row, and the workshop button in a hidden panel.
local row = object("HorizontalBox")
local top = row
for _ = 1, 15 do local outer = object("Overlay"); outer:AddChild(top); top = outer end
top.outer = tree
screen.Return, screen.EquipmentPanelToggleButton = gameButton(), gameButton()
for _, b in ipairs({ screen.Return, screen.EquipmentPanelToggleButton }) do
    local box = object("SizeBox"); box:AddChild(b)
    row:AddChild(box).Padding = { Left = 0, Top = 0, Right = 0, Bottom = 0 }
end
screen.EquipmentPanels = object("Overlay", nil, { outer = tree, visible = false })
announce(screen)
run(1)
check(#row.children == 3, "one button added, once")
check(#made == 1, "no separate button")
local button = made[1]
check(button.Text:ToString() == "TO-DO LIST", "button text")


pc.bShowMouseCursor = true
local function act(b) click(b); run(0.5) end
local function named(text) for i = #made, 1, -1 do if made[i].Text:ToString() == text then return made[i] end end end
local function press(text) act(named(text)) end
local function type(text) editBox.Text = FText(text); run(0.5) end
-- Clicks the square in front of a task in the window.
local function tickTask(text)
    local box = each("CheckBox", function(o)
        local label = o.children[1] and o.children[1].children[1].children[2]
        return visible(o) and label.Text:ToString() == text and o
    end)
    check(box, "no such task to tick: " .. text)
    box.checked = not box.checked
    run(0.5)
end

-- Without the mod on the server: a player's own tasks work, and the window says why the rest doesn't.
act(button)
check(sees("Loading..."), "waits for the server"); check(screen.opacity == 0, "the exchange screen is hidden behind the list"); run(3)
check(sees("This server doesn't have the Orbital Notepad mod, so only your own tasks work here."), "says that the server has no mod")
check(named("ADD FOR ME").Height == 37.5 and named("ADD FOR ME").Width == 120, "button size")
check(named("ADD FOR EVERYONE").vis == 1, "nothing to add to")
type("feed the wolf\r\n")
check(typed() == "" and sees("feed the wolf"), "Enter adds a task"); check(read(MINE) == "[ ] feed the wolf", "kept on this PC")
check(writes == 0, "own tasks are not sent")

serverOn = true; run(2)
check(named("ADD FOR EVERYONE").vis == 0, "works once the server answers")
check(sees("Nothing yet. All players see these tasks and can tick them."), "an empty list")
type("repair the roof"); check(writes == 0, "typing alone sends nothing")
press("ADD FOR EVERYONE")
check(friendAsks(nil) == "[ ] repair the roof" and typed() == "", "sent to the server")
check(read(EVERYONE) == "[ ] repair the roof" and read(MINE) == "[ ] feed the wolf", "two files")

-- The friend adds a task while the player types: it shows up, and the typing stays.
type("half a ta"); friendAsks("[ ] repair the roof\n[ ] mine iron"); run(0.5)
check(sees("mine iron") and typed() == "half a ta", "a friend's task shows up")
press("CLOSE"); act(button); check(typed() == "half a ta", "typing is kept while the window is closed")
type(("x"):rep(121)); press("ADD FOR ME"); check(sees("That task is too long. Use up to 120 characters.") and #typed() == 121, "too long")
type("")

-- On the screen while playing.
press("CLOSE"); check(screen.opacity == 1, "the exchange screen is back"); screen.viewport = false; run(0.5)
check(not sees("feed the wolf"), "hidden in menus")
pc.bShowMouseCursor = false; run(0.5)
check(sees("feed the wolf") and sees("repair the roof") and sees("mine iron"), "all open tasks on the screen")
keys[2](); run(0.5); check(not sees("feed the wolf") and not sees("TO-DO LIST"), "F2 hides them")
keys[2](); run(0.5); check(sees("feed the wolf"), "F2 shows them again")
local pawn = pc.Pawn; pc.Pawn = nil; run(0.5); check(not sees("feed the wolf"), "hidden while dead"); pc.Pawn = pawn; run(0.5)
-- A change from someone else arrives without asking.
asked = 0; friendAsks("[x] repair the roof\n[ ] mine iron"); run(0.5)
check(asked <= 1 and not sees("repair the roof") and sees("mine iron"), "a task ticked by a friend leaves the screen")

-- Ticking, for both kinds. It clears a task for all players.
pc.bShowMouseCursor = true; screen.viewport = true; run(1); act(button)
heard = 0; tickTask("mine iron")
check(heard >= 1 and friendSees.text == "[x] repair the roof\n[x] mine iron", "the friend is told at once")
tickTask("feed the wolf"); check(read(MINE) == "[x] feed the wolf", "own task ticked")
check(sees("mine iron") and sees("feed the wolf"), "ticked tasks stay in the window")
tickTask("mine iron"); check(friendAsks(nil) == "[x] repair the roof\n[ ] mine iron", "unticked"); tickTask("mine iron")
escape(); run(0.5); check(screen.opacity == 1, "back after Esc too"); screen.viewport = false; pc.bShowMouseCursor = false; run(0.5)
check(not sees("TO-DO LIST"), "nothing left, so nothing on the screen")
pc.bShowMouseCursor = true; screen.viewport = true; run(1); act(button)
press("REMOVE TICKED"); check(friendAsks(nil) == "" and read(MINE) == "", "ticked tasks removed")
check(sees("Nothing yet. Only you see these tasks."), "empty again")

-- Both change the list at the same moment: the server refuses the later one, which then combines.
friendAsks("[ ] a\n[ ] b"); run(0.5)
friend.BP_NetworkProxyComponent:Proxy_UpdateSignText(FText(Protocol.packRequest(9, friendSees.rev, "[x] a\n[ ] b")), {}, exchange, {})
tickTask("b"); run(4)
check(friendAsks(nil) == "[x] a\n[x] b", "both ticks count")

-- A server that stops answering: the change is kept, and sent again later.
serverOn = false; type("later\n"); type("wood"); press("ADD FOR EVERYONE"); run(14)
check(table.concat(logged):find("status: failed"), "says so"); serverOn = true; run(12)
check(friendAsks(nil) == "[x] a\n[x] b\n[ ] wood", "saved after all")

-- A full list.
local lots = {}
for i = 1, 19 do lots[i] = "[ ] " .. i .. ("y"):rep(98) end
friendAsks(table.concat(lots, "\n")); run(0.5)
type(("z"):rep(100)); press("ADD FOR EVERYONE")
check(sees("This list is full. Remove ticked tasks first.") and #typed() == 100, "full"); type("")
friendAsks("[x] old\n[ ] wood"); run(0.5)

-- A real sign is left alone.
friend.BP_NetworkProxyComponent:Proxy_UpdateSignText(FText("Iron"), {}, object("BP_Wood_Wall_Sign_C"), {}); run(0.2)
check(friendAsks(nil) == "[x] old\n[ ] wood", "a sign changes nothing")

-- The row disappears when a pod has landed: a separate button takes over, and leaves again.
press("CLOSE"); row.visible = false; run(1)
act(made[#made]); check(sees("REMOVE TICKED") or sees("FOR EVERYONE"), "the separate button opens the list")
press("CLOSE")
local count = #made
screen.EquipmentPanels.visible = true; run(0.5); check(#made <= count + 1, "one separate button at most")
screen.EquipmentPanels.visible = false; row.visible = true; run(0.5)
act(button); check(sees("wood"), "back to the button in the row")
-- !todo in chat, from a player without the mod. Other chat gets no answer.
local chat = {}
local guest = object("PC", nil, { world = world })
guest.HasAuthority = function() return true end
guest.ClientReceiveServerMessage = function(_, text) chat[#chat + 1] = text end
local function say(text)
    chat = {}
    hooks[CHAT](param(guest), param(FText(text)))
    chat[#chat + 1] = "<" .. text .. ">"        -- the game shows the message itself
    after[CHAT](param(guest), param(FText(text)))
    return table.concat(chat, "|")
end
check(say("!todo") == "<!todo>|To-do list:|wood", "!todo answers after the command")
check(say("what is !todo") == "<what is !todo>", "other chat is left alone")
guest.HasAuthority = function() return false end
check(say("!todo") == "<!todo>", "a player's PC doesn't answer for the server")

-- A second exchange in the prospect opens the same list.
press("CLOSE")
screen.LinkedActor = object("BP_Exotic_Delivery_Interface_C"); act(button)
check(sees("wood"), "one list for the whole prospect")

-- More tasks than fit on the screen.
screen.viewport = false; run(0.5); check(screen.opacity == 1, "back when the exchange closes first"); pc.bShowMouseCursor = false
friendAsks("[ ] 1\n[ ] 2\n[ ] 3\n[ ] 4\n[ ] 5\n[ ] 6\n[ ] 7\n[ ] 8\n[ ] 9"); run(0.5)
check(sees("later") and sees("7") and not sees("8") and sees("+2 more"), "the rest is counted")

-- The game takes every widget off the screen when the world changes.
local function travel(to) world, pc.world = to, to; for _, o in pairs(objects) do o.viewport = false end; run(6) end
-- Another prospect has its own lists, and the first ones are still there after coming back.
local first = world
travel(object("World", nil, { GameState = { ReplicatedActiveProspect = { ProspectID = FText("Other") } } })); check(not sees("later") and not sees("1"), "nothing from the last prospect")
travel(first); check(sees("later") and sees("1"), "back again, without opening an exchange")

objects = { [pc.path_] = pc }; run(0.5)
check(not table.concat(logged):find("error"), "no errors")
os.execute("rm -r " .. folder)
print = realPrint
print("game: ok, " .. writes .. " writes")
