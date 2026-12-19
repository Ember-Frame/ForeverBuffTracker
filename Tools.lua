local _,addon=...
local db,redraw
local function ids()
    local items,seen={},{}
    for _,target in ipairs(db.tracked) do
        local id=addon.rank(target)
        if id and id>0 and not seen[id] then seen[id]=true; items[#items+1]=id end
    end
    return items
end
local function count(id) return C_Item.GetItemCount(id,false,false) end
local function minimum(id)
    if db.minimum[id]~=nil then return db.minimum[id] end
    return 1
end
local function needed(id,bags) return math.max(0,minimum(id)-bags) end
function addon.uses(id,bags)
    return math.max(bags or count(id),C_Item.GetItemCount(id,false,true) or 0)
end
local function saveContext()
    db.contexts[db.context]={builds=db.builds,activeTree=db.activeTree,class=db.class,
        spec=db.spec,tracked=db.tracked,extra=db.extra,legacy=db.legacy,minimum=db.minimum}
end
local function switch(context)
    if context==db.context or InCombatLockdown() then return end
    saveContext()
    local tree=db.activeTree
    local saved=db.contexts[context]
    db.context=context
    db.minimum=saved and saved.minimum or {}
    db.builds=saved and saved.builds or {}
    db.legacy=saved and saved.legacy or nil
    if saved then
        db.class,db.spec,db.tracked,db.extra=saved.class,saved.spec,saved.tracked,saved.extra
        db.activeTree=saved.activeTree
    else
        db.tracked={unpack(db.tracked)}
        db.extra=CopyTable(db.extra or {})
        addon.saveBuild(db)
    end
    if tree and db.activeTree~=tree then
        local class=addon.playerClass()
        local _,spec=addon.detectTree(class)
        addon.loadBuild(db,class,tree,spec or 1)
    end
    for id,title in pairs(db.extra or {}) do addon.addExtra(id,title) end
    redraw()
end

-- Count uses only when a matching player cast and an inventory charge drop
-- are both observed. Trading or banking a stack alone never increments usage.
local bySpell,charges,casts={},{},{}
local function indexItems()
    if InCombatLockdown() then return end
    wipe(bySpell)
    for _,id in ipairs(ids()) do
        local _,effect=C_Item.GetItemSpell(id)
        if effect then
            bySpell[effect]=bySpell[effect] or {}
            table.insert(bySpell[effect],id)
            if db.record and not charges[id] then charges[id]=C_Item.GetItemCount(id,false,true) end
        end
    end
end
addon.indexItems=indexItems
local function checkUse(id,final)
    if not casts[id] then return end
    local current=C_Item.GetItemCount(id,false,true)
    local used=charges[id] and current<charges[id]
    if not final and not used then return end
    if db.record and used then db.used[id]=(db.used[id] or 0)+1 end
    charges[id],casts[id]=current,nil
    if addon.itemUsed then addon.itemUsed(id) end
end
local function itemCast(spell)
    local matching=bySpell[spell]
    if not matching then return end
    for _,id in ipairs(matching) do
        local stamp=GetTime()
        casts[id]=stamp
        checkUse(id,false)
        if casts[id] then
            C_Timer.After(.8,function()
                if casts[id]==stamp then checkUse(id,true) end
            end)
        end
    end
end
local function record(on)
    db.record=on
    wipe(charges); wipe(casts)
    if on then db.used={}; db.started=date("%d %b %H:%M"); indexItems() end
end
function addon.autoProfile()
    if not db.autoProfile or InCombatLockdown() or ForeverBuffTrackerSetup:IsShown() then return end
    local _,kind=IsInInstance()
    local nextName=({raid="Raid",party="Dungeon",arena="PvP",pvp="PvP"})[kind]
    if not nextName then nextName=addon.level<60 and "Leveling" or "Raid" end
    switch(nextName)
end
local function zone()
    local _,kind=IsInInstance()
    local raid=kind=="raid"
    if raid and not db.inRaid and not db.record then
        if db.leftRaid and time()-db.leftRaid<1800 then
            db.record=true
        else record(true) end
        db.autoRecord=true
        db.leftRaid=nil
    end
    if not raid and db.autoRecord then record(false); db.autoRecord=nil; db.leftRaid=time() end
    db.inRaid=raid
    indexItems()
end
local window=CreateFrame("Frame","ForeverBuffTrackerTools",UIParent,"BackdropTemplate")
window:SetSize(500,500)
window:SetPoint("CENTER")
window:SetFrameStrata("DIALOG")
window:SetMovable(true)
window:SetClampedToScreen(true)
window:EnableMouse(true)
window:RegisterForDrag("LeftButton")
window:SetScript("OnDragStart",window.StartMoving)
window:SetScript("OnDragStop",window.StopMovingOrSizing)
window:SetBackdrop({bgFile="Interface\\DialogFrame\\UI-DialogBox-Background",edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",edgeSize=26,insets={left=8,right=8,top=8,bottom=8}})
if ForeverSuite then ForeverSuite.skin(window) end
window:Hide()
local function label(x,y,t)
    local f=window:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    f:SetPoint("TOPLEFT",x,-y)
    f:SetText(t)
    return f
end
local function button(x,y,w,t,cb)
    local b=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(w,22)
    b:SetText(t)
    b:SetScript("OnClick",cb)
    return b
end
local function field(x,y)
    local f=CreateFrame("EditBox",nil,window,"InputBoxTemplate")
    f:SetPoint("TOPLEFT",x,-y)
    f:SetSize(58,20)
    f:SetAutoFocus(false)
    f:SetMaxLetters(10)
    f:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    f:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return f
end
local head=label(22,21,"")
local info=label(22,415,"")
local help=label(22,437,"")
local rows,profiles,tabs={}, {}, {}
local view,first,contents=1,1,{}
local function commit()
    local valid=true
    for _,row in ipairs(rows) do
        if row.id then
            local n=tonumber(row.min:GetText())
            local gold=tonumber((row.price:GetText():gsub(",",".")))
            if n and n>=0 and n<=99999 then db.minimum[row.id]=math.floor(n)
            else valid=false end
            if gold and gold>=0 then
                db.prices[row.id]=math.floor(gold*10000+.5)
            else valid=false end
            row.min:ClearFocus()
            row.price:ClearFocus()
        end
    end
    return valid
end
local function cost(id) return (db.used[id] or 0)*(db.prices[id] or 0) end
local function money(v) return string.format("%.4fg",v/10000) end
local names={"Item","Bags","Min","Gold / use","Short"}
local cols={}
for i,x in ipairs({22,222,266,342,424}) do cols[i]=label(x,134,names[i]) end
local action,classes,sort,auto
local function draw()
    auto:SetText(db.autoProfile and "Auto: On" or "Auto: Off")
    contents={}
    local total,unknown=0,0
    if view==2 then
        for id,n in pairs(db.used) do
            contents[#contents+1]=id
            total=total+cost(id)
            if (db.prices[id] or 0)==0 then unknown=unknown+n end
        end
        table.sort(contents)
    else
        for _,id in ipairs(ids()) do
            contents[#contents+1]=id
        end
    end
    first=math.min(first,math.max(1,#contents-9))
    head:SetText("Forever Buff Tracker    /    "..db.context.."    /    "..(db.activeTree or db.class or "Setup"))
    for name,b in pairs(profiles) do b:SetEnabled(name~=db.context) end
    for i,b in ipairs(tabs) do b:SetEnabled(view~=i) end
    classes:SetText(db.noClass and "Class buffs: Off" or "Class buffs: On")
    sort:SetText(db.sort and "Sort: Missing first" or "Sort: Manual")
    action:SetText(db.record and "Stop session" or "New session")
    cols[2]:SetText(view==2 and "Used" or "Bags")
    cols[3]:SetText(view==2 and "" or "Min")
    cols[5]:SetText(view==2 and "Cost" or "Short")
    for i,row in ipairs(rows) do
        local id=contents[first+i-1]
        row.id=id
        row.title:SetShown(id~=nil)
        row.count:SetShown(id~=nil)
        row.min:SetShown(id~=nil and view~=2)
        row.price:SetShown(id~=nil)
        row.result:SetShown(id~=nil)
        if id then
            row.title:SetText(addon.title(id))
            local bags
            if view==2 then row.count:SetText(db.used[id])
            else
                bags=count(id)
                local uses=addon.uses(id,bags)
                row.count:SetText(bags==uses and bags or bags.."/"..uses)
            end
            row.min:SetText(tostring(minimum(id)))
            row.price:SetText(tostring((db.prices[id] or 0)/10000))
            row.result:SetText(view==2 and ((db.prices[id] or 0)>0 and money(cost(id)) or "?") or needed(id,bags))
        end
    end
    local range=#contents==0 and "No items" or string.format("%d–%d / %d",first,math.min(first+9,#contents),#contents)
    info:SetText(range.."    "..(view==2 and (money(total).."  ·  "..unknown.." unpriced uses") or "Bags / uses for charged items. Min sets your bag target."))
    help:SetText(view==2 and ((db.started or "No session").."  ·  New session replaces previous totals.") or "Edit changes the items in the active profile. Set Min to zero to ignore shortages.")
end
for i=1,10 do
    local y=155+25*(i-1)
    local row={title=label(22,y+4,""),count=label(222,y+4,""),min=field(268,y),price=field(343,y),result=label(424,y+4,"")}
    row.title:SetWidth(195)
    row.title:SetWordWrap(false)
    row.title:SetJustifyH("LEFT")
    rows[i]=row
end
for i,name in ipairs({"Leveling","Dungeon","Raid","PvP"}) do
    profiles[name]=button(21+(i-1)*115,42,112,name,function()
        commit(); db.autoProfile=false; switch(name); first=1; draw()
    end)
end
for i,name in ipairs({"Stock","Raid costs"}) do
    tabs[i]=button(21+(i-1)*230,102,227,name,function()
        commit(); view=i; first=1; draw()
    end)
end
classes=button(21,70,145,"",function()
    if not InCombatLockdown() then commit(); db.noClass=not db.noClass; redraw(); draw() end
end)
sort=button(169,70,152,"",function()
    if not InCombatLockdown() then commit(); db.sort=not db.sort; redraw(); draw() end
end)
action=button(324,70,153,"",function()
    commit(); db.autoRecord=nil; db.leftRaid=nil; record(not db.record); view=2; first=1; draw()
end)
button(21,456,70,"Prev",function() commit(); first=math.max(1,first-10); draw() end)
button(94,456,70,"Next",function() commit(); if first+10<=#contents then first=first+10 end; draw() end)
auto=button(167,456,87,"",function()
    if InCombatLockdown() then return end
    commit()
    db.autoProfile=not db.autoProfile
    addon.autoProfile()
    draw()
end)
button(257,456,110,"Apply",function() commit(); draw() end)
button(370,456,107,"Close",function() commit(); window:Hide() end)
function addon.tools()
    if window:IsShown() then commit(); window:Hide(); return end
    window:SetScale(math.min(1,UIParent:GetHeight()/520,UIParent:GetWidth()/520))
    first=1; window:Show(); draw()
end
function addon.initTools(settings,refresh)
    db,redraw=settings,refresh
    db.minimum=db.minimum or {}
    if db.autoProfile==nil then db.autoProfile=true end
    db.prices=db.prices or {}
    db.used=db.used or {}
    db.contexts=db.contexts or {}
    db.context=db.context or (addon.level<60 and "Leveling" or "Raid")
    if db.sort==nil then db.sort=true end
end
function addon.refreshStockTools()
    if window:IsShown() and view==1 and (not GetCurrentKeyBoardFocus or not GetCurrentKeyBoardFocus()) then draw() end
end
function addon.account(event,unit,spell)
    if event=="PLAYER_ENTERING_WORLD" then
        if window:IsShown() then commit() end
        addon.autoProfile()
        zone()
        if window:IsShown() then draw() end
    elseif event=="BAG_UPDATE_DELAYED" then
        for id in pairs(casts) do checkUse(id,false) end
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" and unit=="player" and not (issecretvalue and issecretvalue(spell)) then itemCast(spell)
    end
end

