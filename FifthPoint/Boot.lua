local name,Core=...
local version,build,_,interface=GetBuildInfo()
if select(2,UnitClass("player"))~="ROGUE" then return end
Core.name=name
Core.expected=16001
Core.schema=5
Core.version="1.0.0"
Core.build=tostring(version).." ("..tostring(build)..")  Interface "..tostring(interface)
Core.enabled=interface==Core.expected and name=="FifthPoint"
Core.notes={}
function Core:Note(s) self.notes[s]=true end
function Core:Report()
    local function loc(text)
        local s=self.Signals
        return s and s.L and s:L(text) or text
    end
    print("Fifth Point "..self.version.." | "..self.build.." | TOC "..self.expected)
    if self.lockSource then print("Fifth Point | "..loc("Combat check:").." "..self.lockSource) end
    if interface~=self.expected or name~="FifthPoint" then
        print("Fifth Point | Check the folder name and interface. Alerts are disabled.")
    end
    local s=self.Signals
    if s and s.db then
        local slots,total=0,0
        for _,r in ipairs(s.rows) do
            if r.aura and not r.readableOnly and not r.targetAura and #r.aura>0 and (not r.stealthState or s.native[r.key] or Core:Read(IsStealthed)==nil) then total=total+1 end
            if s.native[r.key] then slots=slots+1 end
        end
        print("Fifth Point | "..(self.registered or 0).."/"..(self.requested or 0)..
            " "..loc("events registered").." | "..slots.."/"..total.." "..loc("native aura slots").." | "..#s.skins.." "..loc("textures"))
        if s.db.halo then print("Fifth Point | Energy Halo: "..loc(s.db.halo.on and "On" or "Off").." | "..loc(s.haloMode or "Not updated").." | "..loc(s.db.halo.style or "Unknown")) end
        if s.db.cdm and s.db.cdm.mode~="Manual" and s.CDMStatus then
            local state,count,origin=s:CDMStatus()
            print("Fifth Point | CDM: "..loc(s.db.cdm.mode).." | "..loc(state).." | "..(count or 0).." "..loc("spells").." | "..loc(origin or "Unknown"))
        end
    end
    if self.enabled and not self.started and not next(self.notes) then
        print(loc("Fifth Point | Startup has not completed."))
    end
    if self.enabled and self.started and not next(self.notes) then print(loc("Fifth Point | No load issues detected. Check live procs in combat.")) end
    for note in pairs(self.notes) do print("Fifth Point | "..note) end
end
-- Register the diagnostic command even if the build or a required API differs.
-- No saved data is read or written during file loading.
local function command(msg)
    if type(msg)~="string" then msg="" end
    if msg:lower():match("^%s*audit%s*$") or not Core.started then
        Core:Report()
    else
        Core:Command(msg)
    end
end
if not SlashCmdList or SlashCmdList.FIFTHPOINT or SLASH_FIFTHPOINT1 or SLASH_FIFTHPOINT2 then
    print("Fifth Point | Slash command registration unavailable.")
    Core.enabled=false
    return
end
SLASH_FIFTHPOINT1="/fifth"
SLASH_FIFTHPOINT2="/fifthpoint"
SlashCmdList.FIFTHPOINT=command
if not Core.enabled then Core:Report();return end
local function check(names,optional)
    for path in names:gmatch("%S+") do
        local fn=_G
        for key in path:gmatch("[^.]+") do fn=fn and fn[key] end
        if type(fn)~="function" then
            Core:Note("Missing "..path)
            if not optional then Core.enabled=false end
        end
    end
end
check([[
CreateFrame GetBuildInfo UnitClass UnitExists UnitCanAttack UnitIsDeadOrGhost UnitAffectingCombat
GetTime issecretvalue canaccessvalue canaccesstable C_Timer.After
C_EventUtils.IsEventValid
]])
check([[
C_SpellBook.IsSpellKnownOrInSpellBook UnitPower UnitPowerMax
C_Spell.GetSpellCooldown C_Spell.IsSpellUsable C_Spell.GetSpellPowerCost C_Spell.IsSpellInRange
C_UnitAuras.GetAuraDataByIndex C_UnitAuras.AddAuraSound C_UnitAuras.RemoveAuraSound
C_AddOns.LoadAddOn C_StringUtil.CreateNumericRuleFormatter C_ActionBar.GetSpell PlaySoundFile
]],true)
if not Core.enabled then Core:Report();return end
-- Forever 1.60.1 can expose only the global lockdown function. Its
-- out-of-combat result can be nil, so select by function, never by result.
local lockdown=InCombatLockdown
if type(lockdown)=="function" then
    Core.lockSource="InCombatLockdown"
elseif C_RestrictedActions and type(C_RestrictedActions.InCombatLockdown)=="function" then
    lockdown=C_RestrictedActions.InCombatLockdown
    Core.lockSource="C_RestrictedActions.InCombatLockdown"
else
    lockdown=nil
    Core.lockSource="UnitAffectingCombat + combat events"
end
function Core.locked()
    if lockdown then
        local ok,state=pcall(lockdown)
        if ok and not issecretvalue(state) and canaccessvalue(state) then
            return not not state
        end
        return true
    end
    if Core.Signals and Core.Signals.inCombat then return true end
    local ok,state=pcall(UnitAffectingCombat,"player")
    return not ok or issecretvalue(state) or not canaccessvalue(state) or state~=false
end
function Core:Read(fn,...)
    if not fn then return nil end
    local ok,value=pcall(fn,...)
    if ok and self.Signals.plain(value) then return value end
    return nil
end
-- An older build must never silently downgrade newer profiles.
function Core:InitDB()
    local function newer(db)
        return type(db)=="table" and type(db.schema)=="number" and db.schema>self.schema
    end
    if newer(FifthPointDB) or newer(FifthPointPrefs) then
        self:Note("Newer settings detected. Install a matching or newer version of Fifth Point.")
        self:Report()
        return false
    end
    local function sub(t,key)
        if type(t[key])~="table" then t[key]={} end
        return t[key]
    end
    local function bool(t,k,default)
        if type(t[k])~="boolean" then t[k]=default end
    end
    local function num(t,k,default,lo,hi)
        local v=t[k]
        if type(v)~="number" or v~=v then v=default end
        t[k]=math.min(hi,math.max(lo,v))
    end
    local db=type(FifthPointDB)=="table" and FifthPointDB or {}
    local minimap=sub(db,"minimap")
    num(minimap,"angle",225,0,360)
    local a=sub(db,"alert")
    bool(a,"enabled",true)
    num(a,"opacity",1,.05,1)
    num(a,"scale",1,.5,2)
    num(a,"offset",0,-100,300)
    num(a,"sound",1,0,1)
    local center=sub(a,"center")
    num(center,"x",0,-1200,1200)
    num(center,"y",0,-800,800)
    local timer=sub(a,"countdown")
    -- Switch the old factory preset once. Keep explicit timer choices on later loads.
    if (db.version=="0.6.0-beta" or db.version=="0.6.1-beta")
            and timer.visual==1 and timer.text==0 then timer.visual=0 end
    num(timer,"visual",0,0,1)
    num(timer,"text",0,0,1)
    bool(sub(db,"glow"),"enabled",true)
    local rogue=sub(sub(db,"classes"),"ROGUE")
    local glow=sub(rogue,"glow")
    bool(sub(glow,14251),14251,true)
    bool(sub(glow,14278),8676,true)
    bool(sub(glow,14278),703,true)
    bool(sub(glow,1329283),1329283,false)
    local opts=sub(rogue,"alert")
    opts[20007]=nil -- removed Crusader indicator
    for _,r in ipairs(self.Signals.rows) do
        if r.core then
            local t=sub(opts,r.core)
            if t[0]=="cd:off" or t[0]=="cd:on" then t[0]=true end
            bool(t,0,r.default~=false)
        end
    end
    db.schema,db.version=self.schema,self.version
    FifthPointDB=db
    self.db=db
    return true
end

-- Inspect actual client objects. These unnamed probes stay hidden and
-- create no bindings, secure controls or references on third-party frames.
local function probe()
    local function verify(kind,obj,names)
        for key in names:gmatch("%S+") do
            if type(obj[key])~="function" then
                Core:Note("Missing "..kind..":"..key)
                Core.enabled=false
            end
        end
    end
    local f=CreateFrame("Frame",nil,UIParent)
    f:Hide()
    verify("Frame",f,[[SetPoint SetSize SetScale SetAlpha SetShown IsShown Show Hide SetScript
        IsForbidden ClearAllPoints EnableMouse GetWidth GetHeight GetEffectiveScale IsVisible GetCenter
        SetFrameStrata SetClampedToScreen SetMovable RegisterForDrag StartMoving StopMovingOrSizing
        RegisterEvent RegisterUnitEvent UnregisterEvent IsEventRegistered CreateTexture CreateFontString]])
    local texture=f:CreateTexture(nil,"ARTWORK")
    verify("Texture",texture,[[SetAllPoints SetPoint SetSize SetHeight SetWidth SetShown Hide ClearAllPoints
        SetColorTexture SetDesaturated SetBlendMode SetVertexColor SetTexture SetTexCoord SetAlpha]])
    local label=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    verify("FontString",label,"SetPoint SetText SetWidth SetJustifyH SetShown SetAlpha Hide ClearAllPoints")
    local bar=CreateFrame("StatusBar",nil,f)
    verify("StatusBar",bar,[[SetMinMaxValues SetValue SetStatusBarTexture GetStatusBarTexture SetStatusBarColor
        SetWidth SetHeight]])
    verify("Button",CreateFrame("Button",nil,f,"UIPanelButtonTemplate"),"SetText SetScript")
    verify("CheckButton",CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate"),"SetChecked")
    verify("Slider",CreateFrame("Slider",nil,f),[[SetOrientation SetMinMaxValues SetValueStep
        SetObeyStepOnDrag SetThumbTexture GetThumbTexture SetValue]])
end
if not pcall(probe) then
    Core.enabled=false
    Core:Note("UI widget or template creation failed.")
end
if not Core.enabled then Core:Report() end
