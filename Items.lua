local _,addon=...
-- Item identities come from our presets, saved selections or an explicit player action.
-- Resolve display data through the running client, never through an external service.
local catalog,byID={},{}
addon.catalog,addon.byID=catalog,byID
local pending,failed={},{}
local learned
local categories={[1]="Potions",[2]="Elixirs",[3]="Flasks",[4]="Scrolls",
    [5]="Food & Drink",[6]="Enhancements",[7]="Bandages"}
local function valid(id)
    return type(id)=="number" and id>0 and id<=2147483647 and id%1==0
end
local function index(entry)
    entry.search=(entry[2].." "..entry[3].." "..(entry.subtype or "").." "..entry[1]):lower()
end
function addon.addItem(id,title)
    if not valid(id) then return end
    local entry=byID[id]
    if not entry then
        entry={id,type(title)=="string" and title or ("Item #"..id),"Added"}
        byID[id]=entry
        catalog[#catalog+1]=entry
        index(entry)
    end
    return entry
end
addon.addExtra=addon.addItem
function addon.initCatalog(db)
    if type(db.knownItems)~="table" then db.knownItems={} end
    learned=db.knownItems
    for id in pairs(learned) do addon.addItem(id) end
    for _,id in ipairs(db.tracked or {}) do addon.addItem(id) end
end
local function resolve(entry)
    local id=entry[1]
    if entry[5] then return true end
    if pending[id] or failed[id] or InCombatLockdown() then return false end
    local name,_,_,_,level,_,subtype,_,_,_,_,class,sub=C_Item.GetItemInfo(id)
    if not name then
        pending[id]=true
        if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
        return false
    end
    if not class and C_Item.GetItemInfoInstant then
        class,sub=select(6,C_Item.GetItemInfoInstant(id))
    end
    entry[2],entry[5],entry.subtype=name,math.max(1,level or 1),subtype
    if addon.reagents[id] then entry[3]="Supplies"
    elseif class==0 then entry[3]=categories[sub] or subtype or "Consumables"
    else entry[3]=subtype or "Supplies" end
    if entry.food then
        entry[4]="food"
    elseif class==0 and sub==5 then
        local spell=C_Item.GetItemSpell and C_Item.GetItemSpell(id)
        local drink=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(430)
        if spell and spell~=drink then entry[4]="food" end
    end
    index(entry)
    return true
end
function addon.itemInfoReady(id,success)
    if not pending[id] then return end
    pending[id]=nil
    if success==false then failed[id]=true;return end
    return true
end
function addon.retryMissing()
    if not InCombatLockdown() then wipe(failed) end
end
function addon.allowed(id)
    local entry=byID[id] or addon.addItem(id)
    return entry and resolve(entry) and entry[5]<=addon.level
end
function addon.filter(pool,query,selected,mode)
    local result={}
    query=query:lower():match("^%s*(.-)%s*$")
    for _,entry in ipairs(pool) do
        if (mode~=3 or selected[entry[1]]) and addon.allowed(entry[1]) and entry.search:find(query,1,true) then
            result[#result+1]=entry
        end
    end
    if mode==2 then
        table.sort(result,function(a,b)
            if a[2]==b[2] then return a[1]<b[1] end
            return a[2]<b[2]
        end)
    end
    return result
end
-- Explicit Add ID and Bags may grow the local list. Persist only validated IDs.
function addon.learnItem(id)
    if InCombatLockdown() or not valid(id) then return end
    local entry=byID[id]
    if not entry then
        local class=C_Item.GetItemInfoInstant and select(6,C_Item.GetItemInfoInstant(id))
        if not class then
            class=select(12,C_Item.GetItemInfo(id))
            if not class then return nil,"Unknown ID or loading. Try again shortly." end
        end
        if class~=0 then return nil,"That item is not a consumable." end
        entry=addon.addItem(id)
        learned[id]=true
    end
    failed[id]=nil
    if not resolve(entry) then return nil,"Item data is loading. Try again shortly." end
    if entry[5]>addon.level then return nil,"Requires a higher level." end
    return true
end
function addon.learnBags()
    local api=C_Container
    if InCombatLockdown() or not api or not api.GetContainerNumSlots or not api.GetContainerItemID then return end
    local seen={}
    for bag=0,(NUM_BAG_SLOTS or 4) do
        for slot=1,api.GetContainerNumSlots(bag) do
            local id=api.GetContainerItemID(bag,slot)
            if not (issecretvalue and issecretvalue(id)) and valid(id) and not seen[id] then
                seen[id]=true
                if not byID[id] and C_Item.GetItemInfoInstant and select(6,C_Item.GetItemInfoInstant(id))==0 then
                    addon.learnItem(id)
                end
            end
        end
    end
end
