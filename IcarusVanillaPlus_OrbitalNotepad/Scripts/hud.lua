-- The open tasks on the player's screen while they play. It never takes mouse clicks. It sits at
-- the right edge, just under the game's own lines with the weather and the region.

local UI = require("ui")

local Hud = { log = function(_) end }

local valid, pad = UI.valid, UI.pad
local WIDTH = 270                   -- in widget units
local TITLE_SIZE, TEXT_SIZE, SMALL_SIZE = 12, 11, 9
local SQUARE = 12
local EDGE = 28                     -- gap to the edge of the screen
local Z_IN_VIEWPORT = 5             -- under the panels that a player opens with a key
local LABEL_BYTES = 70              -- longer tasks are cut off here
local VIS_COLLAPSED, VIS_HIT_TEST_INVISIBLE = 1, 3

-- The widgets of this world, or nil. The viewport keeps them alive.
local ui = nil
function Hud.forget() ui = nil end

-- How many of each kind to show when there is room for `max` lines: both get a fair share.
function Hud.share(mine, everyone, max)
    local half = max // 2
    local a = math.min(mine, math.max(max - half, max - everyone))
    return a, math.min(everyone, max - a)
end

-- Cuts a long task off, never in the middle of a character.
function Hud.shorten(label)
    if #label <= LABEL_BYTES then return label end
    local cut = LABEL_BYTES
    while cut > 0 and label:byte(cut + 1) & 0xC0 == 0x80 do cut = cut - 1 end
    return label:sub(1, cut):gsub("%s+$", "") .. "..."
end

local function row(tree)
    local r = { box = UI.construct("HorizontalBox", tree) }
    local size = UI.construct("SizeBox", tree)
    size:SetWidthOverride(SQUARE)
    size:SetHeightOverride(SQUARE)
    size:AddChild(UI.block(tree, UI.CREAM, pad(1, 1, 1, 1), UI.block(tree, UI.INK, pad(0, 0, 0, 0))))
    r.box:AddChildToHorizontalBox(size):SetPadding(pad(0, 3, 9, 0))
    r.label = UI.label(tree, "", "body", TEXT_SIZE, UI.CREAM)
    r.label.AutoWrapText = true
    r.box:AddChildToHorizontalBox(r.label):SetSize(UI.FILL)
    return r
end

local function section(tree, parent, title, count)
    local s = { box = UI.construct("VerticalBox", tree), rows = {} }
    s.box:AddChildToVerticalBox(UI.label(tree, title, "title", SMALL_SIZE, UI.MUTED)):SetPadding(pad(0, 6, 0, 1))
    for i = 1, count do
        s.rows[i] = row(tree)
        s.box:AddChildToVerticalBox(s.rows[i].box):SetPadding(pad(0, 2, 0, 2))
    end
    parent:AddChildToVerticalBox(s.box)
    return s
end

-- place: { rows, top, left } from the settings.
local function build(pc, place, key)
    local outer = FindFirstOf("GameInstance")
    if not valid(outer) then outer = pc end
    local widget = UI.construct("UserWidget", outer)
    local tree = UI.construct("WidgetTree", widget)
    widget.WidgetTree = tree
    local root = UI.construct("CanvasPanel", tree)
    tree.RootWidget = root
    local u = { widget = widget }

    local bar = UI.construct("HorizontalBox", tree)
    bar:AddChildToHorizontalBox(UI.label(tree, "TO-DO LIST", "title", TITLE_SIZE, UI.INK)):SetSize(UI.FILL)
    bar:AddChildToHorizontalBox(UI.label(tree, key .. " HIDES", "title", SMALL_SIZE, UI.INK)):SetVerticalAlignment(UI.CENTER)

    local list = UI.construct("VerticalBox", tree)
    u.mine = section(tree, list, "FOR ME", place.rows)
    u.everyone = section(tree, list, "FOR EVERYONE", place.rows)
    u.more = UI.label(tree, "", "body", SMALL_SIZE, UI.MUTED)
    list:AddChildToVerticalBox(u.more):SetPadding(pad(0, 4, 0, 0))

    local panel = UI.construct("VerticalBox", tree)
    panel:AddChildToVerticalBox(UI.block(tree, UI.SAGE, pad(10, 3, 10, 3), bar))
    panel:AddChildToVerticalBox(UI.block(tree, UI.GLASS, pad(12, 2, 12, 9), list))
    local size = UI.construct("SizeBox", tree)
    size:SetWidthOverride(WIDTH)
    size:AddChild(panel)

    local side = place.left and 0 or 1
    local at = { X = side, Y = place.top / 100 }
    local slot = root:AddChildToCanvas(size)
    slot:SetAnchors({ Minimum = at, Maximum = at })
    slot:SetAlignment({ X = side, Y = 0 })
    slot:SetPosition({ X = place.left and EDGE or -EDGE, Y = 0 })
    slot:SetAutoSize(true)
    widget:SetVisibility(VIS_COLLAPSED)
    widget:AddToViewport(Z_IN_VIEWPORT)
    return u
end

local function fill(s, labels, count)
    for i, r in ipairs(s.rows) do
        if i <= count then r.label:SetText(FText(Hud.shorten(labels[i]))) end
        r.box:SetVisibility(i <= count and VIS_HIT_TEST_INVISIBLE or VIS_COLLAPSED)
    end
    s.box:SetVisibility(count > 0 and VIS_HIT_TEST_INVISIBLE or VIS_COLLAPSED)
end

-- mine, everyone: the labels of the open tasks. stamp: any value that changes along with them.
function Hud.show(pc, mine, everyone, stamp, place, key)
    if #mine + #everyone == 0 then return Hud.hide() end
    if ui and not (valid(ui.widget) and ui.widget:IsInViewport()) then ui = nil end
    if not ui then
        ui = build(pc, place, key)
        Hud.log("tasks shown on the screen")
    end
    if ui.stamp ~= stamp then
        ui.stamp = stamp
        local a, b = Hud.share(#mine, #everyone, place.rows)
        fill(ui.mine, mine, a)
        fill(ui.everyone, everyone, b)
        local more = #mine + #everyone - a - b
        ui.more:SetText(FText("+" .. more .. " more"))
        ui.more:SetVisibility(more > 0 and VIS_HIT_TEST_INVISIBLE or VIS_COLLAPSED)
    end
    if not ui.shown then ui.shown = true; ui.widget:SetVisibility(VIS_HIT_TEST_INVISIBLE) end
end

function Hud.isShown() return ui ~= nil and ui.shown == true end

function Hud.hide()
    if not ui or not ui.shown then return end
    ui.shown = false
    if valid(ui.widget) then ui.widget:SetVisibility(VIS_COLLAPSED) end
end

return Hud
