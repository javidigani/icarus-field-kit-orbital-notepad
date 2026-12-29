-- The task list window: a line to type a task, and the tasks with a square to tick. It opens on top
-- of the Orbital Exchange screen, which already gives the mouse and keyboard to the interface.
-- exchange.lua makes that screen see-through meanwhile.

local UI = require("ui")
local Fonts = require("fonts")
local Protocol = require("protocol")

local Window = { log = function(_) end }

local valid, pad = UI.valid, UI.pad
local WIDTH, LIST_HEIGHT, INPUT_HEIGHT = 680, 340, 38      -- in widget units
local SCALE = 0.5                   -- see UI.button; the widths below are the size on the exchange screen
local WIDE, NARROW = 320, 240
local TEXT_SIZE, TITLE_SIZE, SMALL_SIZE = 14, 16, 11
local SQUARE = 20
local Z_IN_VIEWPORT = 60
local VIS_VISIBLE, VIS_COLLAPSED, VIS_HIDDEN, VIS_HIT_TEST_INVISIBLE = 0, 1, 2, 3
local CLIP_TO_BOUNDS = 1

-- The open window's widgets, or nil while closed. The viewport keeps them alive, and they
-- are forgotten without being touched when the world changes.
local ui = nil

function Window.isOpen() return ui ~= nil end
function Window.forget() ui = nil end

local function setLeaves(target, c) target.R, target.G, target.B, target.A = c.R, c.G, c.B, c.A end

local function editor(tree)
    local edit = UI.construct("MultiLineEditableText", tree)
    local ok, err = pcall(function()
        local style = edit.WidgetStyle
        local sample = UI.construct("TextBlock", tree)
        Fonts.apply(sample, "body", TEXT_SIZE)
        style.Font.FontObject = sample.Font.FontObject
        style.Font.TypefaceFontName = sample.Font.TypefaceFontName
        style.Font.Size = TEXT_SIZE
        style.ColorAndOpacity.ColorUseRule = 0
        setLeaves(style.ColorAndOpacity.SpecifiedColor, UI.CREAM)
    end)
    if not ok then Window.log("text style not applied: " .. tostring(err)) end
    edit:SetHintText(FText("Type a task. Enter adds it for you."))
    edit:SetClipping(CLIP_TO_BOUNDS)
    return edit
end

-- Hides the engine's own checkbox pictures and lets the content fill the whole checkbox,
-- so all of the row can be clicked.
local STYLE_IMAGES = {
    "UncheckedImage", "UncheckedHoveredImage", "UncheckedPressedImage",
    "CheckedImage", "CheckedHoveredImage", "CheckedPressedImage",
}
local function clearStyle(box)
    local ok, err = pcall(function()
        box.WidgetStyle.CheckBoxType = 1        -- toggle button
        for _, name in ipairs(STYLE_IMAGES) do box.WidgetStyle[name].DrawAs = 0 end     -- draw nothing
    end)
    if not ok then Window.log("could not restyle a checkbox: " .. tostring(err)) end
end

local function newRow(tree, parent)
    local r = { mark = UI.construct("Image", tree), label = UI.label(tree, "", "body", TEXT_SIZE, UI.CREAM) }
    r.mark:SetColorAndOpacity(UI.AMBER)
    r.label.AutoWrapText = true
    local square = UI.construct("SizeBox", tree)
    square:SetWidthOverride(SQUARE)
    square:SetHeightOverride(SQUARE)
    square:AddChild(UI.block(tree, UI.CREAM, pad(2, 2, 2, 2), UI.block(tree, UI.INK, pad(3, 3, 3, 3), r.mark)))
    local line = UI.construct("HorizontalBox", tree)
    line:AddChildToHorizontalBox(square):SetVerticalAlignment(UI.CENTER)
    local slot = line:AddChildToHorizontalBox(r.label)
    slot:SetVerticalAlignment(UI.CENTER)
    slot:SetPadding(pad(12, 0, 12, 0))
    slot:SetSize(UI.FILL)
    r.back = UI.block(tree, UI.ROW, pad(12, 6, 12, 6), line)
    r.box = UI.construct("CheckBox", tree)
    r.box.IsFocusable = false       -- keeps the keyboard in the text line
    clearStyle(r.box)
    r.box:AddChild(r.back)
    parent:AddChildToVerticalBox(r.box):SetPadding(pad(0, 0, 0, 4))
    return r
end

local function newSection(tree, parent, title)
    local s = { rows = {}, tasks = {}, tree = tree, list = UI.construct("VerticalBox", tree),
        notice = UI.label(tree, "", "body", SMALL_SIZE, UI.MUTED) }
    parent:AddChildToVerticalBox(UI.label(tree, title, "title", SMALL_SIZE, UI.CREAM)):SetPadding(pad(0, 4, 0, 6))
    parent:AddChildToVerticalBox(s.notice):SetPadding(pad(0, 0, 0, 8))
    parent:AddChildToVerticalBox(s.list):SetPadding(pad(0, 0, 0, 10))
    return s
end

-- model: one of the game's buttons, for the look of the window's buttons.
function Window.open(pc, model)
    local widget = UI.construct("UserWidget", pc)
    local tree = UI.construct("WidgetTree", widget)
    widget.WidgetTree = tree
    local root = UI.construct("CanvasPanel", tree)
    tree.RootWidget = root
    local u = { widget = widget, buttons = {} }

    local function button(action, text, width)
        local b = { action = action, widget = UI.button(pc, model, text, width, SCALE), press = {} }
        u.buttons[#u.buttons + 1] = b
        return b.widget
    end

    u.edit = editor(tree)
    local field = UI.construct("SizeBox", tree)
    field:SetHeightOverride(INPUT_HEIGHT)
    field:AddChild(UI.block(tree, UI.ROW, pad(12, 8, 12, 4), u.edit))
    local top = UI.construct("HorizontalBox", tree)
    top:AddChildToHorizontalBox(field):SetSize(UI.FILL)
    top:AddChildToHorizontalBox(button("add mine", "ADD FOR ME", NARROW)):SetPadding(pad(8, 0, 0, 0))
    u.addEveryone = button("add everyone", "ADD FOR EVERYONE", WIDE)
    top:AddChildToHorizontalBox(u.addEveryone):SetPadding(pad(8, 0, 0, 0))

    local lists = UI.construct("VerticalBox", tree)
    u.mine, u.everyone = newSection(tree, lists, "FOR ME"), newSection(tree, lists, "FOR EVERYONE")
    local scroll = UI.construct("ScrollBox", tree)
    scroll:AddChild(lists)
    local area = UI.construct("SizeBox", tree)
    area:SetWidthOverride(WIDTH)
    area:SetHeightOverride(LIST_HEIGHT)
    area:AddChild(scroll)

    u.status = UI.label(tree, "", "body", SMALL_SIZE, UI.MUTED)
    local bottom = UI.construct("HorizontalBox", tree)
    local slot = bottom:AddChildToHorizontalBox(u.status)
    slot:SetVerticalAlignment(UI.CENTER)
    slot:SetSize(UI.FILL)
    bottom:AddChildToHorizontalBox(button("clear", "REMOVE TICKED", WIDE)):SetPadding(pad(12, 0, 0, 0))
    bottom:AddChildToHorizontalBox(button("close", "CLOSE", NARROW)):SetPadding(pad(8, 0, 0, 0))

    local content = UI.construct("VerticalBox", tree)
    content:AddChildToVerticalBox(top)
    content:AddChildToVerticalBox(area):SetPadding(pad(0, 12, 0, 0))
    content:AddChildToVerticalBox(bottom):SetPadding(pad(0, 10, 0, 0))
    local window = UI.construct("VerticalBox", tree)
    window:AddChildToVerticalBox(UI.block(tree, UI.SAGE, pad(14, 7, 14, 7),
        UI.label(tree, "TO-DO LIST", "title", TITLE_SIZE, UI.INK)))
    window:AddChildToVerticalBox(UI.block(tree, UI.BACK, pad(14, 14, 14, 14), content))
    -- Darkens the game around the window, and keeps clicks off the exchange screen behind it.
    slot = root:AddChildToCanvas(UI.block(tree, UI.SHADE, pad(0, 0, 0, 0)))
    slot:SetAnchors({ Minimum = { X = 0, Y = 0 }, Maximum = { X = 1, Y = 1 } })
    slot:SetOffsets(pad(0, 0, 0, 0))
    slot = root:AddChildToCanvas(UI.block(tree, UI.SAGE, pad(1, 1, 1, 1), window))
    slot:SetAnchors({ Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } })
    slot:SetAlignment({ X = 0.5, Y = 0.5 })
    slot:SetAutoSize(true)

    widget:SetVisibility(VIS_VISIBLE)
    widget:AddToViewport(Z_IN_VIEWPORT)
    u.edit:SetKeyboardFocus()
    ui = u
end

function Window.close()
    if not ui then return end
    local widget = ui.widget
    ui = nil
    if valid(widget) then widget:RemoveFromParent() end
end

-- True when the window is still on screen. The game can remove it on its own.
function Window.alive() return ui ~= nil and valid(ui.widget) and ui.widget:IsInViewport() end

-- The text in the line, and a way to replace it.
function Window.typed() return Protocol.clean(ui.edit:GetText():ToString()) end
function Window.setTyped(text)
    ui.edit:SetText(FText(text))
    ui.edit:SetKeyboardFocus()
end

-- What the player did since the last call: the name of a button, "add mine" for Enter, or
-- "tick" with the list's name, the place in it and the task. Call every frame.
function Window.action()
    local action = nil
    for _, b in ipairs(ui.buttons) do
        if UI.clicked(b.widget, b.press) then action = b.action end
    end
    if action then return action end
    for _, name in ipairs({ "mine", "everyone" }) do
        local s = ui[name]
        for i, task in ipairs(s.tasks) do
            if s.rows[i].box:IsChecked() ~= task.done then
                ui.stamp = nil      -- draw the squares again, also when the list turns out the same
                return "tick", name, i, task
            end
        end
    end
    -- The line has room for one row only, so a new line in it means that Enter was pressed.
    if Window.typed():find("\n", 1, true) then return "add mine" end
end

local function showSection(s, tasks, notice)
    if s.shownNotice ~= notice then
        s.shownNotice = notice
        s.notice:SetText(FText(notice or ""))
        s.notice:SetVisibility(notice and VIS_HIT_TEST_INVISIBLE or VIS_COLLAPSED)
    end
    s.tasks = tasks
    for i = 1, math.max(#tasks, #s.rows) do
        local task = tasks[i]
        local r = s.rows[i]
        if not r then r = newRow(s.tree, s.list); s.rows[i] = r end
        if task then
            r.label:SetText(FText(task.label))
            UI.setColor(r.label, task.done and UI.MUTED or UI.CREAM)
            r.mark:SetVisibility(task.done and VIS_HIT_TEST_INVISIBLE or VIS_HIDDEN)
            r.box:SetIsChecked(task.done)
        end
        r.box:SetVisibility(task and VIS_VISIBLE or VIS_COLLAPSED)
    end
end

-- mine, everyone: { tasks, notice }. stamp: any value that changes along with them.
function Window.show(mine, everyone, stamp, canShare, status, statusColor)
    if ui.stamp ~= stamp then
        ui.stamp = stamp
        showSection(ui.mine, mine.tasks, mine.notice)
        showSection(ui.everyone, everyone.tasks, everyone.notice)
    end
    if ui.canShare ~= canShare then
        ui.canShare = canShare
        ui.addEveryone:SetVisibility(canShare and VIS_VISIBLE or VIS_COLLAPSED)
    end
    if ui.shownStatus ~= status then
        ui.shownStatus = status
        ui.status:SetText(FText(status))
        UI.setColor(ui.status, statusColor)
    end
end

return Window
