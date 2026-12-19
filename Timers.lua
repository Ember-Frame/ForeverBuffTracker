local _, addon = ...
local function readable(v)
    return not (issecretvalue and issecretvalue(v)) and v ~= nil
end

local function remaining(aura)
    if readable(aura) and readable(aura.expirationTime) then
        if aura.expirationTime==0 then return math.huge end
        return aura.expirationTime-GetTime(),false,readable(aura.duration) and aura.duration or nil
    end
end

local function byName(name)
    if name and C_UnitAuras.GetAuraDataBySpellName then
        return remaining(C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL"))
    end
end

-- Forever reports temporary oils and Mage imbues independently.
local enchants={
    [2623]=20744,[2624]=20745,[2625]=20747,[2626]=20746,
    [2627]=20750,[2628]=20749,[2629]=20748,
    [8711]=277494,[8716]=277500,[8717]=277501,
}
local function weaponGroup(entry)
    if entry.weapon then return entry.weapon end
    local name=entry[2]
    if name:find("^Scroll of Imbue ") or name:find("Poison [IV]+$") then return "imbue" end
    if name:find(" Oil$") or name:find("Sharpening Stone$") or name:find("Weightstone$") then return "oil" end
end
function addon.buff(id,status)
    local entry=addon.byID[id]
    if entry[4]=="food" then return nil end
    local group=weaponGroup(entry)
    if group then
        local slot=status[group]
        if slot and (slot.id==id or (not slot.id and status.only[group]==id)) then
            return slot.seconds,not slot.id,addon.durations[id]
        end
    end
    local spellName,spellID=C_Item.GetItemSpell(id)
    if spellID then
        local seconds,_,duration=remaining(C_UnitAuras.GetPlayerAuraBySpellID(spellID))
        if seconds then return seconds,false,duration end
    end
    local seconds,_,duration=byName(spellName)
    if seconds then return seconds,false,duration end
    return byName(entry[2])
end

function addon.groups(ids)
    local only={}
    for _,id in ipairs(ids) do
        local entry=addon.byID[id]
        local group=entry and weaponGroup(entry)
        if group then only[group]=only[group] and 0 or id end
    end
    return only
end
-- Inventory events invalidate the snapshot. Display ticks only subtract time.
local weapon={}
function addon.weaponChanged(item)
    if not item or (addon.byID[item] and weaponGroup(addon.byID[item])) then weapon.valid=nil end
end
local function weaponStatus(status,now)
    if not weapon.valid or (weapon.nextExpiry and now>=weapon.nextExpiry) then
        weapon={valid=true}
        local function remember(group,ms,key)
            if not group or not readable(ms) or type(ms)~="number" or ms<=0 then return end
            local id=readable(key) and enchants[key]
            -- An unrecognized positive ID isn't evidence of a particular oil.
            if not id and readable(key) and key~=0 then return end
            if weapon[group] and not id then return end
            local ends=now+ms/1000
            weapon[group]={id=id,expires=ends}
            weapon.nextExpiry=math.min(weapon.nextExpiry or ends,ends)
        end
        if C_Item.GetWeaponEnchantInfo and Enum and Enum.WeaponSlot and Enum.ItemEnchantType then
            local effects=C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot.MainHand)
            if readable(effects) and type(effects)=="table" and (not canaccesstable or canaccesstable(effects)) then
                for _,e in ipairs(effects) do
                    if readable(e) and (not canaccesstable or canaccesstable(e)) and readable(e.enchantType) then
                        if e.enchantType==Enum.ItemEnchantType.Imbue then remember("imbue",e.timeLeft,e.enchantID)
                        elseif e.enchantType==Enum.ItemEnchantType.Temporary then remember("oil",e.timeLeft,e.enchantID) end
                    end
                end
            end
        elseif GetWeaponEnchantInfo then
            local active,ms,_,key=GetWeaponEnchantInfo()
            if readable(active) and active then remember("oil",ms,key) end
        end
    end
    local oil,imbue=weapon.oil,weapon.imbue
    if oil then status.oil={id=oil.id,seconds=oil.expires-now} end
    if imbue then status.imbue={id=imbue.id,seconds=imbue.expires-now} end
end
function addon.status(only)
    local status={only=only}
    if only and (only.oil or only.imbue) then weaponStatus(status,GetTime()) end
    local food,_,duration=remaining(C_UnitAuras.GetPlayerAuraBySpellID(1249520))
    if not food then food,_,duration=byName(C_Spell.GetSpellName(1249520) or C_Spell.GetSpellName(19705) or "Well Fed") end
    status.food,status.foodDuration=food,duration
    return status
end

function addon.clock(label, seconds, shared)
    if not seconds or seconds <= 0 then
        label:SetText("|cff928979—|r")
        return
    end
    if seconds==math.huge then label:SetText("|cff80ef96Active|r"); return end
    local t = math.ceil(seconds)
    local color = t <= 300 and "|cffff9b32" or "|cff86f8aa"
    label:SetText(color .. (shared and "~" or "") .. string.format("%d:%02d", math.floor(t / 60), t % 60) .. "|r")
end

-- Negative keys keep spell rows separate from item IDs. Resolve learned ranks
-- through the client's spellbook and accept equivalent group buffs.
local spells={
    Mage={{"Arcane Intellect",{10157,10156,1461,1460,1459},{23028}},{"Mage Armor",{22783,22782,6117,10220,10219,7320,7302,7301,7300,168}}},
    Druid={{"Mark of the Wild",{9885,9884,8907,5234,6756,5232,1126},{21849,21850}},{"Thorns",{9910,9756,8914,1075,782,467}}},
    Priest={{"Power Word: Fortitude",{10938,10937,2791,1245,1244,1243},{21562,21564}},{"Inner Fire",{10952,10951,7128,602,1006,588}}},
    Paladin={{"Blessing of Kings",{20217},{25898}}},
    Hunter={{"Aspect of the Hawk",{25296,14322,14321,14320,14319,14318,13165}}},
    Shaman={{"Lightning Shield",{10432,10431,10430,945,905,325,324}}},
    Warlock={{"Demon Armor",{11735,11734,11733,1086,706,696,687}}},
    Warrior={{"Battle Shout",{25289,11551,11550,11549,6192,5242,6673}}},
}
addon.spells={}
local function learned(id)
    local book=C_SpellBook
    return book and book.IsSpellKnown and book.IsSpellKnown(id)
        or IsPlayerSpell and IsPlayerSpell(id)
        or book and book.IsSpellKnownOrInSpellBook and book.IsSpellKnownOrInSpellBook(id)
        or IsSpellKnown and IsSpellKnown(id)
end
function addon.classRows()
    local rows={}
    addon.intellectKey=nil
    for _,family in ipairs(spells[addon.playerClass()] or {}) do
        local cast
        for _,id in ipairs(family[2]) do
            if learned(id) then cast=id;break end
        end
        if family==spells.Mage[1] then
            -- Prefer the single-target rank for a self click.
            if not cast and learned(23028) then cast=23028 end
            if cast then addon.intellectKey=-cast end
        end
        if cast then
            addon.spells[-cast]={C_Spell.GetSpellName(cast) or family[1],family}
            table.insert(rows,-cast)
        end
    end
    return rows
end
function addon.title(id)
    if id<0 then return addon.spells[id][1] end
    return addon.byID[id] and addon.byID[id][2] or ("Item #"..id)
end
function addon.inspect(id,status,food)
    local seconds,shared,duration
    if id<0 then
        local family=addon.spells[id][2]
        for j=2,#family do
            for _,spell in ipairs(family[j]) do
                seconds,shared,duration=remaining(C_UnitAuras.GetPlayerAuraBySpellID(spell))
                if seconds then break end
            end
            if seconds then break end
        end
        if not seconds then seconds,shared,duration=byName(addon.title(id)) end
        if not seconds and family==spells.Mage[1] then
            local alternate=id==-23028 and 1459 or 23028
            seconds,shared,duration=byName(C_Spell.GetSpellName(alternate))
        end
    elseif id==food then
        seconds,duration=status.food,status.foodDuration
    else
        seconds,shared,duration=addon.buff(id,status)
    end
    local entry=addon.byID[id]
    if addon.rememberDuration then addon.rememberDuration(id,duration) end
    local required=id<0 or id==food or (entry and entry[4]~="food" and
        not addon.schools[id] and entry[3]~="Potions" and
        (entry.longBuff or entry[3]=="Flasks" or entry[3]=="Elixirs" or weaponGroup(entry) or
        (addon.durations[id] or 0)>=300))
    local active=seconds and seconds>0
    return {required=not not required,seconds=seconds,shared=shared,
        duration=duration or addon.durations[id],active=not not active,
        priority=active and (seconds<=300 and 2 or 3) or (required and 1 or 4)}
end

-- Incoming buffs are informational. Never bind another class's spell to a secure button.
local incoming={
    {"PRIEST",1,"Fortitude",spells.Priest[1]},
    {"DRUID",1,"Mark of the Wild",spells.Druid[1]},
    {"MAGE",1,"Intellect",spells.Mage[1],"mana"},
    {"PRIEST",30,"Divine Spirit",{"Divine Spirit",{14752,14818,14819,27841},{27681}},"mana"},
    {"PRIEST",30,"Shadow Prot.",{"Shadow Protection",{976,10957,10958},{27683}}},
    {"DRUID",6,"Thorns",spells.Druid[2],"tank"},
    {"PALADIN",20,"Kings",spells.Paladin[1]},
    {"PALADIN",14,"Wisdom",{"Blessing of Wisdom",{19742,19850,19852,19853,19854,25290},{25894,25918}},"mana"},
    {"PALADIN",4,"Might",{"Blessing of Might",{19740,19834,19835,19836,19837,19838,25291},{25782,25916}},"physical"},
}
local function present(family)
    for i=2,#family do
        for _,id in ipairs(family[i]) do
            local aura=C_UnitAuras.GetPlayerAuraBySpellID(id)
            if issecretvalue and issecretvalue(aura) then return true end
            if aura then return true end
        end
        local name=C_Spell.GetSpellName(family[i][1])
        if readable(name) and C_UnitAuras.GetAuraDataBySpellName then
            local aura=C_UnitAuras.GetAuraDataBySpellName("player",name,"HELPFUL")
            if issecretvalue and issecretvalue(aura) then return true end
            if aura then return true end
        end
    end
    return false
end

local roster,deadline={},0
function addon.resetProviders() deadline=0 end
local function providers()
    if GetTime()<deadline then return roster end
    deadline=GetTime()+2
    roster={}
    local raid=IsInRaid()
    local count=raid and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i=1,count do
        local unit=(raid and "raid" or "party")..i
        if UnitExists(unit) and not UnitIsUnit(unit,"player") and UnitIsConnected(unit)
            and not UnitIsDeadOrGhost(unit) then
            local _,class=UnitClass(unit)
            local level,name=UnitLevel(unit),UnitName(unit)
            if readable(class) and readable(level) and readable(name) and level>0 then
                roster[class]=roster[class] or {}
                table.insert(roster[class],{name=name,level=level})
            end
        end
    end
    return roster
end
function addon.missingGroup(db)
    local missing={}
    if db.noGroupBuffs or not IsInGroup() or UnitIsDeadOrGhost("player") then return missing end
    local _,class=UnitClass("player")
    local mana=class~="ROGUE" and class~="WARRIOR"
    local tank=UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")=="TANK"
        or class=="WARRIOR" and db.spec==2 or class=="DRUID" and db.spec==4 or class=="PALADIN" and db.spec==2
    local physical=not mana or class=="HUNTER" or class=="DRUID" and (db.spec==3 or tank)
        or class=="SHAMAN" and db.spec==3 or class=="PALADIN" and db.spec==3
    local group=providers()
    local blessings,active={},0
    for _,rule in ipairs(incoming) do
        local source,min,short,family,role=unpack(rule)
        if source~=class and group[source] and addon.level>=min-10 and
            (not role or role=="mana" and mana or role=="physical" and physical or role=="tank" and tank) then
            local names={}
            for _,member in ipairs(group[source]) do
                if member.level>=min then names[#names+1]=member.name end
            end
            if #names>0 then
                if not present(family) then
                    local entry={name=family[1],short=short,id=family[2][1],class=source,who=table.concat(names,", ")}
                    table.insert(source=="PALADIN" and blessings or missing,entry)
                elseif source=="PALADIN" then active=active+1 end
            end
        end
    end
    -- A single paladin cannot supply both Kings and Wisdom to the same player.
    local free=-active
    for _,member in ipairs(group.PALADIN or {}) do
        if member.level>=(physical and 4 or 14) then free=free+1 end
    end
    if free==1 and #blessings>1 then
        local first=blessings[1]
        local choices={}
        for _,b in ipairs(blessings) do choices[#choices+1]=b.short end
        first.name="One blessing: "..table.concat(choices," or ")
        first.short=#choices==2 and table.concat(choices," / ") or "Blessing"
        missing[#missing+1]=first
    elseif free>0 then
        for _,b in ipairs(blessings) do missing[#missing+1]=b end
    end
    return missing
end
