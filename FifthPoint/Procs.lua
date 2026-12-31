local _,Core=...
local S=Core.Signals
if not S then return end
local function plain(x)
    if issecretvalue(x) or not canaccessvalue(x) then return false end
    return type(x)~="table" or canaccesstable(x)
end
local function number(x) return plain(x) and type(x)=="number" and x==x and x~=math.huge and x~=-math.huge end
S.plain=plain
S.number=number
function S:Gate(key)
    local o=self.db[key]
    return not o.combatOnly or self.inCombat==true
end
local function alive()
    return Core:Read(UnitIsDeadOrGhost,"player")==false
end
local function validTarget()
    local exists,playerDead=UnitExists("target"),UnitIsDeadOrGhost("player")
    if not plain(exists) or not exists or not plain(playerDead) or playerDead then return false end
    local attack,dead=UnitCanAttack("player","target"),UnitIsDeadOrGhost("target")
    return plain(attack) and attack and plain(dead) and not dead
end
S.validTarget=validTarget
local function highest(ids)
    for _,id in ipairs(ids) do
        if Core:Read(C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook,id)==true then return id end
    end
end
function S:ReadBuild()
    if Core.locked() then self.dirty=true;return end
    for _,r in ipairs(self.rows) do
        if r.ids then self.ids[r.key]=highest(r.ids) end
    end
    self.ids.premeditation=highest({14183})
end
-- Treat restricted, disabled or malformed data as unknown. Do not infer
-- cooldowns from usability or from the global cooldown.
function S:Cooldown(key)
    local id=self.ids[key]
    if not id then return nil end
    local info=Core:Read(C_Spell and C_Spell.GetSpellCooldown,id)
    if type(info)~="table" then return nil end
    local active,gcd,enabled=info.isActive,info.isOnGCD,info.isEnabled
    if not plain(enabled) or enabled==false or not plain(active) or not plain(gcd) then return nil end
    if active==false or gcd==true then return "ready" end
    if active==true then
        local start,duration=info.startTime,info.duration
        local expiry
        if number(start) and number(duration) and duration>0 then
            expiry=start+duration
            if expiry<=GetTime() then return "ready" end
        end
        return "cooldown",expiry,expiry and duration or nil
    end
    if number(info.duration) and info.duration==0 then return "ready" end
end
function S:Usable(key,state)
    local id=self.ids[key]
    if not id or (state or self:Cooldown(key))~="ready" then return false end
    local u=Core:Read(C_Spell and C_Spell.IsSpellUsable,id)
    return plain(u) and u==true
end
function S:ComboPoints()
    local points
    if GetComboPoints then
        points=Core:Read(GetComboPoints,"player","target")
    else
        points=Core:Read(UnitPower,"player",4)
    end
    if number(points) and points>=0 and points<=5 then return math.floor(points) end
end
-- Tag only a readable gain associated with a successful Premeditation
-- cast. The client may deliver its power event before or after the cast.
-- No speculative points are shown, and target changes/unknown counts clear tags.
function S:ResetPremedPoints()
    self.premedPoints={}
    self.premedLastCP=nil
    self.premedGain=nil
    self.premedPending=nil
    self.lastOtherCast=nil
end
local function tagPoints(self,first,last)
    self.premedPoints=self.premedPoints or {}
    for i=first,math.min(last,first+1,5) do self.premedPoints[i]=true end
end
function S:TrackPremedPoints()
    if not self.db or not self.db.combo.premed or not validTarget() then self:ResetPremedPoints();return end
    local cp=self:ComboPoints()
    if cp==nil then self:ResetPremedPoints();return end
    local now=GetTime()
    local before=self.premedLastCP
    if not self.premedPoints then self.premedPoints={} end
    if before and cp<before then
        for i=cp+1,5 do self.premedPoints[i]=nil end
        self.premedGain=nil;self.premedPending=nil
    elseif before and cp>before then
        self.premedGain={before=before,after=cp,at=now,other=self.lastOtherCast and now-self.lastOtherCast<=.25 or false}
        local pending=self.premedPending
        if pending and now<=pending.untilTime then
            local first=pending.before+1
            tagPoints(self,first,cp)
            if cp>=math.min(5,pending.before+2) then self.premedPending=nil end
            self.premedGain=nil
        end
    end
    if self.premedPending and now>self.premedPending.untilTime then self.premedPending=nil end
    self.premedLastCP=cp
end
function S:PremedCast(id)
    if id~=14183 then
        -- A different successful spell closes the attribution window so its
        -- new points cannot be credited to Premeditation.
        self.premedPending=nil;self.premedGain=nil;self.lastOtherCast=GetTime()
        return
    end
    if not self.db.combo.premed or not validTarget() then return end
    self:TrackPremedPoints()
    local cp=self.premedLastCP
    if cp==nil then return end
    local now=GetTime()
    local gain=self.premedGain
    local before=cp
    if gain and not gain.other and now-gain.at<=.25 and gain.after==cp then
        before=gain.before
        tagPoints(self,before+1,cp)
    end
    if cp<math.min(5,before+2) then self.premedPending={before=before,untilTime=now+.65} end
    self.premedGain=nil
end
function S:CheckStealth()
    if self.native.stealth_active then return end
    local state=Core:Read(IsStealthed)
    if type(state)~="boolean" then state=self.stealthAura==true end
    self:Display("stealth_active",alive() and state,nil,"active")
end
local function readiness(self,r,valid,life)
    local key=r.key
    local o=self.db[key]
    local gated=self:Gate(key) and life
    local state,expiry,duration
    if gated and (o.on or key=="riposte" or key=="shank") then state,expiry,duration=self:Cooldown(key) end
    local canUse=gated and (not r.target and key~="riposte" or valid)
        and state=="ready" and self:Usable(key,state)
    if canUse and (r.finisher or key=="snd_ready") then
        local cp=self:ComboPoints()
        canUse=cp and cp>0
    end
    if o.on and gated and o.cooldown and state=="cooldown" then
        self:Display(key,true,expiry,"cooldown",duration)
    else
        self:Display(key,canUse,nil,"ready")
    end
    return canUse
end
function S:CheckActions()
    if self.demo then return end
    if self.TrackBootKnifePoints then self:TrackBootKnifePoints() end
    self:TrackPremedPoints()
    self:CheckStealth()
    local valid,life=validTarget(),alive()
    local rip=readiness(self,self.byKey.riposte,valid,life)
    local shank=readiness(self,self.byKey.shank,valid,life)
    local ghost=valid and self.ghostUntil and self.ghostUntil>GetTime()
    if not rip then self.ripSound=nil end
    self:Display("ambush",ghost and self.ids.ambush,self.ghostUntil,"proc",7)
    self:Display("garrote",ghost and self.ids.garrote,self.ghostUntil,"proc",7)
    for _,r in ipairs(self.rows) do
        if r.ready and r.key~="shank" then readiness(self,r,valid,life) end
    end
    self:DrawGlows(rip and self:Gate("riposte"),valid,false,shank)
    self:UpdateCombo()
end
local function auraList(unit,filter)
    local found,names={},{}
    local get=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if get then
        for i=1,80 do
            local a=Core:Read(get,unit,i,filter)
            if type(a)~="table" then break end
            -- HARMFUL|PLAYER asks the client to restrict to this rogue's
            -- debuffs (don't read or derive a secret caster identity).
            if number(a.spellId) then found[a.spellId]=a end
            if plain(a.name) and type(a.name)=="string" then names[a.name]=a end
        end
    end
    return found,names
end
function S:ReadAuras()
    if self.demo then return end
    local found,names=auraList("player","HELPFUL")
    self.stealthAura=false
    for _,id in ipairs({1784,1785,1786,1787,11327,11329,1856,1857}) do
        if found[id] then self.stealthAura=true;break end
    end
    self:CheckStealth()
    local targetFound,targetNames={},{}
    if validTarget() then targetFound,targetNames=auraList("target","HARMFUL|PLAYER") end
    for _,r in ipairs(self.rows) do
        if r.aura and not r.stealthState then
            local pool,labels=found,names
            if r.targetAura then pool,labels=targetFound,targetNames end
            local buff
            for _,id in ipairs(r.aura) do if pool[id] then buff=pool[id];break end end
            if not buff and r.auraName then buff=labels[r.auraName] end
            if not buff and r.auraName2 then buff=labels[r.auraName2] end
            local limit=buff and buff.expirationTime
            local duration=buff and buff.duration
            if not number(limit) or limit<=0 then limit=nil end
            if not number(duration) or duration<=0 or not limit then duration=nil end
            local ref=self.native[r.key]
            if ref then
                -- Native owns visibility and can display a restricted duration
                -- itself. Only use a readable expiry for the optional fade.
                ref.expiry=limit
                ref.duration=duration
                if self.UpdateNativeFade then self:UpdateNativeFade(r,ref) end
            else
                self:Display(r.key,buff and (not limit or limit>GetTime()),limit,"active",duration)
            end
        end
    end
end

-- Premeditation is shown exclusively on the resource points.
-- Unknown state is not represented as readiness. Unlearned spells are hidden.
function S:PremedStatus()
    if not self.ids.premeditation then return nil end
    local state,expiry,duration=self:Cooldown("premeditation")
    if state=="ready" and validTarget() and self:Usable("premeditation",state) then return "ready" end
    if state=="cooldown" then return "unavailable",expiry,duration end
    return "unavailable"
end
