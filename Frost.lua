local addon, F = ...
local media = "Interface\\AddOns\\" .. addon .. "\\"
local layers = {}
local function make(f, file, alpha, layer, sub)
    local t = f:CreateTexture(nil, layer or "OVERLAY", nil, sub or -6)
    local textures = layers[f]
    textures[#textures+1] = t
    t:SetTexture(media .. file .. ".tga")
    t:SetAlpha(alpha)
    return t
end

local function cover(f, file, alpha, layer, sub)
    local t = make(f, file, alpha, layer, sub)
    t:SetAllPoints(f)
end

local function top(f, file, h, alpha, layer, sub)
    local t = make(f, file, alpha, layer, sub)
    t:SetHeight(h)
    t:SetPoint("TOPLEFT", f, "TOPLEFT")
    t:SetPoint("TOPRIGHT", f, "TOPRIGHT")
end

-- Fixed-size corners keep the glints sharp even on large, resizable windows.
local side, uv = 13, 13/64
local function corner(f, anchor, x, y, u, v)
    local t = make(f, "Rim", .97)
    t:SetTexCoord(u, u+uv, v, v+uv)
    t:SetSize(side, side)
    t:SetPoint(anchor, f, anchor, x, y)
    return t
end

local function edge(f, a, b, p, q, u1, u2, v1, v2, vertical)
    local t = make(f, "Rim", .97)
    t:SetTexCoord(u1, u2, v1, v2)
    if vertical then t:SetWidth(side) else t:SetHeight(side) end
    t:SetPoint(p, a, q)
    t:SetPoint(q, b, p)
end

local function rim(f)
    local tl = corner(f, "TOPLEFT", -4, 4, 0, 0)
    local tr = corner(f, "TOPRIGHT", 4, 4, 1-uv, 0)
    local bl = corner(f, "BOTTOMLEFT", -4, -4, 0, 1-uv)
    local br = corner(f, "BOTTOMRIGHT", 4, -4, 1-uv, 1-uv)
    edge(f, tl, tr, "TOPLEFT", "TOPRIGHT", .42, .58, 0, uv)
    edge(f, bl, br, "BOTTOMLEFT", "BOTTOMRIGHT", .42, .58, 1-uv, 1)
    edge(f, tl, bl, "TOPLEFT", "BOTTOMLEFT", 0, uv, .42, .58, true)
    edge(f, tr, br, "TOPRIGHT", "BOTTOMRIGHT", 1-uv, 1, .42, .58, true)
end

local function panel(f)
    cover(f, "Night", .68, "BACKGROUND", 5)
    rim(f)
end

function F.frost(frame, enabled, header)
    frame.foreverEmbeddedFrost = true
    if enabled and not layers[frame] then
        layers[frame] = {}
        panel(frame)
        if header then top(frame, "Header", 20, .87, "BACKGROUND", 6) end
    elseif layers[frame] then
        for _, texture in ipairs(layers[frame]) do texture:SetShown(enabled) end
    end
end
