-- Small helpers around the game's UMG widgets, shared by the atlas and the minimap layer.

local UI = {
    log = function(_) end,
    CAIRN_ICON = "/Game/Assets/2DArt/UI/Items/Item_Icons/Deployables/T_ITEM_Stone_Cairn.T_ITEM_Stone_Cairn",
    Z_FOG = 1, Z_PLAYER = 2, Z_ME = 3, Z_CAIRN = 4, Z_LABEL = 5,
}

local VIS_COLLAPSED, VIS_HIT_TEST_INVISIBLE = 1, 3
local warned = {}

function UI.valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

function UI.warnOnce(key, msg)
    if not warned[key] then warned[key] = true; UI.log(msg) end
end

function UI.class(name)
    local c = StaticFindObject("/Script/UMG." .. name)
    if not UI.valid(c) then error("missing UMG class " .. name) end
    return c
end

local nameCounter = 0
function UI.construct(cls, outer, base)
    nameCounter = nameCounter + 1
    return StaticConstructObject(UI.class(cls), outer, FName(string.format("IcarusCairnAtlas_%s_%d", base, nameCounter)))
end

-- Loads first and looks it up afterwards, because looking up something that isn't loaded
-- stops the game for 25 to 50 ms. Loading something that is already loaded is quick.
local function loadAsset(path)
    pcall(LoadAsset, path)
    local obj = StaticFindObject(path)
    return UI.valid(obj) and obj or nil
end

function UI.loadTexture(path)
    local tex = loadAsset(path)
    if tex then return tex end
    UI.warnOnce(path, "could not load " .. path)
end

function UI.add(parent, child, z)
    local slot = parent:AddChildToCanvas(child)
    slot:SetAnchors({ Minimum = { X = 0, Y = 0 }, Maximum = { X = 0, Y = 0 } })
    slot:SetAlignment({ X = 0, Y = 0 })
    if z then slot:SetZOrder(z) end
    return slot
end

function UI.place(slot, x, y, w, h)
    slot:SetPosition({ X = x, Y = y })
    slot:SetSize({ X = w, Y = h })
end

function UI.show(w, on) w:SetVisibility(on and VIS_HIT_TEST_INVISIBLE or VIS_COLLAPSED) end

function UI.newImage(u, parent, base, path, z)
    local img = UI.construct("Image", u.tree, base)
    local slot = UI.add(parent, img, z)
    local tex = path and UI.loadTexture(path)
    if tex then img:SetBrushFromTexture(tex, false) end
    img:SetRenderTransformPivot({ X = 0.5, Y = 0.5 })
    return img, slot
end

-- Small text with a dark outline.
function UI.newLabel(u, fontSize)
    local tb = UI.construct("TextBlock", u.tree, "Label")
    local slot = UI.add(u.panel, tb, UI.Z_LABEL)
    slot:SetAutoSize(true)
    pcall(function()
        local f = tb.Font
        tb:SetFont({ FontObject = f.FontObject, TypefaceFontName = FName("Regular"),
            Size = fontSize,
            OutlineSettings = { OutlineSize = 1, OutlineColor = { R = 0, G = 0, B = 0, A = 1 } } })
    end)
    tb:SetColorAndOpacity({ SpecifiedColor = { R = 0.83, G = 0.75, B = 0.58, A = 1 }, ColorUseRule = 0 })
    return tb, slot
end

-- The game's heading font (CARBON). Looked up by its known path, which is instant. If a game
-- update moved it, it is searched for once among the game's own text, which takes about 0.1 s.
-- Only its path is kept, never the object, because the game can free it.
local HEADING = { path = "/Game/Fonts/CARBONRegular_Font.CARBONRegular_Font", face = "Default" }
local heading = nil     -- { path, face }
function UI.headingFont()
    if not heading and loadAsset(HEADING.path) then heading = HEADING end
    if not heading then
        for _, tb in ipairs(FindAllOf("TextBlock") or {}) do
            pcall(function()
                local font = tb.Font
                local path = font.FontObject:GetFullName():match("^%S+%s+(.+)$")
                local name = path:lower()
                if not name:find("carbon", 1, true) then return end
                -- Prefer the regular CARBON over other cuts.
                if not heading or (name:find("regular", 1, true) and not heading.path:lower():find("regular", 1, true)) then
                    heading = { path = path, face = font.TypefaceFontName:ToString() }
                end
            end)
        end
        if heading then UI.log("title font: " .. heading.path .. " " .. heading.face)
        else UI.warnOnce("font", "CARBON font not found, the title uses the default font"); return nil end
    end
    local obj = loadAsset(heading.path)
    if obj then return obj, heading.face end
end

-- Shortens a name without cutting a UTF-8 character in half.
function UI.shorten(s, max)
    local cut = utf8.offset(s, max + 1)
    if not cut or cut > #s then return s end
    return s:sub(1, cut - 1) .. "..."
end

-- Screen size in widget (DPI-scaled) units, or nil when not known yet.
function UI.screen(pc)
    local layout = UI.class("Default__WidgetLayoutLibrary")
    local px, scale = layout:GetViewportSize(pc), layout:GetViewportScale(pc)
    if not px or not scale or scale <= 0 or px.X <= 0 then return nil end
    return px.X / scale, px.Y / scale
end

-- An on-screen widget with a clipped panel at the given place. Never blocks mouse clicks.
-- frame > 0 adds a dark border of that thickness.
function UI.newPanel(info, left, top, size, frame, z)
    local outer = FindFirstOf("GameInstance")
    if not UI.valid(outer) then outer = info.pc end
    local u = { worldId = info.worldId, size = size, cairns = {} }
    u.widget = UI.construct("UserWidget", outer, "Widget")
    u.tree = UI.construct("WidgetTree", u.widget, "Tree")
    u.widget.WidgetTree = u.tree
    local root = UI.construct("CanvasPanel", u.tree, "Root")
    u.tree.RootWidget = root
    if frame > 0 then
        local bg, bgSlot = UI.newImage(u, root, "Frame")
        bg:SetColorAndOpacity({ R = 0.02, G = 0.03, B = 0.04, A = 0.85 })
        UI.place(bgSlot, left - frame, top - frame, size + 2 * frame, size + 2 * frame)
    end
    u.panel = UI.construct("CanvasPanel", u.tree, "Panel")
    UI.place(UI.add(root, u.panel), left, top, size, size)
    u.panel:SetClipping(1) -- ClipToBounds
    UI.show(u.widget, true)
    u.widget:AddToViewport(z)
    return u
end

local function showCairn(mk, on)
    mk.shown = on
    for _, w in ipairs({ mk.border, mk.back, mk.img, mk.label }) do UI.show(w, on) end
end

-- Draws the i-th cairn at x, y in the panel: a dark badge with a light border, the icon on
-- it, and the name. The badge keeps the grey icon visible on grey rock and on a player arrow.
-- Widgets are reused.
-- above: centre the name above the icon instead of putting it beside the icon.
function UI.drawCairn(u, i, x, y, name, iconSize, fontSize, maxLabel, above)
    local mk = u.cairns[i]
    if not mk then
        mk = {}
        mk.border, mk.borderSlot = UI.newImage(u, u.panel, "Border", nil, UI.Z_CAIRN)
        mk.border:SetColorAndOpacity({ R = 0.83, G = 0.75, B = 0.58, A = 1 })
        mk.back, mk.backSlot = UI.newImage(u, u.panel, "Badge", nil, UI.Z_CAIRN)
        mk.back:SetColorAndOpacity({ R = 0.01, G = 0.012, B = 0.016, A = 1 })
        mk.img, mk.slot = UI.newImage(u, u.panel, "Cairn", UI.CAIRN_ICON, UI.Z_CAIRN)
        mk.label, mk.labelSlot = UI.newLabel(u, fontSize)
        u.cairns[i] = mk
    end
    if mk.x ~= x or mk.y ~= y then
        mk.x, mk.y = x, y
        local inner = iconSize - 2      -- a border of 1 on each side
        UI.place(mk.borderSlot, x - iconSize / 2, y - iconSize / 2, iconSize, iconSize)
        UI.place(mk.backSlot, x - inner / 2, y - inner / 2, inner, inner)
        UI.place(mk.slot, x - inner / 2, y - inner / 2, inner, inner)
        if above then
            mk.labelSlot:SetAlignment({ X = 0.5, Y = 1 })
            mk.labelSlot:SetPosition({ X = x, Y = y - iconSize / 2 })
        else
            -- The name goes right of the icon, or left of it near the right edge.
            local right = x < u.size * 0.7
            mk.labelSlot:SetAlignment({ X = right and 0 or 1, Y = 0.5 })
            mk.labelSlot:SetPosition({ X = right and x + iconSize / 2 + 2 or x - iconSize / 2 - 2, Y = y })
        end
    end
    if mk.name ~= name then
        mk.name = name
        mk.label:SetText(FText(UI.shorten(name, maxLabel)))
    end
    if not mk.shown then showCairn(mk, true) end
end

-- Hides the cairns after the n-th.
function UI.hideCairnsAfter(u, n)
    for i = n + 1, #u.cairns do
        local mk = u.cairns[i]
        if mk.shown then showCairn(mk, false) end
    end
end

return UI
