-- Finds the open Orbital Exchange screen and adds the notepad button to it.

local Tracker = require("tracker")
local UI = require("ui")

local Exchange = { log = function(_) end }

local CLASS = "UMG_Exotic_Transport_Interface_C"
local LABEL = "TO-DO LIST"
local MAX_DEPTH = 60        -- only a stop for the unexpected; the buttons sit well over 12 deep

local valid = UI.valid

Tracker.add("exchange", "/Script/UMG.UserWidget", CLASS, function(class) return class == CLASS end)

function Exchange.onWorld()
    Tracker.clear("exchange")
    Tracker.seed("exchange")
end

-- True while a widget is on screen: it and everything around it is visible.
local function shown(w, depth)
    if depth > MAX_DEPTH or not valid(w) or not w:IsVisible() then return false end
    local parent = w:GetParent()
    if valid(parent) then return shown(parent, depth + 1) end
    local ok, inViewport = pcall(function() return w:IsInViewport() end)   -- only user widgets have it
    if ok and inViewport then return true end
    local tree = w:GetOuter()
    return valid(tree) and valid(tree:GetOuter()) and shown(tree:GetOuter(), depth + 1)
end

local function className(o) return o:GetClass():GetFName():ToString() end

-- The game's buttons to sit next to, best first: REQUEST EQUIPMENT and REQUEST.
local NEIGHBOURS = { "EquipmentPanelToggleButton", "Return" }
local GAP = 75              -- left of the new button, when the row has no spacing of its own
local MAX_WRAPPERS = 3      -- how far a button can sit inside its place in the row

-- The game's button that the mod's own buttons copy their look from.
function Exchange.model(screen) return screen[NEIGHBOURS[1]] end

-- The row that a button is in and the button's place in it, or nil.
local function rowOf(button)
    local child = button
    for _ = 1, MAX_WRAPPERS do
        local parent = child:GetParent()
        if not valid(parent) then return nil end
        if className(parent) == "HorizontalBox" then return parent, child.Slot end
        child = parent
    end
end

local function describe(button)
    local names, w = {}, button
    for _ = 1, 5 do
        w = w:GetParent()
        if not valid(w) then break end
        names[#names + 1] = className(w) .. "(" .. w:GetChildrenCount() .. ")"
    end
    return (shown(button, 0) and "shown" or "hidden") .. ", inside " .. table.concat(names, " < ")
end

-- Gives the new button the same place in the row as the game's button.
local function copySlot(from, to)
    local padding = from.Padding
    local left = padding.Left + padding.Right > 0 and padding.Left or GAP
    to:SetPadding(UI.pad(left, padding.Top, padding.Right, padding.Bottom))
    to:SetSize(from.Size)
    to:SetHorizontalAlignment(from.HorizontalAlignment)
    to:SetVerticalAlignment(from.VerticalAlignment)
end

-- Adds the button to the row of the game's own buttons, once one of them is on screen.
-- Returns its path, or nil when there is no such row now.
local function addToRow(pc, screen)
    for _, name in ipairs(NEIGHBOURS) do
        local neighbour = screen[name]
        local row, place = rowOf(neighbour)
        if row and shown(neighbour, 0) then
            local button = UI.button(pc, Exchange.model(screen), LABEL)
            local ok, err = pcall(copySlot, place, row:AddChild(button))
            if not ok then Exchange.log("button position not copied: " .. tostring(err)) end
            Exchange.log("button added next to " .. name)
            return UI.pathOf(button)
        end
    end
end

-- A button of its own, used while the one in the row is missing or hidden. It sits in the
-- empty strip under the frame around the game's buttons.
local FLOAT_AT = { X = 0.5, Y = 0.823 }     -- share of the screen
local Z_FLOAT = 55
local VIS_ONLY_CHILDREN = 4                 -- ESlateVisibility::SelfHitTestInvisible

local float = nil           -- { widget, button, press }; the viewport keeps the widgets alive

local function removeFloat()
    if float and valid(float.widget) then float.widget:RemoveFromParent() end
    float = nil
end

local function addFloat(pc, screen)
    local widget = UI.construct("UserWidget", pc)
    local tree = UI.construct("WidgetTree", widget)
    widget.WidgetTree = tree
    local root = UI.construct("CanvasPanel", tree)
    tree.RootWidget = root
    local button = UI.button(pc, Exchange.model(screen), LABEL, nil, 0.5)
    local slot = root:AddChildToCanvas(button)
    slot:SetAnchors({ Minimum = FLOAT_AT, Maximum = FLOAT_AT })
    slot:SetAlignment({ X = 0.5, Y = 0.5 })
    slot:SetAutoSize(true)
    widget:SetVisibility(VIS_ONLY_CHILDREN)
    root:SetVisibility(VIS_ONLY_CHILDREN)
    widget:AddToViewport(Z_FLOAT)
    float = { widget = widget, button = button, press = {} }
    Exchange.log("separate button shown")
end

-- Row button paths by screen path. Names only: the game frees the widgets when it likes.
local buttons = {}
local press = {}
local broken = {}           -- screens where adding the button failed
local SETTLE_FRAMES = 15    -- a new widget takes a moment to show
local waited = 0

-- The path of the exchange that a screen belongs to, or nil.
function Exchange.actorPath(screen)
    local actor = screen.LinkedActor
    return valid(actor) and UI.pathOf(actor) or nil
end

-- While the list is open, the exchange screen behind it is see-through, so the two don't look like
-- one broken window. It stays open, which is what keeps the mouse and keyboard with the interface.
local hidden = nil          -- path of the screen that is see-through now

local function hideScreen(path)
    if path == hidden then return end
    local before = hidden and StaticFindObject(hidden)
    if valid(before) then before:SetRenderOpacity(1) end
    hidden = path
    if path then StaticFindObject(path):SetRenderOpacity(0) end
end

-- The world changed, and the game removed every widget with it.
function Exchange.forget() float, press, waited, hidden = nil, {}, 0, nil end

local function rowButton(pc, screen)
    local path = UI.pathOf(screen)
    local button = buttons[path] and StaticFindObject(buttons[path])
    if valid(button) then return button end
    if broken[path] then return nil end
    local ok, result = pcall(addToRow, pc, screen)
    if ok then
        buttons[path] = result
    else
        broken[path] = true
        Exchange.log("could not add the button to the row: " .. tostring(result))
    end
    return nil              -- on screen from the next frame
end

-- Returns the open screen, or nil, and whether its notepad button was just clicked.
-- covered: true while the list is open on top of it.
function Exchange.update(pc, covered)
    local open = nil
    Tracker.each("exchange", function(screen)
        if not open and shown(screen, 0) then open = screen end
    end)
    hideScreen(open and covered and UI.pathOf(open) or nil)
    if not open then
        press, waited = {}, 0
        removeFloat()
        return nil, false
    end

    local button = rowButton(pc, open)
    waited = waited + 1
    if waited == SETTLE_FRAMES then
        for _, name in ipairs(NEIGHBOURS) do Exchange.log(name .. ": " .. describe(open[name])) end
        if button then Exchange.log("TO-DO LIST button: " .. describe(button)) end
    end
    if button and shown(button, 0) then
        removeFloat()
        return open, UI.clicked(button, press)
    end
    press = {}
    -- The equipment screen fills the space of the separate button and has its own way back.
    if covered or shown(open.EquipmentPanels, 0) then
        removeFloat()
    elseif float and valid(float.widget) and float.widget:IsInViewport() then
        return open, UI.clicked(float.button, float.press)
    elseif waited > SETTLE_FRAMES then
        addFloat(pc, open)
    end
    return open, false
end

return Exchange
