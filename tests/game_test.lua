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
    "SetHintText", "SetClipping", "SetKeyboardFocus" }) do methods[k] = noop end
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
StaticConstructObject = function(cls, outer)
    local o = object(cls.name, nil, { outer = outer, Font = slateFont(), Text = FText("") })
    if cls.name == "MultiLineEditableText" then
        o.WidgetStyle = { Font = slateFont(), ColorAndOpacity = { SpecifiedColor = {} } }
        editBox = o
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
local exchange = object("BP_Exotic_Delivery_Interface_C", nil, { at = { X = 1, Y = 2, Z = 3 } })
local world = object("World", nil, { GameState = { ReplicatedActiveProspect = { ProspectID = FText("Test") } } })
local writes = 0

-- A player's controller. Requests and answers arrive a little later, as on a real server.
local function player(onMessage)
    local proxy, pc = object("Proxy"), object("PC", nil, { world = world })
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
LoopInGameThreadAfterFrames = function(_, fn) tick = fn end
Key = { ESCAPE = 1 }
RegisterKeyBind = function(_, fn) escape = fn end
dofile("IcarusVanillaPlus_OrbitalNotepad/Scripts/main.lua")
local folder = os.tmpname(); os.remove(folder); os.execute("mkdir -p " .. folder .. "/Mod")
require("store").folder = folder .. "/Mod"
local Protocol = require("protocol")

local function run(seconds) for _ = 1, seconds * 20 do time = time + 0.05; startServer(); tick(); local q = queue; queue = {}; for _, fn in ipairs(q) do fn() end end end
local function click(b) b.ImageButton.pressed = true; run(0.1); b.ImageButton.pressed = false; run(0.1) end
local function check(ok, what) if not ok then error(what .. "\n" .. table.concat(logged), 2) end end
local function typed() return editBox.Text:ToString() end

run(1)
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
serverOn = false
announce(screen)
run(1)
check(#row.children == 3, "one button added, once")
check(#made == 1, "no separate button")
local button = made[1]
check(button.Text:ToString() == "TO-DO LIST", "button text")


-- A friend with the mod, seen from the server.
local friendSees
local friend = player(function(_, text) friendSees = Protocol.unpackAnswer(text:get():ToString()) end)
local function friendAsks(text)
    friend.BP_NetworkProxyComponent:Proxy_UpdateSignText(FText(Protocol.packRequest(9, friendSees and friendSees.rev or 0, text)), {}, exchange, {})
    run(0.2)
    return friendSees.text
end

-- Without the mod on the server: it says so, and there is nothing to edit.
local function windowText(text) for _, o in pairs(objects) do if o.class_ == "TextBlock" and o.Text:ToString():find(text, 1, true) then return true end end end
click(button); run(1)
check(windowText("Loading"), "waits for the server"); run(3)
check(windowText("doesn't have"), "says that the server has no mod")
check(#made == 3 and made[2].Height == 37.5 and made[2].Width == 120, "button size")
click(made[2]); check(writes == 0, "nothing to save")
serverOn = true; run(2)
check(table.concat(logged):find("status: saved"), "opens the list once the server answers")
check(typed() == "", "an empty list")
local save, close = made[#made - 1], made[#made]

editBox.Text = FText("wood\r\nstone"); run(0.5)
check(writes == 0, "typing alone sends nothing")
friendAsks(nil); friendAsks("from a friend"); run(2)
check(typed() == "wood\r\nstone", "typing is not replaced")
click(save); run(1)
check(friendAsks(nil) == "wood\nstone\nfrom a friend", "both kept")
check(typed() == "wood\nstone\nfrom a friend", "shows the result")
friendAsks("all done"); run(2)
check(typed() == "all done", "follows others")

-- The friend saves at the same moment: the server refuses the later one, which then combines.
editBox.Text = FText("all done\nmine"); friend.BP_NetworkProxyComponent:Proxy_UpdateSignText(
    FText(Protocol.packRequest(9, friendSees.rev, "all done\ntheirs")), {}, exchange, {})
save.ImageButton.pressed = true; tick(); save.ImageButton.pressed = false; tick(); run(4)
check(friendAsks(nil) == "all done\nmine\ntheirs", "simultaneous saves are combined")

editBox.Text = FText("typed last"); click(close); run(0.5)
check(friendAsks(nil) == "typed last", "close saves")
click(button); check(typed() == "typed last", "opens again at once")
editBox.Text = FText("esc"); escape(); run(0.5)
check(friendAsks(nil) == "esc", "Esc saves")
click(button); run(0.5); editBox.Text = FText("walked away"); screen.viewport = false; run(0.5)
check(friendAsks(nil) == "walked away", "closing the exchange saves")
-- A real sign is left alone.
friend.BP_NetworkProxyComponent:Proxy_UpdateSignText(FText("Iron"), {}, object("BP_Wood_Wall_Sign_C"), {}); run(0.2)
check(friendAsks(nil) == "walked away", "a sign changes nothing")

-- The row disappears when a pod has landed: a separate button takes over, and leaves again.
screen.viewport = true; row.visible = false; run(0.5)
click(made[#made]); run(0.5)
check(typed() == "walked away", "the separate button opens the list")
click(made[#made]); run(0.5)
local count = #made
screen.EquipmentPanels.visible = true; run(0.5); check(#made <= count + 1, "one separate button at most")
screen.EquipmentPanels.visible = false; row.visible = true; run(0.5)
click(button); run(0.5); check(typed() == "walked away", "back to the button in the row")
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
check(say("!todo") == "<!todo>|To-do list:|walked away", "!todo answers after the command")
check(say("what is !todo") == "<what is !todo>", "other chat is left alone")
guest.HasAuthority = function() return false end
check(say("!todo") == "<!todo>", "a player's PC doesn't answer for the server")

-- A second exchange in the prospect opens the same list.
click(made[#made]); run(0.5)
screen.LinkedActor = object("BP_Exotic_Delivery_Interface_C"); click(button); run(0.5)
check(typed() == "walked away", "one list for the whole prospect")
objects = { [pc.path_] = pc }; run(0.5)
check(not table.concat(logged):find("error"), "no errors")
os.execute("rm -r " .. folder)
print = realPrint
print("game: ok, " .. writes .. " writes")
