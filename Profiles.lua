local _, addon = ...
addon.classes = {"Druid","Hunter","Mage","Paladin","Priest","Rogue","Shaman","Warlock","Warrior"}
addon.reagents = { [5140]=true,[17020]=true,[17021]=true,[17026]=true,[17028]=true,
    [17029]=true,[17030]=true,[17031]=true,[17032]=true,[17033]=true,[17056]=true,[21177]=true }
local function list(base,...)
    local result = {}
    for _,id in ipairs(base) do result[#result+1]=id end
    for _,id in ipairs({...}) do result[#result+1]=id end
    return result
end
local caster = {13512,13454,250337,250341,20750,13935,250937}
local heal = {13511,250333,250341,250338,20747,249870,250949,20520}
local physical = {13452,12451,12460,13928,250943}
local tank = {13510,250329,13452,12451,250081,13455,13457}
local mage = {13512,13454,250337,250341,20750,277493}
local function mageList(imbue,elixir)
    local items = list(mage,imbue)
    if elixir then table.insert(items,3,elixir) end
    return list(items,13935,250937,8008)
end
addon.profiles = {
    Mage={{"Fire",mageList(277500,6373)},{"Frost",mageList(277501,17708)},{"Arcane",mageList(277502)}},
    Warrior={{"Damage",list(physical,274275,13442,12404)},{"Tank",list(tank,13442,12404)}},
    Hunter={{"Ranged", {274274,13452,12460,13928,250943,8412}}},
    Rogue={{"Melee",list(physical,274275,8928,7676,5140)}},
    Warlock={{"Shadow",list(caster,9264,9421,16896)},{"Fire",list(caster,6373,9421,16896)}},
    Priest={{"Healing",list(heal,17029)},{"Shadow",list(caster,9264,17029)}},
    Paladin={{"Holy",list(heal,21177)},{"Protection",list(tank,3829,21177)},{"Retribution",list(physical,13512,21546,3829,21177)}},
    Shaman={{"Restoration",list(heal,17030)},{"Elemental",list(caster,250343,17030)},{"Enhancement",list(physical,3829,17030)}},
    Druid={{"Restoration",list(heal,17026)},{"Balance",list(caster,250343,17026)},{"Feral",list(physical,274275,17026)},{"Bear",list(tank,17026)}},
}
addon.byID = {}
local function index(entry)
    addon.byID[entry[1]]=entry
    entry.search=(entry[2].." "..entry[3].." "..entry[1]):lower()
end
for _,entry in ipairs(addon.catalog) do index(entry) end

function addon.addExtra(id,title)
    if addon.byID[id] then return end
    local entry={id,title,"Added"}
    index(entry)
    table.insert(addon.catalog,entry)
end

-- Store the target rank in each profile. Resolve it only for display and use.
addon.level=60
local ranks={
    [13454]={9155,250342,247754}, [250337]={250354,250353,3383},
    [250341]={20007,250340,250339}, [20750]={20746,20744}, [20747]={20745},
    [277493]={277483,275069}, [277500]={277497,274947}, [277501]={277485},
    [277502]={277494}, [8008]={8007,5513,5514},
    [13935]={6887,21217,21072,5095,2682},
    [250937]={250936,250935,250934,250933,250932},
    [250943]={250942,250941,250940,250939,250938},
    [250949]={250948,250947,250946,250945,250944},
    [250333]={250332,250331,250330}, [250338]={250346,250345,250344},
    [249870]={249869,249868,249867,249866,249865},
    [13452]={9187,8949,3390,2457}, [13928]={3728,1017,2684,2680},
    [12451]={9206,3391,2454}, [12460]={247755},
    [250329]={250335,250334,3825,2458}, [250081]={6038,3665,5479,5472},
    [8928]={8927,8926,6950,6949,6947}, [12404]={7964,2871,2863,2862},
    [13442]={5633,5631}, [9421]={5510,5509,5511,5512},
    [13457]={6049}, [13456]={6050}, [13458]={6052}, [13459]={6048}, [13460]={6051},
}
-- Some endgame supplies have no level listed on their tooltip.
local suggestedAt={[12451]=55,[12460]=55,[16896]=60,[17026]=50,[17029]=60,
    [21177]=52,[17030]=30,[5140]=22,[20520]=55,[14530]=50}
function addon.allowed(id)
    local entry=addon.byID[id]
    if not entry then return false end
    local level=entry[5]
    if not level then
        local title,_,_,_,required=C_Item.GetItemInfo(id)
        if not title then return false end
        entry[5]=required or 1
        level=entry[5]
    end
    return level<=addon.level
end
function addon.rank(id)
    if addon.allowed(id) and (suggestedAt[id] or 1)<=addon.level then return id end
    if ranks[id] then
        for _,lower in ipairs(ranks[id]) do
            if addon.allowed(lower) then return lower end
        end
    end
end
function addon.filter(pool,query,selected,mode)
    local result={}
    query=query:lower():match("^%s*(.-)%s*$")
    for _,entry in ipairs(pool) do
        if addon.allowed(entry[1]) and (mode~=3 or selected[entry[1]]) and entry.search:find(query,1,true) then
            result[#result+1]=entry
        end
    end
    return result
end

-- The three Forever talent trees are ordered left to right. Several trees
-- share a starter list, but each tree keeps its own saved choices.
local trees={
    Mage={{"Arcane",3},{"Fire",1},{"Frost",2}},
    Warrior={{"Arms",1},{"Fury",1},{"Protection",2}},
    Rogue={{"Assassination",1},{"Combat",1},{"Subtlety",1}},
    Hunter={{"Beast Mastery",1},{"Marksmanship",1},{"Survival",1}},
    Priest={{"Discipline",1},{"Holy",1},{"Shadow",2}},
    Paladin={{"Holy",1},{"Protection",2},{"Retribution",3}},
    Druid={{"Balance",2},{"Feral",3},{"Restoration",1}},
    Shaman={{"Elemental",2},{"Enhancement",3},{"Restoration",1}},
    Warlock={{"Affliction",1},{"Demonology",1},{"Destruction",2}},
}
function addon.playerClass()
    local _,token=UnitClass("player")
    for class in pairs(trees) do
        if class:upper()==token then return class end
    end
end

function addon.detectTree(class)
    local api=C_SpecializationInfo
    if not C_Traits or not api or not trees[class] then return end
    local slot=api.GetActiveSpecGroup()
    local config=slot and api.GetCombatConfigIDForSpecGroup(slot)
    if not config then return end
    if C_Traits.ConfigHasStagedChanges and C_Traits.ConfigHasStagedChanges(config) then return end
    local info=C_Traits.GetConfigInfo(config)
    local tree=info and info.treeIDs and info.treeIDs[1]
    local groups=tree and C_Traits.GetGroupDisplayInfoByTreeID(tree)
    if not groups or #groups~=3 then return end
    table.sort(groups,function(a,b) return a.orderIndex<b.orderIndex end)
    local ids,position={},{}
    for i,g in ipairs(groups) do
        ids[i]=g.groupID
        position[g.groupID]=i
    end
    local best,points=nil,0
    for _,g in ipairs(C_Traits.GetGroupCurrencyInfo(config,ids) or {}) do
        local currency=g.currencyInfos and g.currencyInfos[1]
        local n=currency and currency.spent or 0
        if n>points then
            best,points=position[g.traitNodeGroupID],n
        elseif n==points then
            best=nil
        end
    end
    if best then return trees[class][best][1],trees[class][best][2] end
end

function addon.saveBuild(db)
    if db.activeTree then
        db.builds[db.activeTree]={class=db.class,spec=db.spec,tracked=db.tracked,extra=db.extra}
    end
end

function addon.loadBuild(db,class,tree,spec)
    local previous=db.builds[tree]
    if not previous and db.legacy and db.legacy.class==class and db.legacy.spec==spec then
        previous=db.legacy
        db.legacy=nil
    end
    if previous then
        db.class,db.spec=previous.class,previous.spec
        db.tracked,db.extra=previous.tracked,previous.extra
    else
        db.class,db.spec=class,spec
        db.tracked,db.extra=list(addon.profiles[class][spec][2]),{}
    end
    db.activeTree=tree
    for id,title in pairs(db.extra or {}) do addon.addExtra(id,title) end
    addon.saveBuild(db)
end
addon.protection={13457,13456,13458,13459,13461}
addon.schools={[6049]="Fire",[6050]="Frost",[6052]="Nature",[6048]="Shadow",[6051]="Holy",[13457]="Fire",[13456]="Frost",[13458]="Nature",[13459]="Shadow",[13461]="Arcane",[13460]="Holy"}
local function includeProtection(ids)
    local have={}
    for _,id in ipairs(ids) do have[id]=true end
    for _,id in ipairs(addon.protection) do
        if not have[id] then table.insert(ids,id) end
    end
end
for _,profiles in pairs(addon.profiles) do
    for _,profile in ipairs(profiles) do includeProtection(profile[2]) end
end
-- Migrate once so manually opting back in through the catalog still works.
local function removePotions(profile,kind)
    if not profile or not profile.tracked then return end
    for i=#profile.tracked,1,-1 do
        local entry=addon.byID[profile.tracked[i]]
        if entry and (entry[2]:match(kind.." Potion$") or entry[2]:match(kind.." Draught$"))
            and not entry[2]:find("Writ:",1,true) then
            table.remove(profile.tracked,i)
        end
    end
end

function addon.initBuilds(db)
    local function migrate(kind,flag)
        if db[flag] then return end
        removePotions(db,kind)
        removePotions(db.legacy,kind)
        for _,profile in pairs(db.builds or {}) do removePotions(profile,kind) end
        db[flag]=true
    end
    migrate("Mana","manaPotionsRemoved")
    migrate("Healing","healingPotionsRemoved")
    if not db.builds then
        db.builds={}
        if db.class then
            includeProtection(db.tracked)
            db.legacy={class=db.class,spec=db.spec,tracked=db.tracked,extra=db.extra}
        end
    end
end
