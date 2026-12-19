-- Standalone minimap launcher. No updates run while the button is idle.
local addon = ...

local title, action, arg = "Forever Buff Tracker", "FOREVERBUFFTRACKER", "edit"
local saved = addon.."MinimapAngle"
local function place(b, angle)
    local x,y = math.cos(angle),math.sin(angle)
    if GetMinimapShape and GetMinimapShape()=="SQUARE" then
        local edge = math.max(math.abs(x),math.abs(y))
        x,y = x/edge,y/edge
    end
    b:ClearAllPoints()
    b:SetPoint("CENTER",Minimap,"CENTER",x*(Minimap:GetWidth()/2+5),y*(Minimap:GetHeight()/2+5))
end

local function stop(b)
    b:SetScript("OnUpdate",nil)
end
local function drag(b)
    if InCombatLockdown() then stop(b) return end
    local cx,cy = Minimap:GetCenter()
    if not cx or not cy then return end
    local x,y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local angle = math.atan2(y/scale-cy,x/scale-cx)
    _G[saved] = angle
    place(b,angle)
end
local function leave(b)
    if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
end

local function create(self)
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    self:UnregisterAllEvents()
    self:SetScript("OnEvent",nil)
    local name = addon.."MinimapButton"
    if _G[name] or not Minimap then return end
    local b = CreateFrame("Button",name,Minimap)
    b:SetSize(28,28)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel()+9)
    b:RegisterForClicks("LeftButtonUp")
    b:RegisterForDrag("LeftButton")
    local image = b:CreateTexture(nil,"BACKGROUND")
    image:SetTexture("Interface\\Icons\\INV_Potion_76")
    image:SetSize(19,19)
    image:SetPoint("CENTER")
    image:SetTexCoord(.07,.93,.07,.93)
    local rim = b:CreateTexture(nil,"OVERLAY")
    rim:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    rim:SetSize(48,48)
    rim:SetPoint("TOPLEFT",0,0)
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:SetScript("OnEnter",function(button)
        if not GameTooltip or InCombatLockdown() then return end
        GameTooltip:SetOwner(button,"ANCHOR_LEFT")
        GameTooltip:SetText(title,1,.82,.4)
        GameTooltip:AddLine(GetLocale()=="deDE" and "Klicken zum Öffnen · Ziehen zum Verschieben" or "Click to open · Drag to move",.85,.89,.97)
        GameTooltip:AddLine("/fbt edit",.6,.85,1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnDragStart",function(button)
        if InCombatLockdown() then return end
        leave(button)
        button:SetScript("OnUpdate",drag)
    end)
    b:SetScript("OnDragStop",stop)
    b:SetScript("OnHide",stop)
    b:SetScript("OnClick",function(button)
        if InCombatLockdown() or button:GetScript("OnUpdate") then return end
        leave(button)
        local open = SlashCmdList[action]
        if open then open(arg) end
    end)
    place(b,tonumber(_G[saved]) or math.rad(188))
end

local startup = CreateFrame("Frame")
startup:SetScript("OnEvent",create)
if IsLoggedIn() then create(startup) else startup:RegisterEvent("PLAYER_LOGIN") end
