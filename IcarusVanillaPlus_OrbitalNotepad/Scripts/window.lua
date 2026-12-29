-- The notepad window: a plain text box under a green title bar. It opens on top of the
-- Orbital Exchange screen, which already gives the mouse and keyboard to the interface.

local UI = require("ui")
local Fonts = require("fonts")
local Protocol = require("protocol")

local Window = { log = function(_) end }

local valid, pad = UI.valid, UI.pad
local WIDTH, HEIGHT = 640, 420      -- the text area, in widget units
local BUTTON_WIDTH, SCALE = 240, 0.5    -- the size on the exchange screen, and see UI.button
local TEXT_SIZE, TITLE_SIZE, SMALL_SIZE = 15, 16, 12
local Z_IN_VIEWPORT = 60
local VIS_VISIBLE, VIS_COLLAPSED = 0, 1
local CLIP_TO_BOUNDS = 1

local LOADING = "Loading the list..."
local NO_ANSWER = "This server doesn't have the Orbital Notepad mod, so it has no list."
local STATUS = {
    saved = { "Saved. Everyone with the mod can see it here.", UI.MUTED },
    unsaved = { "Not saved yet. Saves when you close the list.", UI.CREAM },
    changed_by_other = { "Someone else changed the list. Saving combines both versions.", UI.AMBER },
    saving = { "Saving...", UI.CREAM },
    failed = { "The server didn't take the change. Your text is still here, try Save again.", UI.RED },
}

-- The open window's widgets, or nil while closed. The viewport keeps them alive, and they
-- are forgotten without being touched when the world changes.
local ui = nil

function Window.isOpen() return ui ~= nil end
function Window.forget() ui = nil end

local function setLeaves(target, c) target.R, target.G, target.B, target.A = c.R, c.G, c.B, c.A end

local function editor(tree)
    local edit = UI.construct("MultiLineEditableText", tree)
    edit.AutoWrapText = true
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
    edit:SetHintText(FText("Write anything here, for example one job per line."))
    edit:SetClipping(CLIP_TO_BOUNDS)
    return edit
end

-- model: one of the game's buttons, for the look of Save and Close.
function Window.open(pc, model)
    local widget = UI.construct("UserWidget", pc)
    local tree = UI.construct("WidgetTree", widget)
    widget.WidgetTree = tree
    local root = UI.construct("CanvasPanel", tree)
    tree.RootWidget = root
    local u = { widget = widget, savePress = {}, closePress = {} }

    u.edit = editor(tree)
    u.area = UI.construct("SizeBox", tree)
    u.area:SetWidthOverride(WIDTH)
    u.area:SetHeightOverride(HEIGHT)
    u.area:AddChild(UI.block(tree, UI.ROW, pad(12, 10, 12, 10), u.edit))

    u.notice = UI.label(tree, "", "body", TEXT_SIZE, UI.CREAM)
    u.status = UI.label(tree, "", "body", SMALL_SIZE, UI.MUTED)
    u.save, u.close = UI.button(pc, model, "SAVE", BUTTON_WIDTH, SCALE), UI.button(pc, model, "CLOSE", BUTTON_WIDTH, SCALE)
    local bottom = UI.construct("HorizontalBox", tree)
    local slot = bottom:AddChildToHorizontalBox(u.status)
    slot:SetVerticalAlignment(UI.CENTER)
    slot:SetSize(UI.FILL)
    bottom:AddChildToHorizontalBox(u.save):SetPadding(pad(12, 0, 0, 0))
    bottom:AddChildToHorizontalBox(u.close):SetPadding(pad(8, 0, 0, 0))

    local content = UI.construct("VerticalBox", tree)
    content:AddChildToVerticalBox(u.area)
    content:AddChildToVerticalBox(u.notice)
    content:AddChildToVerticalBox(bottom):SetPadding(pad(0, 12, 0, 0))

    local window = UI.construct("VerticalBox", tree)
    window:AddChildToVerticalBox(UI.block(tree, UI.SAGE, pad(14, 7, 14, 7),
        UI.label(tree, "SHARED TO-DO LIST", "title", TITLE_SIZE, UI.INK)))
    window:AddChildToVerticalBox(UI.block(tree, UI.BACK, pad(14, 14, 14, 14), content))
    slot = root:AddChildToCanvas(window)
    slot:SetAnchors({ Minimum = { X = 0.5, Y = 0.5 }, Maximum = { X = 0.5, Y = 0.5 } })
    slot:SetAlignment({ X = 0.5, Y = 0.5 })
    slot:SetAutoSize(true)

    widget:SetVisibility(VIS_VISIBLE)
    widget:AddToViewport(Z_IN_VIEWPORT)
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

-- Returns "save" or "close" when that button was clicked. Call every frame.
function Window.clicked()
    local save, close = UI.clicked(ui.save, ui.savePress), UI.clicked(ui.close, ui.closePress)
    return close and "close" or save and "save" or nil
end

-- The typed text, or nil while there is no list to edit.
function Window.text()
    if not ui.editing then return nil end
    return Protocol.clean(ui.edit:GetText():ToString())
end

-- Shows a note. While it is nil: that the list is loading, or that the server has none.
function Window.show(note, noAnswer)
    local editing = note ~= nil
    if ui.editing ~= editing then
        ui.editing = editing
        ui.area:SetVisibility(editing and VIS_VISIBLE or VIS_COLLAPSED)
        ui.save:SetVisibility(editing and VIS_VISIBLE or VIS_COLLAPSED)
        ui.notice:SetVisibility(editing and VIS_COLLAPSED or VIS_VISIBLE)
        if editing then
            ui.edit:SetText(FText(note.draft))
            ui.edit:SetKeyboardFocus()
        end
    elseif editing and Window.text() ~= note.draft then
        ui.edit:SetText(FText(note.draft))
    end
    if not editing then
        local notice = noAnswer and NO_ANSWER or LOADING
        if ui.shownNotice ~= notice then ui.shownNotice = notice; ui.notice:SetText(FText(notice)) end
        return
    end

    local status = note:status()
    local text, c
    if status == "too_long" then
        text, c = "Too long to save: " .. #note.draft .. " of " .. Protocol.MAX_BYTES .. " characters.", UI.RED
    else
        text, c = STATUS[status][1], STATUS[status][2]
    end
    if ui.shownStatus ~= text then
        ui.shownStatus = text
        ui.status:SetText(FText(text))
        UI.setColor(ui.status, c)
    end
end

return Window
