local _, addon = ...
local window=CreateFrame("Frame","ForeverBuffTrackerSetup",UIParent,"BackdropTemplate")
window:SetSize(522,616)
window:Hide()
local separator=window:CreateTexture(nil,"BACKGROUND")
separator:SetColorTexture(.75,.59,.31,.52)
separator:SetSize(1,582)
separator:SetPoint("LEFT",3,0)
local db,apply,preview,class,spec,mode,offset,selected,pool,results
local targets,locked={},{}
local choices,roles,tabs,rows={},{},{},{}
local function text(x,y,font,value)
    local f=window:CreateFontString(nil,"OVERLAY",font)
    f:SetPoint("TOPLEFT",x,-y)
    f:SetText(value)
    return f
end
local function button(x,y,w,caption,click)
    local b=CreateFrame("Button",nil,window,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(w,23)
    b:SetText(caption)
    b:SetScript("OnClick",click)
    return b
end
text(24,18,"GameFontNormalLarge","Edit tracker")
text(416,21,"GameFontDisableSmall","Drag to move")
addon.editorHeader=CreateFrame("Frame",nil,window)
addon.editorHeader:SetPoint("TOPLEFT",8,-5)
addon.editorHeader:SetSize(504,55)
local prompt=text(24,44,"GameFontHighlight","Choose your class")
local summary=text(23,550,"GameFontNormalSmall","")
local search=CreateFrame("EditBox",nil,window,"InputBoxTemplate")
search:SetSize(257,24)
search:SetPoint("TOPLEFT",31,-214)
search:SetAutoFocus(false)
search:SetMaxLetters(80)
search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
local hint=text(32,220,"GameFontDisableSmall","Name, category or ID")
local function selection()
    local tracked,extra,seen={},{},{}
    local function append(entry)
        local id=entry[1]
        if selected[id] and not seen[id] then
            table.insert(tracked,targets[id] or id)
            if db.knownItems[id] then extra[id]=entry[2] end
            seen[id]=true
        end
    end
    for _,entry in ipairs(pool) do append(entry) end
    for _,entry in ipairs(addon.catalog) do append(entry) end
    for _,id in ipairs(locked) do
        table.insert(tracked,id)
        local entry=addon.byID[id]
        if entry and db.knownItems[id] then extra[id]=entry[2] end
    end
    return tracked,extra
end
local function updatePreview(focus)
    if not InCombatLockdown() then
        local tracked=selection()
        preview({class=class,spec=spec,tracked=tracked},focus)
    end
end
local function draw()
    local total=0
    for _ in pairs(selected) do total=total+1 end
    local last=math.min(offset+12,#results)
    summary:SetText(string.format("%d tracked     %d–%d of %d",total,#results>0 and offset+1 or 0,last,#results))
    for i,b in ipairs(rows) do
        local entry=results[offset+i]
        b:SetShown(entry~=nil)
        if entry then
            b.id=entry[1]
            b.mark:SetChecked(selected[b.id] or false)
            b.icon:SetTexture(C_Item.GetItemIconByID(b.id) or 134400)
            b.title:SetText(entry[2])
            b.info:SetText("Lv "..(entry[5] or 1).."   #"..b.id)
        end
    end
end
local function filter()
    offset=0
    local q=search:GetText()
    hint:SetShown(q=="")
    results=addon.filter(mode==1 and pool or addon.catalog,q,selected,mode)
    for i,b in ipairs(tabs) do b:SetEnabled(i~=mode) end
    draw()
end
local function changeMode(n)
    mode=n
    search:SetText("")
    filter()
end
local function choose(c,s,defaults,draft)
    if InCombatLockdown() then summary:SetText("Edit after combat."); return end
    class,spec=c,s
    local profiles=addon.profiles[c]
    local usingSaved=not defaults and db.class==c and db.spec==s and db.tracked
    selected,pool,targets,locked={},{},{},{}
    for _,id in ipairs(draft or usingSaved or profiles[s][2]) do
        local shown=addon.rank(id)
        if shown then
            selected[shown]=true
            targets[shown]=id
        else
            table.insert(locked,id)
        end
    end
    tabs[1]:SetText(addon.level<60 and "Leveling picks" or "Raid picks")
    local included={}
    local function recommend(target)
        local id=addon.rank(target)
        if not id then return end
        targets[id]=targets[id] or target
        if not included[id] and addon.byID[id] then
            table.insert(pool,addon.byID[id])
            included[id]=true
        end
    end
    for _,id in ipairs(profiles[s][2]) do recommend(id) end
    if c=="Mage" then
        for _,id in ipairs({277493,277500,277501,277502,277494,213564}) do recommend(id) end
    end
    for _,id in ipairs({13457,13458,13459,13456,13461,13460,14530}) do recommend(id) end
    if addon.level<60 then
        -- Keep the class recommendations first, then offer other buff options.
        for _,entry in ipairs(addon.catalog) do
            local classes=entry[6]
            if classes and classes[c] and addon.allowed(entry[1]) then
                recommend(entry[1])
            end
        end
    end
    for i,b in ipairs(choices) do b:SetEnabled(addon.classes[i]~=c) end
    for i,b in ipairs(roles) do
        b:SetShown(profiles[i]~=nil)
        if profiles[i] then b:SetText(profiles[i][1]); b:SetEnabled(i~=s) end
    end
    prompt:SetText("Level "..addon.level.."   "..(db.activeTree and "Active tree: "..db.activeTree or "Choose your class and role").."    |cffffd100"..c.." / "..profiles[s][1].."|r")
    if draft then
        local first=offset
        filter()
        offset=math.min(first,math.max(0,math.floor((#results-1)/12)*12))
        draw()
    else changeMode(1) end
    updatePreview()
end
function addon.refreshEditorLevel()
    local draft=selection()
    choose(class,spec,false,draft)
end
for i,c in ipairs(addon.classes) do
    choices[i]=button(22+160*((i-1)%3),64+25*math.floor((i-1)/3),157,c,function()
        choose(c,c==db.class and db.spec or 1)
    end)
end
for i=1,4 do roles[i]=button(22+120*(i-1),144,117,"",function() choose(class,i) end) end
for i,t in ipairs({"Raid picks","Item catalog","Selected"}) do
    tabs[i]=button(22+160*(i-1),182,157,t,function() changeMode(i) end)
end
for i=1,12 do
    local b=CreateFrame("Button",nil,window)
    b:SetSize(478,24)
    b:SetPoint("TOPLEFT",22,-245-24*(i-1))
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b.mark=CreateFrame("CheckButton",nil,b,"UICheckButtonTemplate")
    b.mark:SetSize(24,24)
    b.mark:SetPoint("LEFT")
    b.mark:EnableMouse(false)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetPoint("LEFT",28,0)
    b.icon:SetSize(21,21)
    b.title=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    b.title:SetPoint("LEFT",55,0)
    b.title:SetWidth(259)
    b.title:SetWordWrap(false)
    b.title:SetJustifyH("LEFT")
    b.info=b:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    b.info:SetPoint("RIGHT",-4,0)
    b:SetScript("OnClick",function(self)
        if InCombatLockdown() then summary:SetText("Edit after combat."); return end
        selected[self.id]=not selected[self.id] or nil
        if mode==3 then
            results=addon.filter(addon.catalog,search:GetText(),selected,3)
            if offset>=#results then offset=math.max(0,offset-12) end
        end
        draw()
        updatePreview(self.id)
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.id)
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    rows[i]=b
end
local function scroll(step)
    GameTooltip:Hide()
    offset=math.max(0,math.min(offset+step,math.floor(math.max(0,#results-1)/12)*12))
    draw()
end
window:EnableMouseWheel(true)
window:SetScript("OnMouseWheel",function(_,d) scroll(d>0 and -12 or 12) end)
button(356,542,68,"Prev",function() scroll(-12) end)
button(430,542,68,"Next",function() scroll(12) end)
search:SetScript("OnTextChanged",function() if selected then filter() end end)
button(298,214,58,"Bags",function()
    if InCombatLockdown() then summary:SetText("Edit after combat.");return end
    addon.learnBags()
    changeMode(2)
end)
local function addID()
    if InCombatLockdown() then summary:SetText("Edit after combat."); return end
    local id=tonumber(search:GetText():match("^%s*(%d+)%s*$") or search:GetText():match("item:(%d+)"))
    if not id or id<1 or id>2147483647 then summary:SetText("Enter a numeric item ID first."); return end
    local ok,message=addon.learnItem(id)
    if not ok then summary:SetText(message or "Check the item ID.");return end
    search:SetText(tostring(id))
    selected[id]=true
    updatePreview(id)
    mode=2
    filter()
end
button(364,214,78,"Add ID",addID)
button(446,214,52,"Clear",function() search:SetText("") end)
search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
button(23,573,112,"Defaults",function() choose(class,spec,true) end)
button(274,573,104,"Cancel",function() addon.cancelEdit() end)
button(384,573,114,"Save",function()
    if InCombatLockdown() then summary:SetText("Save after combat."); return end
    local tracked,extra=selection()
    db.class,db.spec,db.tracked,db.extra=class,spec,tracked,extra
    search:ClearFocus()
    window:Hide()
    apply(true)
end)
function addon.cancelEdit()
    if InCombatLockdown() then summary:SetText("Close after combat."); return end
    search:ClearFocus()
    window:Hide()
    apply(false)
end
function addon.setup(settings,onSave,onPreview,parent)
    db,apply,preview=settings,onSave,onPreview
    addon.retryMissing()
    window:SetParent(parent)
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT",parent,"TOPLEFT",addon.trackerWidth,0)
    local _,token=UnitClass("player")
    local initial="Mage"
    for _,c in ipairs(addon.classes) do if c:upper()==token then initial=c end end
    choose(db.class or initial,db.spec or 1)
    window:Show()
end
