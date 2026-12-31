local _,Core=...
local S=Core.Signals
if not S then return end
local f=CreateFrame("Frame",nil,UIParent)
f:Hide()
f:EnableMouse(false)
f:SetMovable(true)
f:SetClampedToScreen(true)
f:SetFrameStrata("HIGH")
f:RegisterForDrag("LeftButton")
local points,emissions,premedEdges,premedHalos={},{},{},{}
for i=1,5 do
    local h=f:CreateTexture(nil,"BACKGROUND")
    h:SetBlendMode("BLEND");h:Hide();premedHalos[i]=h
    local t=f:CreateTexture(nil,"ARTWORK")
    t:SetBlendMode("BLEND")
    points[i]=t
    local g=f:CreateTexture(nil,"OVERLAY")
    g:SetBlendMode("ADD")
    g:Hide()
    emissions[i]=g
    local p=f:CreateTexture(nil,"OVERLAY")
    p:SetBlendMode("BLEND");p:Hide();premedEdges[i]=p
end
-- A narrow, optional energy arc. Every segment is an addon-owned texture;
-- no secure widget, rotation API, native visibility query or cast action.
local SEGMENTS=32
local segments={}
for i=1,SEGMENTS do
    local track=f:CreateTexture(nil,"ARTWORK")
    track:SetColorTexture(.22,.15,.06,.75)
    track:Hide()
    local fill=f:CreateTexture(nil,"OVERLAY")
    fill:SetColorTexture(.91,.55,.09,1)
    fill:Hide()
    segments[i]={track=track,fill=fill}
end
local energyLabel=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
energyLabel:Hide()
local premedLabel=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
premedLabel:Hide()
local hint=f:CreateTexture(nil,"OVERLAY")
hint:SetBlendMode("BLEND")
hint:Hide()
local caption=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    S:LocalizeFont(caption)
caption:SetPoint("TOP",f,"BOTTOM",0,-1)
caption:SetText(S:L("Resource HUD preview"))
caption:Hide()
S.comboFrame=f
S.comboTextures=points
S.comboGlows=emissions
S.comboPremedEdges=premedEdges
S.comboPremedHalos=premedHalos
S.comboPremedTimer=premedLabel
S.comboEnergySegments=segments
S.comboEnergyLabel=energyLabel
S.comboHintTexture=hint
S.comboPulsing=false
-- Painterly ready aura extends beyond the sprite; separate quad prevents
-- clipped tips and keeps the original CP art size and saved layout.
S.comboPremedHaloScale=1.32
S.comboReadyEdgeColor={.88,.67,.96}
S.comboReadyHaloColor={.61,.24,1}
-- Approved shapes share square-padded UV geometry and the same state art.
-- Never use a saved setting as a raw filename: only these fixed paths exist.
S.comboStyles={"Diamond","Orb","Shank Blade"}
local comboPrefixes={Diamond="combo_",Orb="combo_orb_",["Shank Blade"]="combo_shank_"}
function S:ComboTextureBase(o)
    local prefix=comboPrefixes[o and o.shape or "Diamond"] or comboPrefixes.Diamond
    return "Interface\\AddOns\\FifthPoint\\textures\\resource\\"..prefix
end
-- Read only stock frame visibility; never hook, load, open or manipulate
-- Blizzard windows. A missing/restricted frame observation is not an open panel.
local resourcePanels={"AuctionHouseFrame","AuctionFrame","BankFrame","BankPanel","GuildBankFrame","AccountBankPanel",
    "MerchantFrame","MailFrame","TradeFrame","ProfessionsFrame","TradeSkillFrame","CraftFrame","TrainerFrame","ClassTrainerFrame",
    "CharacterFrame","SpellBookFrame","PlayerSpellsFrame","ClassTalentFrame","TalentFrame","CollectionsJournal","EncounterJournal",
    "WorldMapFrame","QuestFrame","GossipFrame","QuestLogFrame","TaxiFrame","LFGParentFrame","PVEFrame","CommunitiesFrame"}
function S:ResourcePanelOpen()
    for _,name in ipairs(resourcePanels) do
        local panel=_G[name]
        if panel and Core:Read(panel.IsVisible or panel.IsShown,panel)==true then return true end
    end
    return false
end

-- Boot Knife attribution is a short-lived evidence window, not a prediction.
-- The proc must be positively readable with a cast/gain observation. Keep
-- old tags only while the same target and a readable current count persist.
local function bootProc()
    local get=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for i=1,80 do
        local a=Core:Read(get,"player",i,"HELPFUL")
        if type(a)~="table" or (type(canaccesstable)=="function" and Core:Read(canaccesstable,a)~=true) then break end
        if S.number(a.spellId) and a.spellId==1329285 then return true end
    end
    return false
end
function S:ResetBootKnifePoints()
    self.bootKnifePoints={}
    self.bootKnifeLastCP=nil
    self.bootKnifePending=nil
    self.bootKnifeGain=nil
    self.bootKnifeProc=nil
    self.bootKnifeOther=nil
end
local function bootTag(self,before,after)
    for i=before+1,math.min(after,before+2,5) do
        if not (self.premedPoints and self.premedPoints[i]) then self.bootKnifePoints[i]=true end
    end
end
function S:TrackBootKnifePoints()
    if not self.db or not self.validTarget() or Core:Read(UnitIsDeadOrGhost,"player")~=false then self:ResetBootKnifePoints();return end
    local cp=self:ComboPoints()
    if cp==nil then self:ResetBootKnifePoints();return end
    local now=GetTime()
    local before=self.bootKnifeLastCP
    local proc=bootProc()
    local oldProc=self.bootKnifeProc
    self.bootKnifePoints=self.bootKnifePoints or {}
    if before and cp<before then
        for i=cp+1,5 do self.bootKnifePoints[i]=nil end
        self.bootKnifePending=nil;self.bootKnifeGain=nil
    elseif before and cp>before then
        local pending=self.bootKnifePending
        if pending and now<=pending.untilTime then
            pending.after=cp
            if pending.proc or proc then
                pending.proc=true
                bootTag(self,pending.before,cp)
                if cp>=math.min(5,pending.before+2) then self.bootKnifePending=nil end
            end
            self.bootKnifeGain=nil
        else
            -- Do not attribute a pre-cast gain after a competing cast.
            self.bootKnifeGain={before=before,after=cp,at=now,proc=proc or oldProc==true,
                other=self.bootKnifeOther and now-self.bootKnifeOther<=.25 or false}
        end
    end
    local pending=self.bootKnifePending
    if pending then
        if now>pending.untilTime then self.bootKnifePending=nil
        elseif proc then
            pending.proc=true
            if pending.after and pending.after==cp then
                bootTag(self,pending.before,cp)
                if cp>=math.min(5,pending.before+2) then self.bootKnifePending=nil end
            end
        end
    end
    self.bootKnifeLastCP=cp
    self.bootKnifeProc=proc
end
function S:BootKnifeCast(id)
    if id~=1329283 and id~=1329549 then
        self.bootKnifePending=nil;self.bootKnifeGain=nil;self.bootKnifeOther=GetTime()
        return
    end
    self:TrackBootKnifePoints()
    local cp=self.bootKnifeLastCP
    if cp==nil then return end
    local now=GetTime()
    local gain=self.bootKnifeGain
    local before=cp
    local proc=self.bootKnifeProc==true
    if gain and not gain.other and now-gain.at<=.25 and gain.after==cp then
        before=gain.before
        proc=gain.proc or proc
        if proc then bootTag(self,before,cp) end
    end
    -- Shank could grant its points and proc in either order. The pending
    -- cast can accept a subsequently confirmed gain only with positive proc evidence.
    self.bootKnifePending=nil
    if cp<math.min(5,before+2) or (cp>before and not proc) then
        self.bootKnifePending={before=before,after=cp>before and cp or nil,untilTime=now+.65,proc=proc}
    end
    self.bootKnifeGain=nil
end
local function editable()
    return S.db and (S.demo=="all" or S.demo=="enabled") and S.db.combo.on and not S.db.combo.locked and not S.inCombat and not Core.locked()
end
-- Normal points away from the character, tangent is the reading direction
-- (left to right or top to bottom). The center point at x/y is the legacy
-- anchor; all other pieces sit on concentric arcs around its selected radius.
local bases={Bottom={0,-1,1,0},Top={0,1,1,0},Left={-1,0,0,-1},Right={1,0,0,-1}}
-- Halo is an optional replacement for the legacy CP-linked energy arc.
-- Keep the user's legacy preference intact so disabling Halo restores it.
local function legacyEnergy(o)
    return o.energyOn and not (S.db and S.db.halo and S.db.halo.on)
end
local function geometry(o)
    local n=bases[o.orientation] or bases.Bottom
    local nx,ny,tx,ty=n[1],n[2],n[3],n[4]
    local vertical=nx~=0
    local radius=o.radius or 150
    local height=32*o.size/100
    local width=height/2
    -- Keep point spacing sufficient even at small radii. Clamp the span to
    -- roughly 100 degrees, reducing the texture size if the ring is tight.
    local pitch=height*.80
    local maxPitch=2*radius*math.sin(math.rad(12.5))
    if pitch>maxPitch then
        local k=maxPitch/pitch
        height,width,pitch=height*k,width*k,maxPitch
    end
    local step=2*math.asin(math.min(1,pitch/(2*radius)))
    local result={points={},segments={},vertical=vertical}
    local mx,my=0,0
    local function record(t,offset,along,w,h)
        local r=radius+offset
        local normal=r*math.cos(along)-radius
        local tangent=r*math.sin(along)
        local x,y=nx*normal+tx*tangent,ny*normal+ty*tangent
        local q={x=x,y=y,w=w,h=h}
        t[#t+1]=q
        mx=math.max(mx,math.abs(x)+w/2)
        my=math.max(my,math.abs(y)+h/2)
        return q
    end
    for i=1,5 do
        local along=(i-3)*step
        local q=record(result.points,0,along,height,height)
        -- The long tip of the square-padded painting faces down at zero.
        -- Rotate it toward the center of the circular HUD at each position.
        if o.orientation=="Top" then q.angle=-along
        elseif o.orientation=="Left" then q.angle=math.pi/2+along
        elseif o.orientation=="Right" then q.angle=-math.pi/2-along
        else q.angle=math.pi+along end
    end
    local energyOffset=height*.66+3
    local barHalf=step*2.35
    local segmentAngle=2*barHalf/SEGMENTS
    local segmentLength=math.max(1.5,2*(radius+energyOffset)*math.sin(segmentAngle/2)*.94)
    local thickness=math.max(3,height*.14)
    if legacyEnergy(o) then
        for i=1,SEGMENTS do
            record(result.segments,energyOffset,-barHalf+(i-.5)*segmentAngle,
                vertical and thickness or segmentLength,vertical and segmentLength or thickness)
        end
    end
    local outer=(legacyEnergy(o) and energyOffset+thickness/2 or height/2)
    if legacyEnergy(o) and o.energyText then
        -- Keep the number horizontal in all four orientations. The side
        -- offset gives the upright label room clear of the vertical track.
        local textW,textH=52,14
        local span=vertical and textW/2 or textH/2
        local bucket={}
        result.label=record(bucket,outer+span+3,0,textW,textH)
        outer=outer+span*2+3
    end
    if o.hints then
        local size=height*1.35
        local bucket={}
        result.hint=record(bucket,outer+size/2+5,0,size,size)
    end
    if o.premed then
        local cfg=o.premedTimerConfig
        local inner=height/2+(vertical and cfg.size*1.5 or cfg.size*.8)+4
        result.premedLabel={x=-nx*inner,y=-ny*inner,w=height,h=height}
    end
    -- The frame remains centered on the middle point, with symmetric bounds
    -- around every possible visible child. Preserve a safe draggable area.
    local screenW,screenH=UIParent:GetWidth(),UIParent:GetHeight()
    local factor=math.min(1,screenW/math.max(1,mx*2),screenH/math.max(1,my*2))
    local function scale(q)
        q.x,q.y,q.w,q.h=q.x*factor,q.y*factor,q.w*factor,q.h*factor
    end
    for _,q in ipairs(result.points) do scale(q) end
    for _,q in ipairs(result.segments) do scale(q) end
    if result.label then scale(result.label) end
    if result.hint then scale(result.hint) end
    if result.premedLabel then scale(result.premedLabel) end
    result.w,result.h=mx*2*factor,my*2*factor
    result.mx,result.my=math.max(0,(screenW-result.w)/2),math.max(0,(screenH-result.h)/2)
    return result
end
local function anchor(t,q)
    t:ClearAllPoints()
    t:SetPoint("CENTER",f,"CENTER",q.x,q.y)
end
local function place(t,q)
    t:SetSize(q.w,q.h)
    anchor(t,q)
end
local function radialUV(t,angle)
    local c,s=math.cos(angle),math.sin(angle)
    local function uv(x,y)
        return .5+(x-.5)*c-(y-.5)*s,.5+(x-.5)*s+(y-.5)*c
    end
    local x1,y1=uv(0,0);local x2,y2=uv(0,1);local x3,y3=uv(1,0);local x4,y4=uv(1,1)
    t:SetTexCoord(x1,y1,x2,y2,x3,y3,x4,y4)
end
function S:FinishComboDrag()
    if not self.comboDragging then return end
    self.comboDragging=nil
    self.comboRenderKey=nil
    self.comboLayoutKey=nil
    f:StopMovingOrSizing()
    local x,y=f:GetCenter()
    local cx,cy=UIParent:GetCenter()
    if self.number(x) and self.number(y) and self.number(cx) and self.number(cy) then
        local o=self.db.combo
        o.followRing=false
        local layout=geometry(o)
        local px,py=self:CanvasSnap(x-cx,y-cy)
        o.x=math.max(-layout.mx,math.min(layout.mx,math.floor(px+.5)))
        o.y=math.max(-layout.my,math.min(layout.my,math.floor(py+.5)))
    end
end
function S:CanvasPlaceCombo(side)
    if not self.canvasActive or not editable() then return end
    self:FinishDrag()
    local o=self.db.combo
    o.followRing=false
    if side~="Center" then o.orientation=side;o.radius=self.db.canvasGuide.radius end
    local layout=geometry(o)
    local x,y=self:CanvasPoint(side)
    o.x=math.max(-layout.mx,math.min(layout.mx,x))
    o.y=math.max(-layout.my,math.min(layout.my,y))
    self.comboLayoutKey=nil
    self:Apply()
end
f:SetScript("OnDragStart",function()
    if not editable() or S.comboDragging or S.dragging or S.haloDragging then return end
    S.comboDragging=true
    f:StartMoving()
end)
f:SetScript("OnDragStop",function()
    S:FinishComboDrag()
    S:Apply()
end)
if f.EnableMouseWheel then
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,d)
        if editable() and not S.comboDragging then
            local o=S.db.combo
            o.size=math.max(25,math.min(250,o.size+d*5))
            S:Apply()
        end
    end)
end
local function comboGlowAlpha(pulsing,fade,now)
    return (S.ComboGlowAlpha or S.GlowAlpha)(S,pulsing,fade,now)
end
local function premedStrength(o,now)
    local scale=o.premedIntensity/100
    local wave=o.premedPulse and (.79+.21*math.sin(now*6)) or .9
    return wave*scale
end
local function countdownLabel(self,now)
    local o=self.db.combo
    local sample=self.comboPremedSample
    local expiry=self.comboPremedExpiry
    local remaining=sample and (90-((now-(self.previewPremedStart or now))%90)) or (expiry and math.ceil(expiry-now))
    if (sample or (o.premed and o.premedTimer)) and self.comboPremedStatus=="unavailable" and remaining and remaining>0 and self.comboCount~=nil then
        local text=self:TimerText(remaining)
        if self.comboPremedText~=text then premedLabel:SetText(text);self.comboPremedText=text end
        premedLabel:Show()
    else premedLabel:Hide() end
end
function S:UpdateComboGlow(now)
    if not self.db then return end
    if now>=(self.resourcePanelNextCheck or 0) then
        self.resourcePanelNextCheck=now+.15
        local panelOpen=not self.demo and self:ResourcePanelOpen() or false
        if self.resourcePanelWasOpen~=panelOpen then
            self.resourcePanelWasOpen=panelOpen
            self:UpdateCombo()
            if self.UpdatePoison then self:UpdatePoison() end
        end
    end
    if self.comboPremedExpiry and now>=self.comboPremedExpiry and not self.demo and not self.comboDragging then
        -- Re-read the client's cooldown when its readable expiry arrives.
        self.comboPremedExpiry=nil;self.comboRenderKey=nil;self:UpdateCombo()
    end
    if not f:IsShown() then return end
    if self.comboPulsing and self.comboCount then
        local strength=comboGlowAlpha(true,1,now)
        for i=1,self.comboCount do emissions[i]:SetAlpha(strength) end
    end
    if self.db.combo.premedPulse and self.comboPremedStatus=="ready" and self.comboCount~=nil then
        local strength=premedStrength(self.db.combo,now)
        for i=1,5 do
            premedHalos[i]:SetAlpha(strength)
            premedEdges[i]:SetAlpha(math.min(1,.55+.45*strength))
        end
    end
    countdownLabel(self,now)
end
local function readEnergy()
    local energy=Core:Read(UnitPower,"player",3)
    if not S.number(energy) or energy<0 then return end
    local max=Core:Read(UnitPowerMax,"player",3)
    if not S.number(max) or max<=0 then return energy end
    if energy>max then return end
    return energy,max
end
-- The cost API supplies one or more SpellPowerCostInfo rows. Do not invent a
-- cost when missing/restricted. Conditional energy charges are used only if
-- their required-aura flag is readable and applicable. Non-flat or ambiguous
-- costs are intentionally ignored by suppressing the helper cue.
local function energyCost(id)
    local entries=Core:Read(C_Spell and C_Spell.GetSpellPowerCost,id)
    if type(entries)~="table" then return end
    local result
    for i=1,16 do
        local cost=entries[i]
        if not S.plain(cost) then return end
        if cost==nil then return result end
        if type(cost)~="table" or not S.number(cost.type) then return end
        if cost.type==3 then
            if not S.plain(cost.requiredAuraID) then return end
            local applies=true
            if cost.requiredAuraID~=nil then
                if not S.number(cost.requiredAuraID) then return end
                if cost.requiredAuraID>0 then
                    if not S.plain(cost.hasRequiredAura) or type(cost.hasRequiredAura)~="boolean" then return end
                    applies=cost.hasRequiredAura
                end
            end
            if applies then
                if not S.number(cost.cost) or cost.cost<0 then return end
                for _,field in ipairs({"costPercent","costPerSec"}) do
                    local value=cost[field]
                    if not S.plain(value) or (value~=nil and (not S.number(value) or value~=0)) then return end
                end
                if result~=nil and result~=cost.cost then return end
                result=cost.cost
            end
        end
    end
    -- A malformed/oversized cost list is not safe to interpret.
end
-- Descending configured threshold, then deterministic order. These are
-- readiness cues, not an optimal rotation, recommendation algorithm or cast.
local finisherOrder={"eviscerate","rupture","deathmark_ready","expose_armor","kidney_shot","snd_ready"}
local function hintFor(o,cp,energy,testing)
    if not o.hints or cp==nil or cp<1 or type(o.finishers)~="table" then return end
    if not testing and (energy==nil or not S.validTarget()) then return end
    local best,minCP=nil,0
    for _,key in ipairs(finisherOrder) do
        local cfg=o.finishers[key]
        if type(cfg)=="table" and cfg.on and type(cfg.cp)=="number" and cfg.cp>=1 and cfg.cp<=5 and cp>=cfg.cp and cfg.cp>minCP then
            local id=S.ids[key]
            local valid=testing
            if not testing and S.number(id) and id>0 and S:Cooldown(key)=="ready" and S:Usable(key,"ready") then
                local cost=energyCost(id)
                valid=cost~=nil and energy>=cost
                if valid and key~="snd_ready" and C_Spell and C_Spell.IsSpellInRange then
                    -- An explicitly available range API must also be readable
                    -- and affirmative; some clients do not expose this API.
                    local range=Core:Read(C_Spell.IsSpellInRange,id,"target")
                    valid=range==true
                end
            end
            if valid then best,minCP=key,cfg.cp end
        end
    end
    return best
end
local function hideEnergy()
    for _,s in ipairs(segments) do s.track:Hide();s.fill:Hide() end
    energyLabel:Hide()
end
local function renderEnergy(energy,max,showText)
    if not energy or not max then hideEnergy();return end
    local count=math.max(0,math.min(SEGMENTS,energy/max*SEGMENTS))
    for i,s in ipairs(segments) do
        s.track:SetShown(true)
        local a=math.min(1,math.max(0,count-i+1))
        s.fill:SetAlpha(a)
        s.fill:SetShown(a>0)
    end
    if showText then energyLabel:SetText(math.floor(energy).."/"..math.floor(max)) end
    energyLabel:SetShown(showText)
end
function S:UpdateCombo()
    if self.UpdateEnergyHalo then self:UpdateEnergyHalo() end
    if not self.db or self.comboDragging then return end
    local o=self.db.combo
    local orientation=o.orientation or "Bottom"
    local desiredX,desiredY=o.x,o.y
    local ring=self.db.ring
    local follows=o.followRing and ring~=nil
    if follows then
        local n=bases[orientation] or bases.Bottom
        o.radius=ring.radius
        desiredX,desiredY=ring.x+n[1]*ring.radius,ring.y+n[2]*ring.radius
    end
    local testing=(self.demo=="all" or self.demo=="enabled") and (o.on or self.previewPremedTimer)
    local sample=testing and (self.previewPremedTimer or self.previewCooldown) and (o.premed or self.previewPremedTimer)
    local premed,expiry
    if (o.premed and o.on) or sample then
        if testing then premed=sample and "unavailable" or "ready"
        elseif not self.demo then premed,expiry=self:PremedStatus() end
    end
    self.comboPremedStatus=premed
    self.comboPremedExpiry=expiry
    self.comboPremedSample=not not sample
    local cp,energy,max
    local normal=not o.combatOnly or self.inCombat
    local stealthState=Core:Read(IsStealthed)
    local stealth=stealthState==true or (stealthState==nil and self.stealthAura==true)
    local override=o.premedOutside and stealth and o.premed
    if testing then cp,energy,max=sample and 2 or 5,70,100
    elseif not self.demo and o.on and Core.db.alert.enabled and Core:Read(UnitIsDeadOrGhost,"player")==false
        and not self:ResourcePanelOpen() and (normal or override) then
        cp=self:ComboPoints()
        if not self.inCombat and (cp==0 or cp==nil) and not stealth and not o.emptyOutOfCombat then cp=nil end
        if normal and (legacyEnergy(o) or (o.hints and cp~=nil)) then energy,max=readEnergy() end
    end
    local purple,red={},{}
    local tags=self.premedPoints or {}
    local redTags=self.bootKnifePoints or {}
    for i=1,5 do
        purple[i]=o.premedGained and (sample and i<=2 or (not testing and o.premed and tags[i]==true)) or false
        red[i]=not purple[i] and o.bootKnifeGained~=false and not testing and redTags[i]==true
    end
    local purpleKey,redKey={},{}
    for i=1,5 do purpleKey[i]=purple[i] and "1" or "0" end
    for i=1,5 do redKey[i]=red[i] and "1" or "0" end
    self.comboPurple=purple
    self.comboRed=red
    local showEnergy=legacyEnergy(o) and energy~=nil and max~=nil
    local selected=hintFor(o,cp,energy,testing)
    self.comboEnergy=showEnergy and energy or nil
    self.comboEnergyMax=showEnergy and max or nil
    self.comboHintKey=selected
    if cp==nil and not showEnergy then
        if follows then o.x,o.y=desiredX,desiredY;self.comboLayoutKey=nil end
        self.comboCount=nil;self.comboRenderKey=nil
        f:EnableMouse(false);f:Hide()
        self.comboPulsing=false
        for i,t in ipairs(points) do t:Hide();emissions[i]:Hide();premedEdges[i]:Hide();premedHalos[i]:Hide() end
        hideEnergy()
        premedLabel:Hide()
        hint:Hide()
        return
    end
    -- Cache layout separately from rapidly changing energy. A drag and a
    -- geometry change invalidate this; power events only update the art.
    local layoutKey=table.concat({desiredX,desiredY,o.size,o.radius or 150,orientation,tostring(legacyEnergy(o)),tostring(o.energyText),
        tostring(o.hints),tostring(o.premed),tostring(o.premedTimer),o.premedTimerConfig.size,o.premedTimerConfig.font,o.premedTimerConfig.anchor,o.premedTimerConfig.x,o.premedTimerConfig.y,UIParent:GetWidth(),UIParent:GetHeight()},":")
    if self.comboLayoutKey~=layoutKey then
        local layout=geometry(o)
        o.x=math.floor(math.max(-layout.mx,math.min(layout.mx,desiredX)))
        o.y=math.floor(math.max(-layout.my,math.min(layout.my,desiredY)))
        f:ClearAllPoints()
        f:SetPoint("CENTER",UIParent,"CENTER",o.x,o.y)
        f:SetSize(layout.w,layout.h)
        for i,t in ipairs(points) do
            local q=layout.points[i]
            place(t,q);place(emissions[i],q);place(premedEdges[i],q)
            place(premedHalos[i],{x=q.x,y=q.y,w=q.w*self.comboPremedHaloScale,h=q.h*self.comboPremedHaloScale})
            radialUV(t,q.angle);radialUV(emissions[i],q.angle);radialUV(premedEdges[i],q.angle);radialUV(premedHalos[i],q.angle)
        end
        for i,q in ipairs(layout.segments) do place(segments[i].track,q);place(segments[i].fill,q) end
        if layout.label then anchor(energyLabel,layout.label) end
        if layout.hint then place(hint,layout.hint) end
        local q=layout.premedLabel
        if not q then
            local n=bases[orientation] or bases.Bottom
            q={x=-n[1]*36,y=-n[2]*36,w=32,h=32}
        end
        self:StyleTimer(premedLabel,f,o.premedTimerConfig,q.w,q.h,q.x,q.y)
        self.comboLayoutKey=follows and layoutKey or table.concat({o.x,o.y,o.size,o.radius or 150,orientation,tostring(legacyEnergy(o)),tostring(o.energyText),
            tostring(o.hints),tostring(o.premed),tostring(o.premedTimer),o.premedTimerConfig.size,o.premedTimerConfig.font,o.premedTimerConfig.anchor,o.premedTimerConfig.x,o.premedTimerConfig.y,UIParent:GetWidth(),UIParent:GetHeight()},":")
        self.comboRenderKey=nil
    end
    local path=self:ComboTextureBase(o)
    local renderKey=table.concat({cp or "unknown",table.concat(purpleKey),table.concat(redKey),premed or "none",expiry or "no expiry",tostring(self.comboPremedSample),tostring(o.premedPulse),o.premedIntensity,tostring(o.premedTimer),tostring(o.pulse),tostring(o.locked),tostring(testing),
        path,o.glow,Core.db.alert.opacity,showEnergy and energy or "unknown",showEnergy and max or "unknown",selected or "none"},":")
    if self.comboRenderKey==renderKey and f:IsShown() then countdownLabel(self,GetTime());return end
    self.comboRenderKey=renderKey
    local gR,gG,gB=self:GlowColor(nil,o)
    self.comboPulsing=gR~=nil and o.pulse and cp==5
    for i,t in ipairs(points) do
        local lit=cp~=nil and i<=cp
        t:SetTexture(path..(lit and (purple[i] and "purple" or red[i] and "red" or "on") or "off")..".tga")
        t:SetAlpha(lit and 1 or .8)
        t:SetShown(cp~=nil)
        local g=emissions[i]
        g:SetTexture(path.."on_glow.tga")
        local show=lit and gR~=nil
        if show then
            if purple[i] then g:SetVertexColor(.65,.53,1,1) elseif red[i] then g:SetVertexColor(1,.22,.15,1) else g:SetVertexColor(gR,gG,gB,1) end
            g:SetAlpha(comboGlowAlpha(self.comboPulsing,1))
        else g:SetAlpha(0) end
        g:SetShown(show)
        local p=premedEdges[i]
        p:SetTexture(path.."premed.tga")
        if premed=="ready" then
            local color=self.comboReadyEdgeColor
            p:SetVertexColor(color[1],color[2],color[3],1)
            p:SetAlpha(math.min(1,.55+.45*premedStrength(o,GetTime())))
        else
            -- Readiness is independent of credited point type. A purple/red
            -- filled gem still retains its own painted core on cooldown.
            p:SetVertexColor(.52,.55,.61,1);p:SetAlpha(.46)
        end
        p:SetShown(cp~=nil and premed~=nil)
        local h=premedHalos[i]
        h:SetTexture(path.."premed_halo.tga")
        local color=self.comboReadyHaloColor
        h:SetVertexColor(color[1],color[2],color[3],1);h:SetAlpha(premedStrength(o,GetTime()))
        h:SetShown(cp~=nil and premed=="ready")
    end
    if showEnergy then renderEnergy(energy,max,o.energyText==true) else hideEnergy() end
    if selected then
        local r=self.byKey[selected]
        hint:SetTexture(self:ArtPath(r,{art="glyph",shape="Natural"},"Natural"))
    end
    hint:SetShown(selected~=nil)
    f:SetAlpha(Core.db.alert.opacity)
    caption:SetText(self:L(sample and "Premeditation • TIMER SAMPLE" or "Resource HUD preview"))
    caption:SetShown(testing)
    f:EnableMouse(testing and not o.locked)
    self.comboCount=cp
    countdownLabel(self,GetTime())
    f:Show()
end
