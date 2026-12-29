-- Small helpers for building widgets in the style of the game's own panels.

local Fonts = require("fonts")

local UI = { log = function(_) end }

function UI.valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end
local valid = UI.valid

local function linear(v)
    v = v / 255
    return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
end
function UI.color(r, g, b, a) return { R = linear(r), G = linear(g), B = linear(b), A = a or 1 } end

-- The colours of the exchange screen: a sage green title, near-black, cream, and amber.
UI.SAGE, UI.AMBER, UI.INK = UI.color(164, 179, 136), UI.color(252, 184, 38), UI.color(20, 18, 14)
UI.BACK, UI.ROW, UI.GLASS = UI.color(20, 20, 20), UI.color(48, 48, 46), UI.color(20, 20, 20, 0.8)
UI.SHADE = UI.color(0, 0, 0, 0.5)
UI.CREAM, UI.MUTED, UI.RED = UI.color(222, 224, 190), UI.color(150, 150, 130), UI.color(235, 90, 60)

UI.CENTER = 2               -- EVerticalAlignment and EHorizontalAlignment
UI.FILL = { Value = 1, SizeRule = 1 }

local count = 0
function UI.construct(class, outer)
    count = count + 1
    local cls = StaticFindObject("/Script/UMG." .. class)
    if not valid(cls) then error("missing UMG class " .. class) end
    return StaticConstructObject(cls, outer, FName("IcarusOrbitalNotepad_" .. class .. "_" .. count))
end

function UI.pad(l, t, r, b) return { Left = l, Top = t, Right = r, Bottom = b } end

function UI.setColor(textBlock, c) textBlock:SetColorAndOpacity({ SpecifiedColor = c, ColorUseRule = 0 }) end

function UI.label(tree, str, use, size, c)
    local tb = UI.construct("TextBlock", tree)
    Fonts.apply(tb, use, size)
    UI.setColor(tb, c)
    tb:SetText(FText(str))
    return tb
end

-- A box of one colour around some content.
function UI.block(tree, c, padding, content)
    local b = UI.construct("Border", tree)
    b:SetBrushColor(c)
    b:SetPadding(padding)
    if content then b:AddChild(content) end
    return b
end

-- What a new button takes over from the game's button it is modelled on.
local LOOK = {
    "Width", "Height", "Text_Size", "Bold", "Italic", "Uppercase", "Orange", "Justification",
    "TextFont", "Image_Normal", "Image_Hovered", "Image_Pressed", "Image_Disabled",
}

-- A new button of the game's own kind, looking like `model`. width: optional, in widget units.
-- scale: optional; the game draws its exchange screen at half size, so the mod's own windows need 0.5.
function UI.button(pc, model, text, width, scale)
    local library = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    local button = library:Create(pc, model:GetClass(), pc)
    if not valid(button) then error("the game made no button") end
    for _, name in ipairs(LOOK) do
        local ok, err = pcall(function() button[name] = model[name] end)
        if not ok then UI.log("button look: " .. name .. " not copied: " .. tostring(err)) end
    end
    if width then button.Width = width end
    if scale then
        button.Width, button.Height = button.Width * scale, button.Height * scale
        button.Text_Size = math.floor(button.Text_Size * scale + 0.5)
    end
    button.Text = FText(text)
    button:SetText(FText(text))
    return button
end

-- Tells whether a button was clicked since the last call. state: a table kept by the caller.
function UI.clicked(button, state)
    local inner = button.ImageButton
    local down = inner:IsPressed()
    local clicked = state.down and not down and inner:IsHovered()
    state.down = down
    return clicked
end

-- The id of the prospect being played, which a list is kept under.
function UI.prospect(controller)
    local id = controller:GetWorld().GameState.ReplicatedActiveProspect.ProspectID:ToString()
    if id == "" then error("this prospect has no id yet") end
    return id
end

function UI.pathOf(object) return object:GetFullName():match("^%S+%s+(.+)$") end

return UI
