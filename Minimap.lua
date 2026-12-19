local addon=...
-- One event-driven launcher. Each package contributes only its own menu.
local function addLauncher(item)
    local hub=_G.EmberframeLauncherV1
    if not hub then
        hub={entries={},seen={}}
        _G.EmberframeLauncherV1=hub
        local de=GetLocale and GetLocale()=="deDE"
        local function tr(en,ger) return de and ger or en end
        local function place(b)
            local x,y=math.cos(hub.angle),math.sin(hub.angle)
            if GetMinimapShape and GetMinimapShape()=="SQUARE" then
                local edge=math.max(math.abs(x),math.abs(y))
                x,y=x/edge,y/edge
            end
            b:ClearAllPoints()
            b:SetPoint("CENTER",Minimap,"CENTER",x*(Minimap:GetWidth()/2+5),y*(Minimap:GetHeight()/2+5))
        end
        local function stop(b)
            if not b:GetScript("OnUpdate") then return end
            b:SetScript("OnUpdate",nil)
            for _,entry in ipairs(hub.entries) do entry.save(hub.angle) end
        end
        local function drag(b)
            if InCombatLockdown() then stop(b);return end
            local x,y=Minimap:GetCenter()
            if not x or not y then return end
            local mx,my=GetCursorPosition()
            local scale=Minimap:GetEffectiveScale()
            hub.angle=math.atan2(my/scale-y,mx/scale-x)
            place(b)
        end
        local function hideTip(b)
            if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        end
        local function dismiss()
            if hub.menu then hub.menu:Hide() end
        end
        local function run(entry,arg)
            if InCombatLockdown() then return end
            local fn=SlashCmdList[entry.command]
            if fn then fn(arg or entry.arg) end
        end
        local function choose(entry)
            if InCombatLockdown() then return end
            if entry.options then hub.show(entry) else dismiss();run(entry) end
        end
        local function button(parent,x,label,fn)
            local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
            b:SetSize(26,22)
            b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-8)
            b:SetText(label)
            b:SetScript("OnClick",fn)
            return b
        end
        local function makeMenu()
            local f=CreateFrame("Frame","EmberframeLauncherMenu",UIParent)
            hub.menu=f
            f.rows={}
            f:Hide()
            f:SetFrameStrata("DIALOG")
            f:SetClampedToScreen(true)
            f:SetMovable(true)
            f:EnableMouse(true)
            f:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-170,-100)
            f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart",function(self) if not InCombatLockdown() then self:StartMoving() end end)
            f:SetScript("OnDragStop",f.StopMovingOrSizing)
            f:SetScript("OnHide",function(self) self:StopMovingOrSizing();self:UnregisterEvent("PLAYER_REGEN_DISABLED") end)
            f:SetScript("OnEvent",dismiss)
            local bg=f:CreateTexture(nil,"BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(.025,.038,.06,.98)
            local line=f:CreateTexture(nil,"ARTWORK")
            line:SetPoint("TOPLEFT")
            line:SetPoint("TOPRIGHT")
            line:SetHeight(2)
            line:SetColorTexture(.38,.83,1,1)
            f.title=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
            f.title:SetPoint("TOP",f,"TOP",0,-13)
            f.back=button(f,9,"<",function() hub.show() end)
            button(f,233,"X",dismiss)
            if UISpecialFrames then table.insert(UISpecialFrames,"EmberframeLauncherMenu") end
            return f
        end
        local function selectRow(b)
            if InCombatLockdown() then return end
            if not b.option then choose(b.entry);return end
            if not b.option[4] then dismiss() end
            run(b.entry,b.option[3])
        end
        local function makeRow(f,i)
            local b=CreateFrame("Button",nil,f)
            f.rows[i]=b
            b:SetPoint("TOPLEFT",f,"TOPLEFT",9,-37-(i-1)*29)
            b:SetSize(250,27)
            local bg=b:CreateTexture(nil,"BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(.085,.127,.175,.94)
            b.icon=b:CreateTexture(nil,"ARTWORK")
            b.icon:SetPoint("LEFT",b,"LEFT",4,0)
            b.icon:SetSize(21,21)
            b.icon:SetTexCoord(.07,.93,.07,.93)
            b.label=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
            b.label:SetPoint("LEFT",b,"LEFT",33,0)
            b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            b:SetScript("OnClick",selectRow)
            return b
        end
        function hub.show(entry)
            if InCombatLockdown() then return end
            local f=hub.menu or makeMenu()
            local list=entry and entry.options or hub.entries
            f:SetSize(268,46+#list*29)
            f.title:SetText(entry and entry.title or "Emberframe")
            f.back:SetShown(entry~=nil and #hub.entries>1)
            for i,v in ipairs(list) do
                local b=f.rows[i] or makeRow(f,i)
                b.entry,b.option=entry or v,entry and v or nil
                b.icon:SetTexture(b.entry.icon)
                b.label:SetText(entry and tr(v[1],v[2]) or v.title)
                b:Show()
            end
            for i=#list+1,#f.rows do f.rows[i]:Hide() end
            f:RegisterEvent("PLAYER_REGEN_DISABLED")
            f:Show()
        end
        local function open(b)
            if InCombatLockdown() or b:GetScript("OnUpdate") then return end
            hideTip(b)
            if hub.menu and hub.menu:IsShown() then dismiss()
            elseif #hub.entries==1 then choose(hub.entries[1])
            else hub.show() end
        end
        local function start()
            hub.events:UnregisterAllEvents()
            if InCombatLockdown() then hub.events:RegisterEvent("PLAYER_REGEN_ENABLED");return end
            if not Minimap then return end
            local b=hub.button
            if not b then
                b=CreateFrame("Button","EmberframeMinimapButton",Minimap)
                hub.button=b
                b:SetSize(30,30)
                b:SetFrameStrata("MEDIUM")
                b:SetFrameLevel(Minimap:GetFrameLevel()+9)
                b:RegisterForClicks("LeftButtonUp")
                b:RegisterForDrag("LeftButton")
                b.image=b:CreateTexture(nil,"BACKGROUND")
                b.image:SetSize(20,20)
                b.image:SetPoint("CENTER")
                b.image:SetTexCoord(.07,.93,.07,.93)
                local rim=b:CreateTexture(nil,"OVERLAY")
                rim:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
                rim:SetSize(51,51)
                rim:SetPoint("TOPLEFT",0,0)
                b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
                b:SetScript("OnEnter",function(self)
                    if not GameTooltip or InCombatLockdown() then return end
                    local first=hub.entries[1]
                    GameTooltip:SetOwner(self,"ANCHOR_LEFT")
                    GameTooltip:SetText(#hub.entries==1 and first.title or "Emberframe",1,.82,.4)
                    GameTooltip:AddLine(tr("Click to open · Drag to move","Klicken zum Öffnen · Ziehen zum Verschieben"),.85,.89,.97)
                    if #hub.entries==1 then GameTooltip:AddLine(first.hint,.6,.85,1) end
                    GameTooltip:Show()
                end)
                b:SetScript("OnLeave",hideTip)
                b:SetScript("OnClick",open)
                b:SetScript("OnDragStart",function(self)
                    if InCombatLockdown() then return end
                    dismiss();hideTip(self);self:SetScript("OnUpdate",drag)
                end)
                b:SetScript("OnDragStop",stop)
                b:SetScript("OnHide",stop)
                for _,entry in ipairs(hub.entries) do
                    hub.angle=tonumber(entry.read())
                    if hub.angle then break end
                end
                hub.angle=hub.angle or math.rad(215)
                place(b)
            end
            b.image:SetTexture(#hub.entries==1 and hub.entries[1].icon or "Interface\\Icons\\INV_Misc_Gem_Sapphire_02")
            if hub.menu and hub.menu:IsShown() then hub.show() end
        end
        hub.events=CreateFrame("Frame")
        hub.events:SetScript("OnEvent",start)
        hub.start=start
    end
    if hub.seen[item.name] then return end
    hub.seen[item.name]=true
    table.insert(hub.entries,item)
    table.sort(hub.entries,function(a,b) return a.title<b.title end)
    if IsLoggedIn and IsLoggedIn() then hub.start() else hub.events:RegisterEvent("PLAYER_LOGIN") end
end

local saved=addon.."MinimapAngle"
addLauncher({name=addon,title="Forever Buff Tracker",command="FOREVERBUFFTRACKER",arg="edit",hint="/fbt edit",
        icon="Interface\\Icons\\INV_Potion_76",options={{"Show or hide", "Ein- / Ausblenden", ""}, {"Choose buffs", "Buffs auswählen", "edit"}, {"Smaller", "Kleiner", "smaller", true}, {"Larger", "Größer", "bigger", true}, {"Appearance", "Aussehen", "skin"}},
    read=function() return _G[saved] end,
    save=function(angle) _G[saved]=angle end})
