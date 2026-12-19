-- Each addon can run independently. The first loaded copy owns the hub.
if ForeverSuite then return end
local S={}
ForeverSuite=S
function S.skin(p)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize=14,insets={left=3,right=3,top=3,bottom=3}})
    p:SetBackdropColor(.045,.054,.072,.98)
    p:SetBackdropBorderColor(.85,.68,.39,1)
end
function S.snap(v) return 16*math.floor(v/16+.5) end
local grid
local function toggleGrid()
    if not grid then
        grid=CreateFrame("Frame",nil,UIParent)
        grid:SetAllPoints(UIParent)
        grid:SetFrameStrata("BACKGROUND")
        for axis=1,2 do
            local horizontal=axis==1
            local n=math.ceil((horizontal and UIParent:GetHeight() or UIParent:GetWidth())/32)
            for i=-n,n do
                local line=grid:CreateTexture(nil,"ARTWORK")
                line:SetSize(horizontal and UIParent:GetWidth() or 1,horizontal and 1 or UIParent:GetHeight())
                line:SetPoint("CENTER",horizontal and 0 or i*16,horizontal and i*16 or 0)
                line:SetColorTexture(1,.83,.49,i==0 and .85 or i%5==0 and .45 or .17)
            end
        end
    end
    S.grid=not S.grid
    grid:SetShown(S.grid)
end

-- Profiles contain bounded integers only. Never execute pasted text.
function S.number(v,min,max)
    local n=tonumber(v)
    assert(n and n>=min and n<=max and n==math.floor(n))
    return n
end
function S.parts(value)
    local fields={}
    for v in value:gmatch("[^,]+") do fields[#fields+1]=v end
    return fields
end
function S.encode(module)
    local _,class=UnitClass("player")
    local data=assert(S[module]).write()
    local code="FV1:"..class..":"..module..":"..table.concat(data,",")..":END"
    assert(#code<=16000)
    return code
end
function S.decode(code)
    assert(#code<=16000)
    local class,key,content=code:match("^FV1:([A-Z]+):([a-z]+):([%d,]+):END$")
    local _,player=UnitClass("player")
    assert(class==player and (key=="aggro" or key=="buffs" or key=="cdm"))
    local parts=S.parts(content)
    assert(table.concat(parts,",")==content)
    local module=assert(S[key])
    return module.read(parts),module.name
end

-- One per-character restore point, stored inside each loaded addon.
local dbNames={"ForeverAggroDB","ForeverBuffTrackerDB","ForeverCooldownManagerDB"}
function S.snapshot(restore)
    local updates={}
    for _,name in ipairs(dbNames) do
        local db=_G[name]
        if type(db)=="table" then
            local copy={}
            for k,v in pairs(db) do if k~="suiteBackup" then copy[k]=v end end
            if restore then assert(type(db.suiteBackup)=="table") end
            updates[#updates+1]={db=db,backup=CopyTable(copy)}
        end
    end
    assert(#updates>0)
    for _,v in ipairs(updates) do
        if restore then
            local previous=v.db.suiteBackup
            wipe(v.db)
            for k,value in pairs(previous) do v.db[k]=value end
        end
        v.db.suiteBackup=v.backup
    end
    return #updates
end
local hub
local function createHub()
    local p=CreateFrame("Frame","ForeverSuiteSettings",UIParent,"BackdropTemplate,SecureHandlerStateTemplate")
    p:SetSize(474,544)
    p:SetScale(math.min(1,UIParent:GetWidth()/490,UIParent:GetHeight()/560))
    p:SetPoint("CENTER")
    p:SetFrameStrata("DIALOG")
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",p.StartMoving)
    p:SetScript("OnDragStop",p.StopMovingOrSizing)
    S.skin(p)
    table.insert(UISpecialFrames,"ForeverSuiteSettings")
    local function label(y,text,font)
        local l=p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT",20,-y)
        l:SetText(text)
        return l
    end
    local function button(x,y,w,title,fn)
        local b=CreateFrame("Button",nil,p,"UIPanelButtonTemplate")
        b:SetSize(w,25)
        b:SetPoint("TOPLEFT",x,-y)
        b:SetText(title)
        b:SetScript("OnClick",function()
            if InCombatLockdown() then print("Forever: Settings unlock after combat."); return end
            fn()
        end)
        return b
    end
    label(17,"Forever Suite 1.0   |   Settings","GameFontNormalLarge")
    button(418,12,36,"X",function() p:Hide() end)
    local function open(key,arg)
        local cmd=SlashCmdList[key]
        if not cmd then print("Forever: Addon not enabled."); return end
        p:Hide()
        cmd(arg or "")
    end
    button(20,54,139,"Aggro",function() open("FOREVERAGGRO") end)
    button(167,54,139,"Cooldowns",function() open("FOREVERCDM") end)
    button(314,54,140,"Buffs",function() open("FOREVERBUFFTRACKER","edit") end)
    button(20,86,139,"Stock & profiles",function() open("FOREVERBUFFTRACKER","tools") end)
    local gridButton
    gridButton=button(167,86,139,"Grid",function()
        toggleGrid()
        gridButton:SetText(S.grid and "Grid: On" or "Grid: Off")
    end)
    button(314,86,140,"CDM setup",function() open("FOREVERCDM","setup") end)
    label(123,"Grid snaps the tracker corner and unlocked cooldown block center.")
    label(154,"Share an active profile","GameFontNormal")
    label(176,"Export one module or paste a code from a player of the same class.")
    local box=CreateFrame("EditBox",nil,p,"InputBoxTemplate")
    box:SetSize(421,26)
    box:SetPoint("TOPLEFT",27,-231)
    box:SetAutoFocus(false)
    box:SetMaxLetters(16001)
    box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    local status=label(270,"Export, then press Ctrl+C. To import, paste with Ctrl+V.")
    status:SetWidth(430)
    status:SetJustifyH("LEFT")
    local import,pending
    local function clear()
        pending=nil
        import:SetText("Check import")
    end
    import=button(20,309,212,"Check import",function()
        local code=box:GetText()
        local ok,apply,title=pcall(S.decode,code)
        if not ok then
            clear()
            status:SetText("Invalid code, unavailable module or different class.")
        elseif pending==code then
            clear()
            local done=pcall(apply)
            status:SetText(done and "Imported "..title.."." or "Close the editor and try again.")
        else
            pending=code
            status:SetText("Replace active "..title.." settings? Export a backup first.")
            import:SetText("Confirm replacement")
        end
    end)
    box:SetScript("OnTextChanged",clear)
    button(242,309,212,"Clear",function() box:SetText(""); clear(); status:SetText("") end)
    for i,key in ipairs({"aggro","cdm","buffs"}) do
        local mod=key
        button(20+(i-1)*147,198,139,({"Export Aggro","Export CDM","Export Buffs"})[i],function()
            local ok,code=pcall(S.encode,mod)
            if not ok then status:SetText("Profile unavailable or too large."); return end
            box:SetText(code)
            box:SetFocus()
            box:HighlightText()
            status:SetText("Press Ctrl+C to copy. No player names or bag counts are included.")
        end)
    end
    label(352,"Positions stay local. Import affects the active role, buff list or CDM rows.")
    local macro="/cast Cannibalize(Racial)\n/use Conjured Sparkling Water"
    label(382,"Cannibalize + Conjured Sparkling Water","GameFontNormal")
    local use=CreateFrame("Button",nil,p,"UIPanelButtonTemplate,SecureActionButtonTemplate")
    use:SetSize(139,25)
    use:SetPoint("TOPLEFT",20,-405)
    use:SetText("Use now")
    use:RegisterForClicks("AnyDown","AnyUp")
    use:SetAttribute("type1","macro")
    use:SetAttribute("macrotext1",macro)
    local feedback=label(440,"Requires a valid corpse and water. Both effects may not stack.")
    button(167,405,287,"Save character macro",function()
        local name="ForeverWater"
        local existing=GetMacroIndexByName(name)
        if existing and existing>0 then
            feedback:SetText(GetMacroBody(existing)==macro and "ForeverWater is already in /macro." or "Name already taken. Existing macro kept.")
            return
        end
        local ok,id=pcall(CreateMacro,name,134400,macro,true)
        feedback:SetText(ok and id and id>0 and "Saved ForeverWater. Drag it from /macro to your action bar." or "Could not save. Check free character macro slots.")
    end)
    local confirmation
    local backupInfo=label(508,"Character settings only. Restore swaps the backup and reloads the UI.")
    local function backup(action)
        if confirmation~=action then
            confirmation=action
            backupInfo:SetText(action=="restore" and "Click Restore again to replace loaded settings and reload." or "Click Backup again to replace the saved restore point.")
            return
        end
        confirmation=nil
        local restore=action=="restore"
        local reload=C_UI and C_UI.Reload or ReloadUI
        if restore and not reload then backupInfo:SetText("Reload unavailable. No settings changed."); return end
        local ok,count=pcall(S.snapshot,restore)
        if not ok then backupInfo:SetText("No complete backup for the loaded addons."); return end
        if restore then reload() else backupInfo:SetText("Backup saved for "..count.." loaded addon(s).") end
    end
    button(20,471,212,"Backup",function() backup("backup") end)
    button(242,471,212,"Restore",function() backup("restore") end)
    p:SetAttribute("_onstate-combat","if newstate == 'hide' then self:Hide() end")
    RegisterStateDriver(p,"combat","[combat] hide; idle")
    p:SetScript("OnShow",function() gridButton:SetText(S.grid and "Grid: On" or "Grid: Off") end)
    p:SetScript("OnHide",function() confirmation=nil; clear(); box:ClearFocus() end)
    p:RegisterEvent("PLAYER_REGEN_DISABLED")
    p:SetScript("OnEvent",function() if S.grid then toggleGrid() end end)
    p:Hide()
    return p
end
SLASH_FOREVERSUITE1="/forever"
local function usage()
    if not UpdateAddOnMemoryUsage or not GetAddOnMemoryUsage then
        print("Forever: Memory counters unavailable.")
        return
    end
    UpdateAddOnMemoryUsage()
    local cpu=GetAddOnCPUUsage and UpdateAddOnCPUUsage and GetCVar and GetCVar("scriptProfile")=="1"
    if cpu then UpdateAddOnCPUUsage() end
    for _,key in ipairs(dbNames) do
        if _G[key] then
            local addon=key:sub(1,-3)
            local kb=GetAddOnMemoryUsage(addon)
            local suffix=cpu and string.format(" / %.1f ms total CPU",GetAddOnCPUUsage(addon)) or ""
            print(string.format("%s   %.1f KiB%s",addon,kb,suffix))
        end
    end
end
SlashCmdList.FOREVERSUITE=function(msg)
    if msg and msg:lower():match("^%s*perf%s*$") then usage(); return end
    if InCombatLockdown() then print("Forever: Settings unlock after combat."); return end
    if not hub then hub=createHub() end
    hub:SetShown(not hub:IsShown())
end
