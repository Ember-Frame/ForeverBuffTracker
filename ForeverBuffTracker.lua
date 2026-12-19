local name,addon=...
local ice="Interface\\AddOns\\ForeverBuffTracker\\"
local db,editing,editButton,checkTalents
local rows={}
local width=288
addon.trackerWidth=width
local panel=CreateFrame("Frame","ForeverBuffTrackerPanel",UIParent,"BackdropTemplate")
panel:SetSize(width,80)
panel:SetPoint("CENTER")
panel:SetClampedToScreen(true)
panel:SetMovable(true)
local skins={
    Frost={accent={.58,.86,1},bg={.026,.061,.118},stripe={.18,.40,.65}},
    Ember={accent={1,.61,.32},bg={.105,.028,.021},stripe={.96,.21,.045}},
    Grove={accent={.56,.94,.64},bg={.018,.074,.053},stripe={.12,.64,.34},grid=true},
    Moonlight={accent={.82,.87,1},bg={.048,.052,.095},stripe={.36,.42,.71}},
    Classic={accent={1,.79,.34},bg={.085,.045,.032},stripe={.65,.23,.09},edge="Interface\\DialogFrame\\UI-DialogBox-Gold-Border"},
    Modern={accent={.22,.95,.94},bg={.02,.05,.07},stripe={.10,.50,.55}},
    Arcane={grid=true,accent={.81,.61,1},bg={.053,.026,.11},stripe={.46,.21,.78}}
}
local skin="Classic"
local white="Interface\\Buttons\\WHITE8X8"
local function decorate(frame,key)
    local s=skins[key]
    addon.frost(frame,key=="Frost",frame~=panel)
    frame:SetBackdrop({bgFile=white,edgeFile=s.edge or white,edgeSize=s.edge and 14 or 1,
        insets={left=1,right=1,top=1,bottom=1}})
    frame:SetBackdropColor(s.bg[1],s.bg[2],s.bg[3],.97)
    if s.edge then frame:SetBackdropBorderColor(1,1,1)
    else frame:SetBackdropBorderColor(unpack(s.accent)) end
end
local function band(parent,y,h)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",6,-y)
    t:SetPoint("TOPRIGHT",-6,-y)
    t:SetHeight(h)
    return t
end
local crown=band(panel,5,21)
local rule=band(panel,26,1)
local jewel=panel:CreateTexture(nil,"OVERLAY")
jewel:SetTexture("Interface\\Icons\\INV_Misc_Gem_Ruby_02")
jewel:SetSize(12,12)
jewel:SetPoint("TOPLEFT",56,-9)
panel:Hide()
local function unlocked()
    if not InCombatLockdown() then return true end
    print("Forever Buff Tracker: Layout controls unlock after combat.")
end
local function place(scale,x,y)
    panel:ClearAllPoints()
    panel:SetScale(scale)
    if x and y then panel:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x,y)
    else panel:SetPoint("CENTER") end
    db.scale=scale
end
local function savePosition()
    db.x,db.y=panel:GetLeft(),panel:GetTop()
end
local dragging=false
local function startDrag()
    if not unlocked() then return end
    panel:StartMoving()
    dragging=true
end
local function stopDrag()
    if not dragging then return end
    dragging=false
    panel:StopMovingOrSizing()
    if editing then
        db.editorX,db.editorY=panel:GetLeft(),panel:GetTop()
    else
        savePosition()
        if ForeverSuite and ForeverSuite.grid then
            local scale=panel:GetScale()
            local x,y=UIParent:GetCenter()
            db.x=(x+ForeverSuite.snap(db.x*scale-x))/scale
            db.y=(y+ForeverSuite.snap(db.y*scale-y))/scale
            place(scale,db.x,db.y)
        end
    end
end
local function enableDrag(handle)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart",startDrag)
    handle:SetScript("OnDragStop",stopDrag)
end
local function label(frame,font,anchor,x,y)
    local f=frame:CreateFontString(nil,"OVERLAY",font)
    f:SetPoint(anchor,x,y)
    return f
end
local body=CreateFrame("Frame",nil,panel)
body:SetAllPoints(panel)
local minimizeButton
local title=CreateFrame("Frame",nil,panel)
title:SetPoint("TOPLEFT",55,-5)
title:SetSize(151,20)
enableDrag(title)
enableDrag(addon.editorHeader)
local heading=label(title,"GameFontNormal","CENTER",0,0)
heading:SetText("Forever Buff Tracker")
local header=label(body,"GameFontNormalSmall","TOPLEFT",112,-31)
local columns={}
for i,col in ipairs({{"Bags",168},{"Bank",208},{"Time",250}}) do
    columns[i]=label(body,"GameFontNormalSmall","TOPLEFT",col[2],-31)
    columns[i]:SetText(col[1])
end
local divider=body:CreateTexture(nil,"ARTWORK")
divider:SetColorTexture(.82,.62,.34,.65)
divider:SetSize(width-16,1)
local protectionTitle=label(body,"GameFontNormalSmall","TOPLEFT",10,-50)
protectionTitle:SetText("Protection Potions")
local state,offset,limit={},0,0
local layout,bind,measure
local activeLabel=label(body,"GameFontNormalSmall","TOPLEFT",10,-31)
local filterButton,sortButton,toolsButton,skinButton,picker
local groupTitle=label(body,"GameFontNormalSmall","BOTTOMLEFT",10,31)
local groupTiles={}
local groupHeight=0
local function groupList()
    if editing or InCombatLockdown() then return {} end
    local ok,result=pcall(addon.missingGroup,db)
    if ok then return result end
    return {}
end
title:SetScript("OnEnter",function(self)
    local list=groupList()
    if #list==0 then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Missing group buffs")
    for _,v in ipairs(list) do
        GameTooltip:AddLine(v.name.." — "..v.who,1,.85,.58,true)
    end
    GameTooltip:Show()
end)
title:SetScript("OnLeave",function() GameTooltip:Hide() end)
local function spaceFor(list)
    return #list>0 and (20+19*math.ceil(#list/2)) or 0
end
local function drawGroup(list)
    local capacity=math.max(0,math.floor((groupHeight-20)/19)*2)
    groupTitle:SetShown(capacity>0 and not editing)
    if capacity>0 then
        groupTitle:SetText(#list==0 and "No missing group buffs" or "Missing group buffs  ("..#list..")")
    end
    for i,tile in ipairs(groupTiles) do
        local entry=i<=capacity and list[i] or nil
        tile.entry=entry
        tile:SetShown(entry~=nil)
        if entry then
            tile.icon:SetTexture(C_Spell.GetSpellTexture(entry.id) or 134400)
            local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
            tile.text:SetText(entry.short)
            if color then tile.text:SetTextColor(color.r,color.g,color.b) end
        end
    end
end
local lastRequest={}
local function requestBuff(self,button)
    local pressed=self.pressedBuff
    self.pressedBuff=nil
    if InCombatLockdown() or button~="LeftButton" or not pressed or not self.entry or self.entry.name~=pressed
        or not IsInRaid() or editing or db.minimized then return end
    addon.resetProviders()
    for _,entry in ipairs(groupList()) do
        if entry.name==pressed then
            local now=GetTime()
            if lastRequest[pressed] and now-lastRequest[pressed]<3 then return end
            local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
            local choice=pressed:match("^One blessing: (.+)")
            local msg=choice and ("I'm missing a blessing. Could I get "..choice..", please?")
                or ("I'm missing "..pressed..". Could someone buff me, please?")
            if send and pcall(send,msg,"RAID") then
                lastRequest[pressed]=now
            else
                print("Forever Buff Tracker: Could not send the raid request.")
            end
            return
        end
    end
end
for i=1,10 do
    local tile=CreateFrame("Button",nil,body)
    tile:RegisterForClicks("LeftButtonUp")
    tile:SetScript("OnMouseDown",function(self,button)
        self.pressedBuff=not InCombatLockdown() and button=="LeftButton" and IsInRaid() and self.entry and self.entry.name or nil
    end)
    tile:SetScript("OnClick",requestBuff)
    tile:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    tile:SetSize(134,18)
    tile:EnableMouse(true)
    tile.icon=tile:CreateTexture(nil,"ARTWORK")
    tile.icon:SetSize(16,16)
    tile.icon:SetPoint("LEFT")
    tile.text=label(tile,"GameFontHighlightSmall","LEFT",19,0)
    tile:SetScript("OnEnter",function(self)
        local entry=self.entry
        if not entry then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(entry.name)
        if IsInRaid() then GameTooltip:AddLine("Left-click to request in raid chat.",.5,1,.65) end
        GameTooltip:AddLine("Possible providers • "..entry.class,1,.8,.42)
        GameTooltip:AddLine(entry.who,1,1,1,true)
        GameTooltip:AddLine("Class and level checked. Training and range may vary.",.7,.7,.7,true)
        GameTooltip:Show()
    end)
    tile:SetScript("OnLeave",function() GameTooltip:Hide() end)
    tile:Hide()
    groupTiles[i]=tile
end
local function positionGroup(space)
    groupHeight=space
    groupTitle:ClearAllPoints()
    groupTitle:SetPoint("BOTTOMLEFT",10,31+space-17)
    for i,tile in ipairs(groupTiles) do
        tile:ClearAllPoints()
        tile:SetPoint("BOTTOMLEFT",10+((i-1)%2)*136,31+space-38-math.floor((i-1)/2)*19)
    end
end
local highlightUntil=0
local function inspect(data,summaryOnly)
    local status=addon.status(data.groups)
    local snapshot,total,active={},0,0
    for _,id in ipairs(data.all) do
        local result=addon.inspect(id,status,data.food)
        snapshot[id]=result
        if result.required then total=total+1; if result.active then active=active+1 end end
    end
    if not summaryOnly then
        for _,id in ipairs(data.protection) do snapshot[id]=addon.inspect(id,status,data.food) end
    end
    return snapshot,total,active
end
local function resize(step)
    if editing or not unlocked() then return end
    local old=panel:GetScale()
    local scale=math.min(1.6,math.max(.65,old+step))
    place(scale,panel:GetLeft()*old/scale,panel:GetTop()*old/scale)
    layout(db)
    savePosition()
end
local function wheel(_,delta)
    if IsControlKeyDown() then resize(.05*delta)
    elseif (editing or not db.minimized) and limit>0 and unlocked() then
        offset=math.max(0,math.min(limit,offset-delta*state.cols))
        bind()
    end
end
panel:EnableMouseWheel(true)
panel:SetScript("OnMouseWheel",wheel)
local function ordered(data,snapshot)
    local list,potions={},{}
    local buckets={{},{},{},{}}
    for _,id in ipairs(data.all) do
        local v=snapshot[id]
        if editing or not db.missing or v.priority<=2 then
            local bucket=buckets[(not editing and db.sort) and v.priority or 1]
            bucket[#bucket+1]=id
        end
    end
    for _,bucket in ipairs(buckets) do
        for _,id in ipairs(bucket) do list[#list+1]=id end
    end
    for _,id in ipairs(data.protection) do
        if editing or not db.missing then potions[#potions+1]=id end
    end
    return list,potions
end
local colors={{1,.22,.15},{1,.54,.07},{.19,.95,.46},{.58,.53,.42}}
local frostColors={{1,.43,.36},{1,.72,.28},{.33,.82,1},{.55,.66,.76}}
local function tick()
    if not state.all or InCombatLockdown() then return end
    local snapshot,total,active=inspect(state,db.minimized and not editing)
    if not UnitIsDeadOrGhost("player") then state.last=snapshot end
    local group=groupList()
    activeLabel:SetText(string.format("%d/%d Buffs active",active,total))
    if db.minimized and not editing then
        local color=active<total and "|cffff6760" or "|cff86f8aa"
        if active==total then
            for _,v in pairs(snapshot) do if v.required and v.priority==2 then color="|cffff9b32"; break end end
        end
        local intellect=snapshot[addon.intellectKey]
        if intellect and not intellect.active then
            heading:SetText(color..active.."/"..total.."|r  |cffff9076Intellect!|r"..(#group>0 and " |cffffbd64+"..#group.."|r" or ""))
        else
            heading:SetText(color..active.."/"..total.." Buffs|r"..(#group>0 and "  |cffffaa55+"..#group.." grp|r" or ""))
        end
        return
    end
    heading:SetText("Forever Buff Tracker")
    if groupHeight~=spaceFor(group) and not InCombatLockdown() and not editing and not panel:IsMouseOver() then
        measure()
        return
    end
    if groupHeight<spaceFor(group) then
        heading:SetText("|cffffaa55"..#group.." missing group buffs|r")
    end
    drawGroup(group)
    if not editing and not InCombatLockdown() and not panel:IsMouseOver() and (db.missing or db.sort) then
        local list=ordered(state,snapshot)
        for i=1,math.max(#list,#state.items) do
            if list[i]~=state.items[i] then
                state.items=list
                measure()
                return
            end
        end
    end
    for _,row in ipairs(rows) do
        local v=row.id and snapshot[row.id]
        if v then
            local color=(skin=="Frost" and frostColors or colors)[v.priority]
            if v.priority<=2 then row.nameText:SetTextColor(unpack(color)) else row.nameText:SetTextColor(1,1,1) end
            row.rim:SetVertexColor(color[1],color[2],color[3])
            row.alert:SetShown(v.priority<=2 and GetTime()<highlightUntil)
            if v.active then
                addon.clock(row.timer,v.seconds,v.shared)
                if v.duration and v.duration>0 and v.seconds~=math.huge then
                    row.bar:SetWidth(math.max(1,row.barWidth*math.min(1,v.seconds/v.duration)))
                    if skin=="Frost" then row.bar:SetVertexColor(color[1],color[2],color[3],.95)
                    else row.bar:SetColorTexture(color[1],color[2],color[3],.65) end
                    row.bar:Show()
                else row.bar:Hide() end
            else
                row.bar:Hide()
                row.timer:SetText(v.required and (row.empty and "|cffff6555Empty|r" or "|cffff6555Missing|r") or "—")
            end
            row.icon:SetDesaturated(not v.active and row.empty)
        end
    end
end
-- Only trust bank totals while the character's bank is accessible.
local bankOpen=false
local quantities,charges={},{}
local function resting()
    return bankOpen or (IsResting and IsResting())
end
local function invalidateStock(id)
    if id then quantities[id],charges[id]=nil,nil
    else wipe(quantities); wipe(charges) end
end
local function scanBank()
    local stock={}
    local function track(list)
        for _,id in ipairs(list or {}) do
            if id>0 and stock[id]==nil then
                local total=C_Item.GetItemCount(id,true,false)
                local bags=C_Item.GetItemCount(id,false,false)
                if total and bags then stock[id]=math.max(0,total-bags) end
            end
        end
    end
    track(state.all)
    track(state.protection)
    db.bankStock=stock
end
local function bankCount(id)
    if not db.bankStock then return "?" end
    return db.bankStock[id] or "?"
end
local function refresh()
    if not db or not panel:IsShown() then return end
    if db.minimized and not editing then tick(); return end
    for _,row in ipairs(rows) do
        local id=row.id
        if id and id<0 then
            row.empty=false
            row.count:SetText("")
            row.bank:SetText("")
            row.icon:SetTexture(C_Spell.GetSpellTexture(-id) or 134400)
        elseif id then
            local count=quantities[id]
            if count==nil then
                count=C_Item.GetItemCount(id,false,false)
                quantities[id]=count
                charges[id]=addon.uses and addon.uses(id,count) or count
            end
            row.empty=count==0
            local uses=charges[id]
            row.count:SetText(uses~=count and (uses.."x") or count)
            row.bank:SetText(bankCount(id))
            if row.empty then row.count:SetTextColor(1,.38,.32)
            else row.count:SetTextColor(.5,1,.62) end
            row.icon:SetTexture(C_Item.GetItemIconByID(id) or 134400)
        end
    end
    tick()
end
local stockPending,bankDirty=false,false
local function refreshStock()
    stockPending=false
    if InCombatLockdown() or not resting() then return end
    if bankOpen and bankDirty then scanBank(); bankDirty=false end
    if addon.refreshStockTools then addon.refreshStockTools() end
    invalidateStock()
    refresh()
end
local function deferStock()
    if stockPending or InCombatLockdown() or not resting() then return end
    stockPending=true
    C_Timer.After(.45,refreshStock)
end
function addon.itemUsed(id)
    addon.weaponChanged(id)
    invalidateStock(id)
    if panel:IsShown() and (editing or not db.minimized) then refresh() end
end
local function createRow(i)
    local row=CreateFrame("Button",nil,body,"SecureActionButtonTemplate")
    rows[i]=row
    row:RegisterForClicks("AnyDown","AnyUp")
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel",wheel)
    row.icon=row:CreateTexture(nil,"BACKGROUND")
    row.icon:SetPoint("LEFT",3,0)
    row.icon:SetTexCoord(.07,.93,.07,.93)
    local frame=row:CreateTexture(nil,"BORDER")
    row.rim=frame
    row.bar=row:CreateTexture(nil,"ARTWORK")
    row.bar:SetPoint("BOTTOMLEFT",2,0)
    row.bar:SetHeight(2)
    row.alert=row:CreateTexture(nil,"BACKGROUND",nil,-2)
    row.alert:SetAllPoints()
    row.alert:SetColorTexture(.9,.35,.08,.28)
    row.alert:Hide()
    frame:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    frame:SetPoint("TOPLEFT",row.icon,"TOPLEFT",-4,4)
    frame:SetPoint("BOTTOMRIGHT",row.icon,"BOTTOMRIGHT",4,-4)
    row.tint=row:CreateTexture(nil,"BACKGROUND",nil,-1)
    row.tint:SetAllPoints()
    row.line=row:CreateTexture(nil,"BORDER")
    row.line:SetPoint("BOTTOMLEFT")
    row.line:SetPoint("BOTTOMRIGHT")
    row.line:SetHeight(1)
    row.bagIcon=row:CreateTexture(nil,"ARTWORK")
    row.bagIcon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
    row.bagIcon:SetSize(12,12)
    row.bagIcon:SetPoint("BOTTOMLEFT",3,5)
    row.bankIcon=row:CreateTexture(nil,"ARTWORK")
    row.bankIcon:SetTexture("Interface\\Icons\\INV_Misc_Chest_01")
    row.bankIcon:SetSize(12,12)
    row.bankIcon:SetPoint("BOTTOMLEFT",49,5)
    row.nameText=label(row,"GameFontHighlightSmall","LEFT",29,0)
    row.nameText:SetWordWrap(false)
    row.nameText:SetJustifyH("LEFT")
    row.bank=label(row,"GameFontHighlightSmall","RIGHT",-46,0)
    row.bank:SetTextColor(.47,.81,1)
    row.count=row:CreateFontString(nil,"OVERLAY","GameFontNormal")
    row.count:SetPoint("RIGHT",row,"RIGHT",-83,0)
    row.nameText:SetPoint("RIGHT",row.count,"LEFT",-5,0)
    row.timer=label(row,"GameFontHighlightSmall","RIGHT",-4,0)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        if self.id<0 then GameTooltip:SetSpellByID(-self.id) else GameTooltip:SetItemByID(self.id) end
        if self.id>0 then
            local bags=C_Item.GetItemCount(self.id,false,false)
            GameTooltip:AddLine("Bags: "..bags,.55,1,.65)
            local uses=addon.uses and addon.uses(self.id,bags)
            if uses and uses~=bags then GameTooltip:AddLine("Available uses: "..uses,.55,1,.65) end
            local title=bankOpen and "Bank: " or "Bank (last visit): "
            GameTooltip:AddLine(db.bankStock and (title..bankCount(self.id)) or "Bank: Open your bank to check stock.",.47,.81,1)
        end
        if self.fed then GameTooltip:AddLine("Timer: Well Fed (shared food buff)",1,.82,.35) end
        if addon.schools[self.id] then GameTooltip:AddLine("Protection Potions",1,.82,.35) end
        if editing then GameTooltip:AddLine("Preview only",1,.82,.35) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave",function() GameTooltip:Hide() end)
end

local function anchor(region,point,x,y)
    region:ClearAllPoints()
    region:SetPoint(point,x,y)
end
local function arrange(row,i,protection)
    local card=state.cols>1 and not protection
    local s=skins[skin]
    local x,y=7,46+math.floor((i-1)/state.cols)*state.step
    if card then x=x+((i-1)%state.cols)*92 end
    if protection then y=46+state.listHeight+22+(i-state.visible-1)*20 end
    anchor(row,"TOPLEFT",x,-y)
    row:SetSize(card and 90 or width-14,protection and 20 or card and 94 or state.step)
    local size=card and 32 or protection and 17 or 22
    row.icon:SetSize(size,size)
    row.barWidth=card and 86 or 269
    local frozen=skin=="Frost"
    row.bar:SetVertexColor(1,1,1,1)
    row.bar:SetHeight(skin=="Ember" and 4 or frozen and 3 or 2)
    row.bar:ClearAllPoints()
    row.bar:SetPoint("BOTTOMLEFT",frozen and 28 or 2,0)
    if frozen then
        row.barWidth=row.barWidth-26
        row.bar:SetTexture(ice.."IceFill.tga")
    end
    row.rim:ClearAllPoints()
    row.rim:SetTexture(frozen and (ice.."IceFrame.tga") or "Interface\\Buttons\\UI-Quickslot2")
    local pad=frozen and 1 or 4
    row.rim:SetPoint("TOPLEFT",row.icon,"TOPLEFT",-pad,pad)
    row.rim:SetPoint("BOTTOMRIGHT",row.icon,"BOTTOMRIGHT",pad,-pad)
    row.tint:SetColorTexture(s.stripe[1],s.stripe[2],s.stripe[3],skin=="Moonlight" and .06 or card and .24 or i%2==1 and .18 or .07)
    row.line:SetColorTexture(s.accent[1],s.accent[2],s.accent[3],card and .65 or .22)
    row.bagIcon:SetShown(card and row.id>0)
    row.bankIcon:SetShown(card and row.id>0)
    row.nameText:SetWordWrap(card)
    row.nameText:SetJustifyH(card and "CENTER" or "LEFT")
    if card then
        anchor(row.icon,"TOP",0,-4)
        anchor(row.nameText,"TOP",0,-38)
        row.nameText:SetSize(86,24)
        anchor(row.timer,"BOTTOM",0,19)
        anchor(row.count,"BOTTOMRIGHT",-47,5)
        anchor(row.bank,"BOTTOMRIGHT",-4,6)
    else
        anchor(row.icon,"LEFT",3,0)
        anchor(row.count,"RIGHT",-83,0)
        anchor(row.bank,"RIGHT",-46,0)
        anchor(row.timer,"RIGHT",-4,0)
        anchor(row.nameText,"LEFT",29,0)
        row.nameText:SetSize(0,15)
        row.nameText:SetPoint("RIGHT",row.count,"LEFT",-5,0)
    end
end
-- Rebind only outside combat. The lower protection section stays pinned.
bind=function()
    GameTooltip:Hide()
    local n=state.visible
    local total=n+#state.potions
    for i=#rows+1,total do createRow(i) end
    for i,row in ipairs(rows) do
        local id
        if i<=n then id=state.items[offset+i] else id=state.potions[i-n] end
        row.id=id
        row.fed=id~=nil and id==state.food
        local usable=id and not editing and not addon.reagents[id]
        row:SetAttribute("type1",usable and (id<0 and "spell" or "item") or nil)
        row:SetAttribute("item1",usable and id>0 and ("item:"..id) or nil)
        row:SetAttribute("spell1",usable and id<0 and -id or nil)
        row:SetAttribute("unit",usable and id<0 and "player" or nil)
        if id then
            arrange(row,i,i>n)
            local text=addon.schools[id] or addon.title(id)
            text=text:gsub("^Scroll of Imbue ","Imbue: "):gsub("^Scroll of ","")
            row.nameText:SetText(text)
        end
        row:SetShown(id~=nil)
    end
    refresh()
end
local layoutPending
layout=function(settings,focus)
    if InCombatLockdown() then layoutPending=true; return end
    layoutPending=nil
    if addon.indexItems then addon.indexItems() end
    local items,potions={},{}
    local food,focusIndex
    local seen={}
    for _,target in ipairs(settings.tracked) do
        local id=addon.rank(target)
        local entry=id and addon.byID[id]
        if entry and not seen[id] then
            seen[id]=true
            if addon.schools[id] then
                table.insert(potions,id)
            else
                table.insert(items,id)
                if id==focus then focusIndex=#items end
                if entry[4]=="food" and not food then food=id end
            end
        end
    end
    if not db.noClass and not editing then
        for _,spell in ipairs(addon.classRows()) do items[#items+1]=spell end
    end
    state={all=items,protection=potions,food=food,groups=addon.groups(items)}
    if bankOpen then bankDirty=true;deferStock() end
    state.items,state.potions=ordered(state,inspect(state))
    offset=0
    measure(focusIndex)
end
measure=function(focusIndex)
    local items,potions=state.items,state.potions
    local gap=#potions>0 and 22 or 0
    local height=editing and 616 or UIParent:GetHeight()/panel:GetScale()-12
    positionGroup(spaceFor(groupList()))
    local room=height-81-gap-20*#potions-groupHeight
    local grid=skins[skin].grid
    local cols,step=grid and 3 or 1,grid and 96 or 25
    local lines=math.ceil(#items/cols)
    local shown=math.min(lines,math.max(1,math.floor(room/step)))
    local visible=math.min(#items,shown*cols)
    limit=(lines-shown)*cols
    state.cols,state.listHeight=cols,shown*step
    for _,col in ipairs(columns) do col:SetShown(not grid) end
    header:SetText(limit>0 and "Scroll" or db.context)
    offset=math.min(limit,focusIndex and math.max(0,(math.ceil(focusIndex/cols)-shown)*cols) or offset)
    state.visible,state.step=visible,step
    filterButton:SetText(db.missing and "Show all" or "Missing only")
    sortButton:SetText(db.sort and "Sort: On" or "Sort: Off")
    for _,button in ipairs({filterButton,sortButton,toolsButton,skinButton}) do button:SetEnabled(not editing) end
    divider:ClearAllPoints()
    divider:SetPoint("TOPLEFT",8,-48-state.listHeight)
    protectionTitle:ClearAllPoints()
    protectionTitle:SetPoint("TOPLEFT",10,-53-state.listHeight)
    protectionTitle:SetShown(#potions>0)
    divider:SetShown(#potions>0)
    local collapsed=db.minimized and not editing
    body:SetShown(not collapsed)
    minimizeButton:SetShown(not editing)
    minimizeButton:SetText(collapsed and "+" or "-")
    panel:SetHeight(collapsed and 31 or editing and 616 or 81+gap+state.listHeight+#potions*20+groupHeight)
    bind()
end
local function finish(saved)
    if saved then
        addon.saveBuild(db)
        if not db.activeTree then db.legacy={class=db.class,spec=db.spec,tracked=db.tracked,extra=db.extra} end
    end
    editing=false
    editButton:SetText("Edit")
    panel:SetWidth(width)
    place(db.scale or 1,db.x,db.y)
    layout(db)
    checkTalents()
end
local function edit()
    if not unlocked() then return end
    if picker then picker:Hide() end
    if editing then addon.cancelEdit(); return end
    editing=true
    panel:Show()
    editButton:SetText("Back")
    panel:ClearAllPoints()
    panel:SetSize(width+522,616)
    panel:SetScale(math.min(1,UIParent:GetWidth()/(width+540),UIParent:GetHeight()/636))
    if db.editorX and db.editorY then
        panel:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",db.editorX,db.editorY)
    else
        panel:SetPoint("CENTER")
    end
    addon.setup(db,finish,layout,panel)
end
local controls={}
local function button(text,x,y,w,action)
    local b=CreateFrame("Button",nil,y<0 and panel or body,"UIPanelButtonTemplate")
    controls[#controls+1]=b
    b.plate=b:CreateTexture(nil,"ARTWORK",nil,3)
    b.plate:SetAllPoints()
    b.plate:SetTexture(ice.."IcePlate.tga")
    b.plate:Hide()
    b:SetSize(w,19)
    b:SetPoint(y<0 and "TOPLEFT" or "BOTTOMLEFT",x,y)
    b:SetText(text)
    b:SetScript("OnClick",action)
    return b
end
editButton=button("Edit",width-77,-6,46,edit)
minimizeButton=button("-",width-29,-6,22,function()
    if editing or not unlocked() then return end
    GameTooltip:Hide()
    savePosition()
    place(db.scale or 1,db.x,db.y)
    db.minimized=not db.minimized
    if not db.minimized then invalidateStock() end
    measure()
end)
minimizeButton:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText(db.minimized and "Restore tracker" or "Minimize tracker")
    GameTooltip:Show()
end)
minimizeButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
enableDrag(editButton)
editButton:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Forever Buff Tracker")
    GameTooltip:AddLine("Drag here to move. Ctrl + wheel to resize.",1,1,1)
    if limit>0 then GameTooltip:AddLine("Scroll to see more items.",1,.82,.35) end
    GameTooltip:Show()
end)
editButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
button("-",7,-6,22,function() resize(-.05) end)
button("+",30,-6,22,function() resize(.05) end)

filterButton=button("Missing only",8,7,90,function()
    if unlocked() then db.missing=not db.missing; layout(db) end
end)
sortButton=button("Sort",100,7,72,function()
    if unlocked() then db.sort=not db.sort; layout(db) end
end)
toolsButton=button("Tools",174,7,57,function() if unlocked() then addon.tools() end end)

local function applySkin(key)
    skin=key
    local s=skins[key]
    decorate(panel,key)
    local frozen=key=="Frost"
    if frozen then crown:SetTexture(ice.."IcePlate.tga")
    else crown:SetColorTexture(s.stripe[1],s.stripe[2],s.stripe[3],key=="Classic" and .46 or .24) end
    for _,b in ipairs(controls) do
        b.plate:SetShown(frozen)
        b:SetNormalFontObject(frozen and "GameFontHighlightSmall" or "GameFontNormal")
    end
    rule:SetColorTexture(unpack(s.accent))
    jewel:SetShown(key=="Classic")
    divider:SetColorTexture(unpack(s.accent))
    for _,text in ipairs({heading,header,activeLabel,groupTitle,protectionTitle,unpack(columns)}) do
        text:SetTextColor(unpack(s.accent))
    end
end
local function chooseSkin(key)
    if not unlocked() then return end
    ForeverBuffTrackerSkin=key
    picker:Hide()
    applySkin(key)
    layout(db)
    checkTalents()
end
local function showSkins()
    if editing or not unlocked() then return end
    if not picker then
        picker=CreateFrame("Frame","ForeverBuffTrackerSkins",UIParent,"BackdropTemplate")
        picker:SetSize(660,408)
        picker:SetPoint("CENTER")
        picker:SetFrameStrata("DIALOG")
        picker:EnableMouse(true)
        decorate(picker,"Classic")
        label(picker,"GameFontNormalLarge","TOP",0,-18):SetText("Forever Buff Tracker")
        label(picker,"GameFontHighlight","TOP",0,-44):SetText("Choose a style for all characters")
        label(picker,"GameFontHighlightSmall","BOTTOM",0,17):SetText("Change anytime with /fbt skin")
        local icons={134719,134829,134940}
        local times={"Empty","01:42","28:15"}
        for i,key in ipairs({"Frost","Ember","Grove","Moonlight","Modern","Classic","Arcane"}) do
            local card=CreateFrame("Button",nil,picker,"BackdropTemplate")
            card:SetSize(150,146)
            card:SetPoint("TOPLEFT",18+((i-1)%4)*158+(i>4 and 79 or 0),-68-math.floor((i-1)/4)*154)
            decorate(card,key)
            local caption=label(card,"GameFontNormal","TOP",0,-13)
            caption:SetText(key)
            caption:SetTextColor(unpack(skins[key].accent))
            for j=1,3 do
                local grid=skins[key].grid
                local icon=card:CreateTexture(nil,"ARTWORK")
                local x,y=grid and 15+(j-1)*43 or 17,grid and -42 or -34-(j-1)*25
                icon:SetPoint("TOPLEFT",x,y)
                icon:SetSize(grid and 32 or 20,grid and 32 or 20)
                icon:SetTexture(icons[j])
                local time=label(card,"GameFontHighlightSmall","TOPLEFT",grid and x or 96,grid and -81 or y-4)
                time:SetText(times[j])
                time:SetTextColor(unpack((key=="Frost" and frostColors or colors)[j]))
                if not grid then
                    label(card,"GameFontHighlightSmall","TOPLEFT",42,y-4):SetText(({"Elixir","Oil","Flask"})[j])
                end
            end
            card.hint=label(card,"GameFontNormalSmall","BOTTOM",0,14)
            card:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            card:SetScript("OnClick",function() chooseSkin(key) end)
            picker[key]=card
        end
        picker:RegisterEvent("PLAYER_REGEN_DISABLED")
        picker:SetScript("OnEvent",function(self) self:Hide() end)
    end
    for key in pairs(skins) do
        picker[key].hint:SetText(key==skin and (ForeverBuffTrackerSkin and "Selected" or "Default") or "Select")
    end
    picker:Show()
end
skinButton=button("Skin",233,7,47,showSkins)

local initial=true
local waiting=false
local retries=0
local generation=0
local function schedule(delay)
    generation=generation+1
    local current=generation
    C_Timer.After(delay,function()
        if current==generation then checkTalents() end
    end)
end
checkTalents=function()
    if editing then return end
    if InCombatLockdown() then waiting=true; return end
    waiting=false
    if not skins[ForeverBuffTrackerSkin] then showSkins(); return end
    local class=addon.playerClass()
    local ok,tree,spec=pcall(addon.detectTree,class)
    if not ok or not tree then
        if initial and retries<3 then
            retries=retries+1
            schedule(1)
            return
        end
        if not db.class and class then
            db.class,db.spec=class,1
            db.tracked={unpack(addon.profiles[class][1][2])}
            layout(db)
        end
        if not db.welcomed then
            db.welcomed=true
            edit()
        end
        return
    end
    local switch=not initial and db.activeTree and db.activeTree~=tree
    local checkIntellect=class=="Mage" and not db.noClass and not addon.intellectKey
    initial=false
    if tree~=db.activeTree or not db.builds[tree] then
        addon.loadBuild(db,class,tree,spec)
        layout(db)
    elseif checkIntellect then
        -- The spell book can still be empty during ADDON_LOADED.
        layout(db)
    end
    if switch or not db.welcomed then
        db.welcomed=true
        edit()
    end
end

-- Only clear visual feedback. Keep secure buttons and item bindings intact.
local function pauseChecks()
    highlightUntil=0
    heading:SetText("Forever Buff Tracker")
    activeLabel:SetText("")
    drawGroup({})
    groupTitle:Hide()
    for _,row in ipairs(rows) do
        row.alert:Hide()
        row.bar:Hide()
        row.timer:SetText("")
        row.nameText:SetTextColor(1,1,1)
        row.rim:SetVertexColor(1,1,1)
        row.icon:SetDesaturated(false)
    end
end
local elapsed = 0
local function updateTracker(_,dt)
    elapsed = elapsed + dt
    if elapsed >= ((db and db.minimized and not editing) and 1 or .5) then elapsed = 0; tick() end
end
local pendingLevel
local function updateLevel(level)
    if not level or level<1 then return end
    if InCombatLockdown() then pendingLevel=level; return end
    pendingLevel=nil
    if level==addon.level then return end
    addon.level=level
    if editing then addon.refreshEditorLevel() else layout(db) end
end
local beforeDeath
local function remind(reason,previous)
    if InCombatLockdown() or not db.class or not state.all then return end
    local snapshot=inspect(state,true)
    local names={}
    for _,id in ipairs(state.all) do
        local v=snapshot[id]
        if v.required and ((previous and previous[id] and previous[id].active and not v.active)
            or (not previous and v.priority<=2)) then
            names[#names+1]=(id==state.food and "Well Fed" or addon.title(id))..(v.active and " (<5m)" or "")
        end
    end
    for _,entry in ipairs(groupList()) do names[#names+1]=entry.name end
    if #names>0 then
        highlightUntil=GetTime()+12
        print("|cffffc34dForever Buff Tracker • "..reason.."|r  "..table.concat(names,", "))
        tick()
    end
end
local function checkResurrection()
    if beforeDeath and not InCombatLockdown() and not UnitIsDeadOrGhost("player") then
        remind("After resurrection",beforeDeath)
        beforeDeath=nil
    end
end
-- Coalesce item responses, keep editor choices and defer secure row changes in combat.
local catalogDirty,catalogQueued
local function refreshCatalog()
    catalogQueued=false
    if not catalogDirty or InCombatLockdown() then return end
    catalogDirty=false
    if editing then addon.refreshEditorLevel() else layout(db) end
end
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,arg,success,spell)
    if event == "ADDON_LOADED" then
        if arg ~= name then return end
        self:UnregisterEvent(event)
        ForeverBuffTrackerDB = ForeverBuffTrackerDB or {}
        db = ForeverBuffTrackerDB
        applySkin(skins[ForeverBuffTrackerSkin] and ForeverBuffTrackerSkin or "Classic")
        for id,itemName in pairs(db.extra or {}) do addon.addExtra(id,itemName) end
        if not (addon.profiles[db.class] and addon.profiles[db.class][db.spec] and db.tracked) then
            db.class,db.spec,db.tracked=nil,nil,{}
        end
        if db.class then db.welcomed=true end
        if addon.initCatalog then addon.initCatalog(db) end
        addon.initBuilds(db)
        addon.level=math.max(1,UnitLevel("player"))
        addon.initTools(db,function() layout(db) end)
        place(db.scale or 1,db.x,db.y)
        panel:Show()
        layout(db)
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("READY_CHECK")
        self:RegisterEvent("GROUP_ROSTER_UPDATE")
        self:RegisterEvent("PLAYER_DEAD")
        self:RegisterEvent("PLAYER_ALIVE")
        self:RegisterEvent("PLAYER_UNGHOST")
        self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
        pcall(self.RegisterUnitEvent,self,"UNIT_INVENTORY_CHANGED","player")
        self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        self:RegisterEvent("PLAYER_LEVEL_UP")
        self:RegisterEvent("BAG_UPDATE_DELAYED")
        self:RegisterEvent("PLAYER_UPDATE_RESTING")
        self:RegisterEvent("BANKFRAME_OPENED")
        self:RegisterEvent("BANKFRAME_CLOSED")
        self:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
        self:RegisterEvent("GET_ITEM_INFO_RECEIVED")
        self:RegisterEvent("TRAIT_CONFIG_UPDATED")
        if addon.playerClass and addon.playerClass()=="Mage" then self:RegisterEvent("SPELLS_CHANGED") end
        self:RegisterEvent("ACTIVE_COMBAT_CONFIG_CHANGED")
        if not InCombatLockdown() then panel:SetScript("OnUpdate",updateTracker) end
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif event=="PLAYER_REGEN_DISABLED" then
        panel:SetScript("OnUpdate",nil)
        pauseChecks()
    elseif event=="BANKFRAME_OPENED" then
        bankOpen=true
        bankDirty=true
        refreshStock()
    elseif event=="BANKFRAME_CLOSED" then
        if bankDirty and not InCombatLockdown() then refreshStock() end
        bankOpen=false
        bankDirty=false
    elseif event=="PLAYERBANKSLOTS_CHANGED" or event=="BAG_UPDATE_DELAYED" or event=="PLAYER_UPDATE_RESTING" then
        if bankOpen then bankDirty=true end
        if event=="BAG_UPDATE_DELAYED" then addon.account(event) end
        if event~="PLAYERBANKSLOTS_CHANGED" or bankOpen then deferStock() end
    elseif event=="UNIT_INVENTORY_CHANGED" or event=="PLAYER_EQUIPMENT_CHANGED" then
        if event=="UNIT_INVENTORY_CHANGED" or arg==16 then addon.weaponChanged() end
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        addon.account(event,arg,spell)
    elseif event=="GROUP_ROSTER_UPDATE" then
        addon.resetProviders()
    elseif event=="READY_CHECK" then
        addon.resetProviders()
        remind("Ready check")
    elseif event=="PLAYER_DEAD" then
        beforeDeath=state.last or (not InCombatLockdown() and state.all and inspect(state))
    elseif (event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST") and beforeDeath then
        C_Timer.After(1,checkResurrection)
    elseif event=="PLAYER_LEVEL_UP" then
        updateLevel(tonumber(arg))
    elseif event=="PLAYER_ENTERING_WORLD" then
        addon.weaponChanged()
        addon.account(event)
        updateLevel(UnitLevel("player"))
        if resting() then invalidateStock() end
        refresh()
        schedule(.8)
    elseif event=="SPELLS_CHANGED" then
        if not db.noClass and not addon.intellectKey and not editing then schedule(.35) end
    elseif event=="TRAIT_CONFIG_UPDATED" or event=="ACTIVE_COMBAT_CONFIG_CHANGED" then
        schedule(.8)
    elseif event=="PLAYER_REGEN_ENABLED" then
        if resting() then deferStock() end
        if addon.autoProfile then addon.autoProfile() end
        if pendingLevel then updateLevel(pendingLevel) end
        addon.resetProviders()
        elapsed=0
        panel:SetScript("OnUpdate",updateTracker)
        if catalogDirty then refreshCatalog()
        elseif layoutPending then layout(db) elseif panel:IsShown() then tick() end
        checkResurrection()
        if waiting or not skins[ForeverBuffTrackerSkin] then schedule(.2) end
    elseif event=="GET_ITEM_INFO_RECEIVED" and addon.itemInfoReady and addon.itemInfoReady(arg,success) then
        catalogDirty=true
        if not catalogQueued and not InCombatLockdown() then
            catalogQueued=true
            C_Timer.After(.15,refreshCatalog)
        end
    end
end)

SLASH_FOREVERBUFFTRACKER1 = "/fbt"
SLASH_FOREVERBUFFTRACKER2 = "/foreverbufftracker"
SLASH_FOREVERBUFFTRACKER3 = "/fc"
SLASH_FOREVERBUFFTRACKER4 = "/firecheck"
SlashCmdList.FOREVERBUFFTRACKER = function(msg)
    if not unlocked() then return end
    msg = msg:lower():match("^%s*(.-)%s*$")
    if editing and (msg=="" or msg=="reset") then addon.cancelEdit() end
    if msg == "" then
        panel:SetShown(not panel:IsShown())
        if panel:IsShown() then invalidateStock() end
        refresh()
    elseif (msg=="bigger" or msg=="smaller") and not editing then
        if not panel:IsShown() then panel:Show();refresh() end
        resize(msg=="bigger" and .05 or -.05)
    elseif msg=="stock" then
        invalidateStock()
        refresh()
    elseif (msg=="skin" or msg=="skins") and not editing then showSkins()
    elseif msg=="group" and not editing then
        db.noGroupBuffs=not db.noGroupBuffs
        print("Forever Buff Tracker • Group buffs "..(db.noGroupBuffs and "off" or "on"))
        measure()
    elseif msg == "tools" and not editing then addon.tools()
    elseif msg == "edit" then
        edit()
    elseif msg == "reset" then
        db.minimized=nil
        db.x, db.y = nil, nil
        db.editorX, db.editorY = nil, nil
        place(1)
        panel:Show()
        layout(db)
    else
        print("Forever Buff Tracker: /fbt to toggle, /fbt skin to choose a style, /fbt group to toggle group reminders, /fbt edit to choose items, /fbt tools to check stock, /fbt reset to restore size and position.")
    end
end

if ForeverSuite then
    local S=ForeverSuite
    S.buffs={name="buff list"}
    function S.buffs.write()
        local t={db.sort and 1 or 0,db.missing and 1 or 0,db.noClass and 1 or 0}
        for _,id in ipairs(db.tracked) do
            t[#t+1]=id
            t[#t+1]=db.minimum[addon.rank(id) or id] or 1
        end
        return t
    end
    function S.buffs.read(t)
        assert(#t>=3 and #t%2==1 and #t<=2003)
        local list,stock={},{}
        for i=1,3 do t[i]=S.number(t[i],0,1)==1 end
        for i=4,#t,2 do
            local id=S.number(t[i],1,10000000)
            assert(addon.byID[id])
            list[#list+1]=id
            stock[addon.rank(id) or id]=S.number(t[i+1],0,999999)
        end
        return function()
            assert(not editing and not ForeverBuffTrackerTools:IsShown())
            db.sort,db.missing,db.noClass=t[1],t[2],t[3]
            db.tracked=list
            for id,n in pairs(stock) do db.minimum[id]=n end
            addon.saveBuild(db)
            layout(db)
        end
    end
end
