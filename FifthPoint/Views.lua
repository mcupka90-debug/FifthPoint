local _, Core=...
local S=Core.Signals
if not S then return end
local root=CreateFrame("Frame",nil,UIParent)
root:SetAllPoints(UIParent)
root:EnableMouse(false)
root:Hide()
S.root=root
-- Identity glyphs preserve their square canvas. Every signature shares
-- the same authored side/top geometry so different spells line up.
local function arrangement(r,o)
    if S:UsesSignature(r,o) then
        local shape=S:SignatureShape(r,o)
        local horizontal=shape=="Top" or shape=="Bottom"
        return horizontal and 2 or .5,shape=="Sides",horizontal,shape
    end
    return 1,false,false,"Natural"
end
function S:Source(o)
    local ratio=arrangement(self.byKey[self.db and self.db.selected or "riposte"],o)
    return ratio>1,ratio==1
end
local function orient(t,r,o,flip,w,h)
    t:SetTexCoord(S:SignatureTexCoords(r,o,flip,w,h))
end
-- One renderer for the player's auras, native application bars and the editor.
-- x/y are the center of the actual light, or the midpoint of a mirrored pair.
local function createView(parent)
    local v={frame=parent,arcs={}}
    for i=1,2 do
        local t=parent:CreateTexture(nil,"ARTWORK")
        t:SetBlendMode("BLEND")
        local glow=parent:CreateTexture(nil,"OVERLAY")
        glow:SetBlendMode("BLEND")
        glow:Hide()
        local arc={texture=t,glow=glow,glowEnabled=false,pulsing=false}
        v.arcs[i]=arc
    end
    local text=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    text:SetPoint("TOP",parent,"BOTTOM",0,-2)
    text:Hide()
    v.timer=text
    return v
end
local function stop(v)
    for _,arc in ipairs(v.arcs) do
        arc.glowEnabled=false
        arc.pulsing=false
        arc.glow:Hide()
    end
    v.timer:Hide()
end
local function effectsAlpha(v,fade,guarded,now,onlyGlow)
    for _,arc in ipairs(v.arcs) do
        if not onlyGlow and arc.visible and arc.baseAlpha~=fade then
            if guarded then
                if pcall(arc.texture.SetAlpha,arc.texture,fade) then arc.baseAlpha=fade end
            else arc.texture:SetAlpha(fade);arc.baseAlpha=fade end
        end
        if arc.glowEnabled and (not onlyGlow or arc.pulsing) then
            local strength=S:GlowAlpha(arc.pulsing,fade,now)
            if arc.glowAlpha~=strength then
                if guarded then
                    if pcall(arc.glow.SetAlpha,arc.glow,strength) then arc.glowAlpha=strength end
                else arc.glow:SetAlpha(strength);arc.glowAlpha=strength end
            end
        end
    end
end
function S:Bounds(r,o)
    local ratio,pair,horizontal=arrangement(r,o)
    local size=204.8*(r.size or 1)*o.size/100
    local aspect=(o.aspect or 100)/100
    local w,h
    if self:UsesSignature(r,o) then
        local chord=self:SignatureChord(o,horizontal,self.db.ring.radius)
        aspect=self:SignatureAspect(o)
        if horizontal then w,h=chord*self.signatureLong,chord*self.signatureTopRadial*aspect
        else w,h=chord*self.signatureRadial*aspect,chord*self.signatureLong end
    else w,h=size*aspect,size end
    local fit=math.min(1,UIParent:GetWidth()/(w*(pair and 2 or 1)),UIParent:GetHeight()/h)
    w,h=w*fit,h*fit
    local maxGap=math.max(0,math.min(900,math.floor(UIParent:GetWidth()-2*w)))
    local gap=math.min(maxGap,o.gap)
    -- The painted side bends inward: anchor the outer curve near the
    -- ring, instead of centering the whole rectangular texture on it.
    if pair and o.ring then gap=math.min(maxGap,math.max(0,2*(self.db.ring.radius-.45*w)-w)) end
    local d=pair and (w+gap)/2 or 0
    local mx=math.max(0,math.floor((UIParent:GetWidth()-w-2*d)/2))
    local my=math.max(0,math.floor((UIParent:GetHeight()-h)/2))
    return w,h,d,mx,my,maxGap
end
function S:Position(r,o)
    local w,h,_,mx,my=self:Bounds(r,o)
    local x,y=o.x,o.y
    if o.ring and self:UsesSignature(r,o) then
        local ring=self.db.ring
        x,y=ring.x,ring.y
        local sh=self:SignatureShape(r,o)
        if sh=="Top" then y=y+ring.radius-.35*h
        elseif sh=="Bottom" then y=y-ring.radius+.35*h
        elseif sh=="Left" then x=x-ring.radius+.45*w
        elseif sh=="Right" then x=x+ring.radius-.45*w end
    end
    return math.max(-mx,math.min(mx,x)),math.max(-my,math.min(my,y))
end
function S:ClampPosition(r,o)
    if o.ring and self:UsesSignature(r,o) then return end
    local _,_,_,mx,my,gap=self:Bounds(r,o)
    o.x=math.max(-mx,math.min(mx,o.x))
    o.y=math.max(-my,math.min(my,o.y))
    if self:UsesSignature(r,o) and self:SignatureShape(r,o)=="Sides" then o.gap=math.min(o.gap,gap) end
end
function S:DetachRing(r,o)
    if not o.ring or not self:UsesSignature(r,o) then return end
    local w,_,d=self:Bounds(r,o)
    o.x,o.y=self:Position(r,o)
    if self:SignatureShape(r,o)=="Sides" then o.gap=math.max(0,2*d-w) end
    o.ring=false
end
-- An addon-owned, mouse-transparent layout guide. It is never a live
-- effect and does not read player, camera or protected combat state.
function S:GuideCenter()
    local g=self.db.canvasGuide
    return math.max(-UIParent:GetWidth()/2,math.min(UIParent:GetWidth()/2,g.x)),
        math.max(-UIParent:GetHeight()/2,math.min(UIParent:GetHeight()/2,g.y))
end
local function guideTexture(frame,pool,i,r,g,b,a)
    local t=pool[i]
    if not t then
        t=frame:CreateTexture(nil,"ARTWORK");pool[i]=t
    end
    t:SetColorTexture(r,g,b,a)
    return t
end
local function guideAt(t,frame,x,y,w,h)
    t:ClearAllPoints();t:SetSize(w,h)
    t:SetPoint("CENTER",frame,"CENTER",x,y);t:Show()
end
function S:UpdateCanvasGuides()
    local f=self.guideFrame
    if not self.canvasActive or not self.demo or self.inCombat or Core.locked() then
        if f then f:Hide() end
        return
    end
    local g=self.db.canvasGuide
    if not (g.grid or g.cross or g.circle) then
        if f then f:Hide() end
        return
    end
    if not f then
        f=CreateFrame("Frame",nil,UIParent);f:SetAllPoints(UIParent)
        f:SetFrameStrata("MEDIUM");f:EnableMouse(false);f:Hide()
        self.guideFrame=f;self.guideGrid={};self.guideRing={};self.guideCross={}
    end
    f:Show()
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local x,y=self:GuideCenter()
    local key=table.concat({w,h,x,y,g.radius,g.spacing,tostring(g.grid),tostring(g.circle),tostring(g.cross)},":")
    if self.guideKey==key then return end
    self.guideKey=key
    local grid,ring,cross=self.guideGrid,self.guideRing,self.guideCross
    local n=0
    if g.grid then
        for i=math.ceil((-w/2-x)/g.spacing),math.floor((w/2-x)/g.spacing) do
            n=n+1;guideAt(guideTexture(f,grid,n,.69,.79,.91,.26),f,x+i*g.spacing,0,1,h)
        end
        for i=math.ceil((-h/2-y)/g.spacing),math.floor((h/2-y)/g.spacing) do
            n=n+1;guideAt(guideTexture(f,grid,n,.69,.79,.91,.26),f,0,y+i*g.spacing,w,1)
        end
    end
    for i=n+1,#grid do grid[i]:Hide() end
    -- Dotted gold ring and cardinal markers remain readable without
    -- obscuring aura art, even over a bright game environment.
    n=0
    if g.circle then
        for i=0,119 do
            local a=2*math.pi*i/120
            local size=i%30==0 and 7 or 3
            n=n+1;guideAt(guideTexture(f,ring,n,1,.76,.32,.88),f,x+g.radius*math.cos(a),y+g.radius*math.sin(a),size,size)
        end
    end
    for i=n+1,#ring do ring[i]:Hide() end
    n=0
    if g.cross then
        guideAt(guideTexture(f,cross,1,.12,.08,.04,.65),f,x,0,3,h)
        guideAt(guideTexture(f,cross,2,.12,.08,.04,.65),f,0,y,w,3)
        guideAt(guideTexture(f,cross,3,1,.78,.38,.9),f,x,0,1,h)
        guideAt(guideTexture(f,cross,4,1,.78,.38,.9),f,0,y,w,1)
        n=4
    end
    for i=n+1,#cross do cross[i]:Hide() end
end
local function rounded(n) return math.floor(n+.5) end
function S:CanvasSnap(x,y)
    if not self.canvasActive or not self.demo or self.inCombat or Core.locked() then return x,y end
    local g=self.db.canvasGuide
    local cx,cy=self:GuideCenter()
    local dx,dy=x-cx,y-cy
    if g.snap=="Grid" and g.grid then
        return cx+rounded(dx/g.spacing)*g.spacing,cy+rounded(dy/g.spacing)*g.spacing
    elseif g.snap=="Axis" and g.cross then
        if math.abs(dx)<=18 then x=cx end
        if math.abs(dy)<=18 then y=cy end
    elseif g.snap=="Ring" and g.circle then
        local d=math.sqrt(dx*dx+dy*dy)
        if d>0 and math.abs(d-g.radius)<=28 then
            if math.abs(dx)<=18 then return cx,cy+(dy<0 and -g.radius or g.radius) end
            if math.abs(dy)<=18 then return cx+(dx<0 and -g.radius or g.radius),cy end
            return cx+dx*g.radius/d,cy+dy*g.radius/d
        end
    end
    return x,y
end
function S:CanvasPoint(side)
    local x,y=self:GuideCenter()
    local radius=self.db.canvasGuide.radius
    if side=="Top" then y=y+radius
    elseif side=="Bottom" then y=y-radius
    elseif side=="Left" then x=x-radius
    elseif side=="Right" then x=x+radius end
    return x,y
end
function S:CanvasPlaceSpell(side)
    if not self.canvasActive or not self.demo or self.inCombat or Core.locked() then return end
    local r=self.byKey[self.db.selected]
    local o=self.db[r.key]
    if o.locked or not (self.demo==r.key or self.demo=="all" or (self.demo=="enabled" and o.on)) then return end
    if side=="Pair" and (not self:UsesSignature(r,o) or self:SignatureShape(r,o)~="Sides") then return end
    self:FinishDrag()
    self:DetachRing(r,o)
    if side=="Pair" then
        local w=self:Bounds(r,o)
        o.gap=math.max(0,2*self.db.canvasGuide.radius-w)
        side="Center"
    end
    o.x,o.y=self:CanvasPoint(side)
    self:ClampPosition(r,o)
    self:Apply()
end
local function paint(v,r,active,mode,expiry,preview)
    local o=S.db[r.key]
    local f=v.frame
    local w,h,d,mx,my=S:Bounds(r,o)
    local x,y=S:Position(r,o)
    f:ClearAllPoints()
    f:SetSize(w+2*d,h)
    f:SetPoint("CENTER",UIParent,"CENTER",x,y)
    local a,b,c=1,1,1
    if r.tint then a,b,c=r.tint[1]/255,r.tint[2]/255,r.tint[3]/255 end
    local dim=mode=="cooldown"
    local gR,gG,gB=S:GlowColor(r,o)
    local path=S:ArtPath(r,o,o.shape)
    local sh=S:UsesSignature(r,o) and S:SignatureShape(r,o) or "Natural"
    local rw,rh=S:SignatureRenderSize(r,o,w,h)
    S:StyleTimer(v.timer,f,o.timerConfig,w+2*d,h)
    for i,arc in ipairs(v.arcs) do
        local t,g=arc.texture,arc.glow
        local shown=i==1 or d>0
        if shown then
            local dx=i==1 and -d or d
            t:ClearAllPoints()
            t:SetSize(rw,rh)
            t:SetPoint("CENTER",f,"CENTER",dx,0)
            t:SetTexture(path)
            g:ClearAllPoints()
            g:SetSize(rw,rh)
            g:SetPoint("CENTER",f,"CENTER",dx,0)
            g:SetTexture(S:GlowPath(path))
            t:SetDesaturated(dim)
            t:SetVertexColor(a,b,c,dim and .38 or 1)
            orient(t,r,o,i==2 or sh=="Right",w,h)
            orient(g,r,o,i==2 or sh=="Right",w,h)
            if gR then g:SetVertexColor(gR,gG,gB,1) end
            if arc.handle then
                local grip=arc.handle
                grip:ClearAllPoints()
                grip:SetSize(w,h)
                grip:SetPoint("CENTER",f,"CENTER",dx,0)
            end
        end
        arc.visible=shown
        t:SetShown(shown)
        if arc.handle then arc.handle:SetShown(shown and not o.locked) end
        arc.glowEnabled=shown and active and not dim and gR~=nil
        arc.pulsing=arc.glowEnabled and o.pulse==true
        g:SetShown(arc.glowEnabled)
        arc.glowAlpha=arc.glowEnabled and S:GlowAlpha(arc.pulsing,1) or 0
        g:SetAlpha(arc.glowAlpha)
    end
    f:SetAlpha(active and o.alpha/100 or 0)
    return d,a,b,c
end
local function remaining(expiry,now)
    if not S.number(expiry) then return end
    return math.max(0,expiry-now)
end
local function timed(v,o,mode,expiry,duration,preview)
    local seconds
    if not preview then seconds=remaining(expiry,GetTime())
    elseif S.previewTimer then seconds=30-((GetTime()-(S.previewTimerStart or GetTime()))%30) end
    -- Explicit timer previews show a labeled moving sample even if the
    -- live countdown checkbox is off. Never alter live flags in preview.
    local show=(preview and S.previewTimer or o.timer) and seconds~=nil and seconds>0
    v.timer:SetShown(not not show)
    if show then
        local value=S:TimerText(seconds)
        if v.timerText~=value then v.timer:SetText(value);v.timerText=value end
    end
    local fade=1
    if not preview and o.fade and (mode=="active" or mode=="proc") and seconds then
        fade=math.max(0,math.min(1,seconds/o.fadeSeconds))
    end
    effectsAlpha(v,fade,false)
end
-- Native aura frames may return secret booleans even out of combat.
-- Require a readable false forbidden state before touching our regions.
-- Never use aura visibility as a Lua condition; the client owns visibility.
local function nativeWritable(frame)
    return frame~=nil and Core:Read(frame.IsForbidden,frame)==false
end
function S:UpdateNativeFade(r,ref,now)
    local o=self.db[r.key]
    if not ref.view or not nativeWritable(ref.bar) then return end
    now=now or GetTime()
    local seconds=remaining(ref.expiry,now)
    local factor=seconds and o.fade and math.max(0,math.min(1,seconds/o.fadeSeconds)) or 1
    effectsAlpha(ref.view,factor,true,now)
end
local function configure(ref,r,enabled)
    local bar=ref.bar
    local d,a,b,c=paint(ref.view,r,enabled,"active")
    ref.renderEnabled=enabled
    local opts=S.db[r.key]
    local w,h,gap=S:Bounds(r,opts)
    S:StyleTimer(bar.durationText,bar,opts.timerConfig,w+2*gap,h)
    -- Remove graphical timers entirely. Client-owned duration text can still
    -- display a secret countdown without Lua reading it.
    bar.durationBar:SetAlpha(0)
    bar.durationBar:Hide()
    bar.durationText:SetAlpha(enabled and opts.timer and not r.stealthState and 1 or 0)
    ref.view.timer:Hide()
    S:UpdateNativeFade(r,ref)
end
local container
local function native(ref,r)
    if not container then
        local c=CreateFrame("AuraContainer",nil,root,"CustomAuraContainerTemplate")
        c:SetAllPoints()
        c:SetUnit("player")
        c:SetEnabled(true)
        container=c
    end
    ref.container=container
    local include={}
    for _,id in ipairs(r.aura) do include[id]=true end
    container:AddAuraSlot(ref.slot,"HELPFUL",{
        templateNames={"FifthPointAuraButtonTemplate"},
        sortMethod=AuraContainerSortMethod.ExpirationOnly,
        sortDirection=AuraContainerSortDirection.Reverse,
        candidateFilters={includeSpellIDs=include},
        initializeFrame=function(b)
            ref.button=b
            b:SetAllPoints()
            b:SetAlpha(0)
            b:EnableMouse(false)
            local bar=b.fifthPointBar
            ref.bar=bar
            b:SetApplicationBar(bar,{minApplications=0,maxApplications=1})
            local icon=b.GetIcon and b:GetIcon()
            if icon then icon:SetAlpha(0);icon:Hide() end
            ref.view=createView(bar)
            local line=bar.durationBar
            line:SetAlpha(0);line:Hide()
            local fmt=C_StringUtil.CreateNumericRuleFormatter()
            fmt:AddBreakpoint({threshold=0,step=1,rounding=Enum.NumericRuleFormatRounding.Up,format="%.0f"})
            b:SetDurationText(bar.durationText,{textFormatter=fmt})
            ref.formatter=fmt
            configure(ref,r,Core.db.alert.enabled and S.db[r.key].on)
            b:SetAlpha(1)
        end
    })
    if not ref.button or not ref.view then error("Missing aura button") end
end
function S:BuildNative()
    if Core.locked() or self.attempted then return end
    self.attempted=true
    if C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn,"Blizzard_AuraContainer") end
    for _,r in ipairs(self.rows) do
        if r.aura and not r.readableOnly and not r.targetAura and #r.aura>0 and (not r.stealthState or Core:Read(IsStealthed)==nil) then
            local ref={slot="FifthPoint_"..r.key}
            local ok=pcall(native,ref,r)
            if ok then
                self.native[r.key]=ref
            else
                Core:Note("Readable auras only for "..r.name)
            end
        end
    end
end
local soundFile="Interface\\AddOns\\FifthPoint\\sounds\\FifthPointAlert.ogg"
local sounds={}
local function syncSound(r,enabled)
    local api=C_UnitAuras
    if not api or not api.AddAuraSound or not api.RemoveAuraSound or not Enum or not Enum.UnitAuraSoundTrigger then return end
    for _,id in ipairs(r.aura) do
        if enabled and not sounds[id] then
            local handle=Core:Read(api.AddAuraSound,Enum.UnitAuraSoundTrigger.Added,
                {unitToken="player",spellID=id,soundFileName=soundFile})
            if S.number(handle) then sounds[id]=handle else Core:Note("Aura sound unavailable for "..r.name) end
        elseif not enabled and sounds[id] then
            if pcall(api.RemoveAuraSound,sounds[id]) then sounds[id]=nil end
        end
    end
end
function S:Layout()
    if self.inCombat or Core.locked() then self.dirty=true;return end
    self:BuildNative()
    local a=Core.db.alert
    root:SetAlpha(self.demo and 0 or a.opacity)
    root:SetShown(a.enabled)
    for _,r in ipairs(self.rows) do
        local ref=self.native[r.key]
        local enabled=a.enabled and self.db[r.key].on
        if r.core then Core.db.classes.ROGUE.alert[r.core][0]=self.db[r.key].on end
        if r.aura and not r.silent then syncSound(r,enabled and a.sound>0) end
        if ref then
            if nativeWritable(ref.button) and nativeWritable(ref.bar) then
                if not pcall(configure,ref,r,enabled) then Core:Note("Check layout for "..r.name) end
            else Core:Note("Layout unavailable for "..r.name.." until reload.") end
            if ref.enabled~=enabled then
                local toggle=ref.container.SetAuraSlotEnabled
                if toggle and pcall(toggle,ref.container,ref.slot,enabled) then ref.enabled=enabled
                else Core:Note("Aura slot switch unavailable for "..r.name) end
            end
        elseif self.active[r.key] then
            if enabled then paint(r.view,r,true,r.mode,r.expiry);timed(r.view,self.db[r.key],r.mode,r.expiry,r.duration) else self:Hide(r.key) end
        end
    end
end
function S:Hide(key)
    local r=self.byKey[key]
    self.active[key]=nil
    if r.view then stop(r.view);r.view.frame:Hide() end
    r.expiry=nil
    r.duration=nil
    r.mode=nil
end
function S:HideAll()
    for k in pairs(self.active) do self:Hide(k) end
end
function S:Display(key,show,expiry,mode,duration)
    local r=self.byKey[key]
    if self.demo or not show or not Core.db.alert.enabled or not self.db[key].on or not self:Gate(key) then
        if self.active[key] then self:Hide(key) end
        return
    end
    mode=mode or "ready"
    if (mode=="ready" or mode=="cooldown") and self.CDMSuppresses and self:CDMSuppresses(key) then
        if self.active[key] then self:Hide(key) end
        return
    end
    local fresh=not self.active[key] or r.mode~=mode
    if not r.view then
        local f=CreateFrame("Frame",nil,root)
        f:EnableMouse(false)
        r.view=createView(f)
    end
    if fresh then
        paint(r.view,r,true,mode,expiry)
        r.view.frame:Show()
        self.active[key]=true
        if key=="riposte" and mode~="cooldown" and not self.ripSound and Core.db.alert.sound>0 and PlaySoundFile then
            pcall(PlaySoundFile,soundFile)
            self.ripSound=true
        end
    end
    r.mode=mode
    r.expiry=expiry
    r.duration=duration
    timed(r.view,self.db[key],mode,expiry,duration)
end
-- Updating only addon-owned art. Native aura text is formatted by the
-- client; if expiry is restricted, native art stays at full opacity.
local elapsed=0
local ticker=CreateFrame("Frame",nil,UIParent)
ticker:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.05 then return end
    elapsed=0
    if not S.db then return end
    local now=GetTime()
    if S.UpdateComboGlow then S:UpdateComboGlow(now) end
    if S.demo then
        if S.UpdateTimerSamples then S:UpdateTimerSamples(now) end
        local function previewPulse(v)
            if v and v.frame:IsShown() then
                timed(v,S.db[v.key],"active",nil,nil,true)
            end
        end
        previewPulse(S.preview)
        for _,v in pairs(S.previews or {}) do previewPulse(v) end
        return
    end
    local refresh=false
    for k in pairs(S.active) do
        local r=S.byKey[k]
        if r.expiry and now>=r.expiry then
            if r.mode=="cooldown" then refresh=true end
            S:Hide(k)
        elseif r.view then timed(r.view,S.db[k],r.mode,r.expiry,r.duration) end
    end
    for k,ref in pairs(S.native) do
        -- Only addon-owned configuration controls whether we update.
        -- Blizzard's AuraContainer renders/hides its own slot. Updating
        -- our local light alpha does not inspect or reveal restricted state.
        if ref.renderEnabled and ref.view then
            local o=S.db[k]
            local dynamic=(ref.expiry~=nil and o.fade) or ref.view.arcs[1].pulsing or ref.view.arcs[2].pulsing
            if dynamic then S:UpdateNativeFade(S.byKey[k],ref,now) end
        end
    end
    if refresh then S:CheckActions() end
end)

-- Editing is always done on a separate, ordinary frame. Only the lit
-- rectangles accept mouse input. The gap between two sides stays clickable.
-- A single test reuses one view. Layout editing shows only checked spells;
-- the explicit all-catalog diagnostic may also include unchecked spells.
local function groupMode(key) return key=="all" or key=="enabled" end
local function visibleKey(key)
    return S.demo=="all" or S.demo==key or (S.demo=="enabled" and S.db[key].on)
end
local function editable(v)
    return S.demo and visibleKey(v.key) and not S.db[v.key].locked and not S.inCombat and not Core.locked()
end
function S:FinishDrag()
    if self.FinishEnergyHaloDrag then self:FinishEnergyHaloDrag() end
    if self.FinishPoisonDrag then self:FinishPoisonDrag() end
    if self.FinishComboDrag then self:FinishComboDrag() end
    local key,v=self.dragging,self.dragView
    if not key then return end
    self.dragging,self.dragView=nil,nil
    local f=v.frame
    f:StopMovingOrSizing()
    local x,y=f:GetCenter()
    local cx,cy=UIParent:GetCenter()
    if visibleKey(key) and self.number(x) and self.number(y) and self.number(cx) and self.number(cy) then
        local o=self.db[key]
        local _,_,_,mx,my=self:Bounds(self.byKey[key],o)
        local px,py=self:CanvasSnap(x-cx,y-cy)
        o.x=math.max(-mx,math.min(mx,rounded(px)))
        o.y=math.max(-my,math.min(my,rounded(py)))
    end
end
local function selectView(v)
    if groupMode(S.demo) and S.db.selected~=v.key then
        S.db.selected=v.key
        S:PaintPreview()
        if S.Refresh then S:Refresh() end
    end
end
local function editorView()
    local f=CreateFrame("Frame",nil,UIParent)
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(false)
    local v=createView(f)
    local caption=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    S:LocalizeFont(caption)
    caption:SetPoint("BOTTOM",f,"TOP",0,6)
    caption:Hide()
    v.caption=caption
    for _,arc in ipairs(v.arcs) do
        local grip=CreateFrame("Frame",nil,f)
        arc.handle=grip
        grip:EnableMouse(true)
        grip:RegisterForDrag("LeftButton")
        grip:SetScript("OnDragStart",function()
            if not editable(v) or S.dragging then return end
            S:DetachRing(S.byKey[v.key],S.db[v.key])
            selectView(v)
            S.dragging,S.dragView=v.key,v
            f:StartMoving()
        end)
        grip:SetScript("OnDragStop",function()
            if S.dragView~=v then return end
            S:FinishDrag()
            S:Apply()
        end)
        if grip.EnableMouseWheel then
            grip:EnableMouseWheel(true)
            grip:SetScript("OnMouseWheel",function(_,delta)
                if editable(v) and not S.dragging then
                    selectView(v)
                    local o=S.db[v.key]
                    o.size=math.max(10,math.min(250,o.size+5*delta))
                    S:ClampPosition(S.byKey[v.key],o)
                    S:Apply()
                end
            end)
        end
    end
    return v
end
local function hidePreview(v)
    if not v then return end
    stop(v)
    for _,arc in ipairs(v.arcs) do arc.handle:Hide() end
    v.caption:Hide()
    v.timer:Hide()
    v.frame:Hide()
end
function S:HidePreviews()
    hidePreview(self.preview)
    for _,v in pairs(self.previews or {}) do hidePreview(v) end
end
local function render(v,r,all)
    v.key=r.key
    local o=S.db[r.key]
    local mode=S.previewCooldown and o.cooldown and (r.ready or r.cooldownCapable) and "cooldown" or "active"
    paint(v,r,true,mode,nil,true)
    timed(v,o,mode,nil,nil,true)
    v.frame:SetAlpha(Core.db.alert.opacity*S.db[r.key].alpha/100)
    -- Bring the selected spell forward when its light overlaps another.
    -- The spell list can always select a covered light.
    if v.frame.SetFrameLevel then v.frame:SetFrameLevel(S.db.selected==r.key and 12 or 5) end
    v.caption:SetText((S.db.selected==r.key and "|cffffd36b" or "|cffffffff")..S:L(r.name)..(S.previewTimer and S:L(" • TIMER SAMPLE") or "").."|r")
    v.caption:SetShown(all or S.previewTimer==true)
    v.frame:Show()
end
function S:PaintPreview()
    if not self.demo or self.dragging then return end
    if groupMode(self.demo) then
        self.previews=self.previews or {}
        for _,r in ipairs(self.rows) do
            local v=self.previews[r.key]
            if visibleKey(r.key) then
                if not v then v=editorView();self.previews[r.key]=v end
                render(v,r,true)
            else hidePreview(v) end
        end
    else
        if not self.preview then self.preview=editorView() end
        render(self.preview,self.byKey[self.demo],false)
    end
end
function S:Stop()
    self:FinishDrag()
    self:HidePreviews()
    self.demo=nil;self.poisonPreview=nil
    self:UpdateCanvasGuides()
    self.previewCooldown=nil;self.previewTimer=nil;self.previewTimerStart=nil;self.previewPremedTimer=nil;self.previewPremedStart=nil
    root:SetAlpha(Core.db.alert.opacity)
    if self.inCombat or Core.locked() then self.dirty=true
    else self:Layout() end
    if self.RefreshCDM then self:RefreshCDM() end
    self:CheckActions()
    self:ReadAuras()
    if self.UpdateCDM then self:UpdateCDM() end
    if self.UpdatePoison then self:UpdatePoison() end
    if self.Refresh then self:Refresh() end
end
function S:Test(key)
    if self.inCombat or Core.locked() or Core:Read(UnitAffectingCombat,"player") then
        print(self:L("Fifth Point | Leave combat to edit auras."))
        return
    end
    if not groupMode(key) and not self.byKey[key] then print(self:L("Fifth Point | Unknown spell. Use /fifth list."));return end
    self:FinishDrag()
    if self.demo~=key and (groupMode(self.demo) or groupMode(key)) then self:HidePreviews() end
    if not groupMode(key) then self.db.selected=key end
    self.demo=key
    root:SetAlpha(0)
    self:HideAll()
    self:DrawGlows(false,false,true)
    self:PaintPreview()
    self:UpdateCombo()
    self:UpdateCanvasGuides()
    if self.RefreshCDM then self:RefreshCDM() end
    if self.UpdateCDM then self:UpdateCDM() end
    if self.UpdatePoison then self:UpdatePoison() end
    if self.Refresh then self:Refresh() end
end
function S:Apply()
    if Core.locked() or self.inCombat then self.dirty=true;return end
    self:Layout()
    if self.RefreshCDM then self:RefreshCDM() end
    if self.demo then self:PaintPreview()
    else self:CheckActions();self:ReadAuras() end
    self:UpdateCombo()
    self:UpdateCanvasGuides()
    if self.UpdateCDM then self:UpdateCDM() end
    if self.UpdatePoison then self:UpdatePoison() end
    self:Refresh()
end
