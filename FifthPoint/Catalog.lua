-- Original Forever Rogue effects plus opt-in, readable ability readiness cues.
local _,Core=...
if not Core.enabled then return end
local S={rows={},byKey={},ids={},native={},active={},skins=Core.art,skinByID={}}
Core.Signals=S
for index,skin in ipairs(S.skins) do
    skin.index=index
    S.skinByID[skin.id]=skin
end
local function row(t)
    S.rows[#S.rows+1]=t
    S.byKey[t.key]=t
end
row{key="riposte",name="Riposte",cooldownCapable=true,core=14251,ids={14251},art="signature",shape="Top",pulse=true,
    desc="After a parry, while Riposte is usable against your target."}
row{key="ghostly",name="Ghostly Strike",core=1329326,aura={1329326},art="signature",shape="Sides",pulse=true,
    size=.9,outer=-.1,desc="Next Ambush or Garrote can ignore Stealth during this opener buff; energy, range and positioning still apply."}
row{key="remorseless",name="Remorseless Attacks",core=14143,aura={14143},art="signature",shape="Sides",
    size=1.1,outer=.1,pulse=true,alpha=87,desc="While the critical strike bonus from a kill is active."}
-- These are button highlights in SAO. They have no light overlay until opted in.
row{key="shank",name="Shank",ready=true,target=true,ids={1329549,1329283},art="glyph",shape="Natural",compact=true,x=-210,y=-245,combatOnly=true,
    desc="Optional light while Shank is usable against your target."}
row{key="ambush",name="Ambush",ids={11269,11268,11267,8725,8724,8676},art="glyph",shape="Left",
    desc="Optional light during the Ghostly Strike button highlight."}
row{key="garrote",name="Garrote",ids={11290,11289,8633,8632,8631,703},art="glyph",shape="Right",
    desc="Optional light during the Ghostly Strike button highlight."}
-- Optional ready lights remain on while the client reports a learned spell usable
-- and its own cooldown is clear. No recommendations, hidden combat data or casts.
local function ability(key,name,ids,x,y,target)
    row{key=key,name=name,ids=ids,art="glyph",shape="Natural",default=false,compact=true,
        ready=true,combatOnly=true,target=target,x=x,y=y,
        desc="Ready when learned, usable and off its own cooldown. Range and facing may still matter."}
end
ability("sprint","Sprint",{11305,8696,2983},-150,-245,false)
ability("gouge","Gouge",{11286,11285,8629,1777,1776},-90,-245,true)
ability("blind","Blind",{2094},-30,-245,true)
ability("kick","Kick",{1769,1768,1767,1766},30,-245,true)
ability("snd_ready","Slice and Dice (ready)",{6774,5171},90,-245,true)
ability("evasion","Evasion",{5277},150,-245,false)
ability("vanish","Vanish",{1857,1856},-150,-300,false)
ability("cold","Cold Blood",{14177},-90,-300,false)
ability("flurry","Blade Flurry",{13877},-30,-300,false)
ability("rush","Adrenaline Rush",{13750},30,-300,false)
ability("prep","Preparation",{14185},90,-300,false)
row{key="snd",name="Slice and Dice (buff)",core=5171,aura={5171,6774},art="glyph",compact=true,
    shape="Natural",default=false,silent=true,x=0,y=120,
    desc="Shows the active Slice and Dice buff (either rank), not whether it can be cast."}

-- New opt-in rows use client-reported state only. A spell being learned does
-- not imply an active buff; inactive talents stay artwork choices in the gallery.
local function active(key,name,glyph,ids,shape,x,y,extra)
    local r={key=key,name=name,glyph=glyph,aura=ids,art=Core.signatureKeys[glyph] and "signature" or "glyph",
        shape=shape or "Natural",default=false,x=x,y=y,compact=not Core.signatureKeys[glyph],silent=true,
        desc="Shown only while the matching aura is active."}
    if extra then for k,v in pairs(extra) do r[k]=v end end
    row(r)
end
local function extraReady(key,name,ids,target,finisher,glyph)
    local i=#S.rows-18
    row{key=key,name=name,ids=ids,art="glyph",shape="Natural",default=false,compact=true,ready=true,
        combatOnly=true,target=target,finisher=finisher,glyph=glyph,x=(i%7-3)*60,y=-120-math.floor(i/7)*58,
        desc="Ready when learned, usable and off its own cooldown. Range and facing may still matter."}
end
extraReady("ghostly_ready","Ghostly Strike (ready)",{14278},true,false,"ghostly")
extraReady("deathmark_ready","Death Mark (ready)",{1325758,1325757,1325756,1316709},true,true,"deathmark")
extraReady("sinister_strike","Sinister Strike (ready)",{11294,11293,8621,1760,1759,1758,1757,1752},true)
extraReady("backstab","Backstab (ready)",{25300,11281,11280,11279,8721,2591,2590,2589,53},true)
extraReady("hemorrhage","Hemorrhage (ready)",{16511},true)
extraReady("mutilate","Mutilate (ready)",{1241584,1241582,399956},true)
extraReady("eviscerate","Eviscerate (ready)",{31016,11300,11299,8624,8623,6762,6761,6760,2098},true,true)
extraReady("rupture","Rupture (ready)",{11275,11274,11273,8640,8639,1943},true,true)
extraReady("expose_armor","Expose Armor (ready)",{11198,11197,8650,8649,8647},true,true)
extraReady("sap","Sap (ready)",{11297,2070,6770},true)
extraReady("cheap_shot","Cheap Shot (ready)",{1833},true)
extraReady("kidney_shot","Kidney Shot (ready)",{8643,408},true,true)
extraReady("distract","Distract (ready)",{1725},false)
extraReady("feint","Feint (ready)",{25302,11303,8637,6768,1966},true)
extraReady("stealth","Stealth (ready)",{1787,1786,1785,1784},false)
extraReady("ambush_ready","Ambush (ready)",{11269,11268,11267,8725,8724,8676},true,false,"ambush")
extraReady("garrote_ready","Garrote (ready)",{11290,11289,8633,8632,8631,703},true,false,"garrote")
active("rush_active","Adrenaline Rush (active)","rush",{13750},"Natural",0,95)
active("cold_active","Cold Blood (active)","cold",{14177},"Natural",0,140)
active("flurry_active","Blade Flurry (active)","flurry",{13877},"Natural",120,85)
active("sprint_active","Sprint (active)","sprint",{2983,8696,11305},"Natural",-210,-190)
active("evasion_active","Evasion (active)","evasion",{5277},"Natural",-140,-190)
active("vanish_active","Vanish (active)","vanish",{11327,11329,1856,1857},"Natural",-70,-190)
row{key="stealth_active",name="Stealth (active)",glyph="stealth",art="glyph",shape="Natural",default=true,compact=true,
    x=0,y=-190,stealthState=true,silent=true,aura={1784,1785,1786,1787,11327,11329,1856,1857},
    desc="Shows when you are actually stealthed, including before combat and Vanish. Hides on leaving stealth."}
active("poised","Poised (proc)","poised",{1328826},"Natural",70,-190)
active("venom","Venom (active)","venom",{1310703},"Natural",140,-190)
active("boot_knife","Boot Knife (active)","boot_knife",{1329285},"Top",0,0,{topOnly=true,desc="While the actual Boot Knife buff is active. Signature aura is top only."})
active("deathmark","Death Mark (target debuff)","deathmark",{1325758,1325757,1325756,1316709},"Natural",0,150,{targetAura=true,auraName="Death Mark",auraName2="Marked for Death",readableOnly=true})
-- Openers and preparation may be useful before combat.
for _,k in ipairs({"sap","stealth","cheap_shot","ambush_ready","garrote_ready"}) do
    S.byKey[k].combatOnly=false
end
function S:ArtKey(r)
    local key=r and (r.glyph or r.key) or "riposte"
    return key=="snd_ready" and "snd" or key
end
function S:CanSignature(r) return r~=nil and Core.signatureKeys[r.key]==true end
-- A legacy profile can contain an explicit Signature selection for an effect
-- now represented by a compact glyph. Recognize only formerly allowed rows.
local oldSignatureKeys={riposte=true,snd=true,rush=true,premeditation=true,ghostly=true,remorseless=true,deathmark=true,cold=true,flurry=true,evasion=true,vanish=true,stealth=true,poised=true,venom=true,boot_knife=true,crusader=true,sprint=true}
function S:RetiredSignature(r,id)
    return id=="signature" and not self:CanSignature(r) and oldSignatureKeys[self:ArtKey(r)]==true
end
function S:NormalizeRetiredSignature(r,o,ring)
    -- Preserve the visible old ring slot when converting a former paired/top
    -- effect to a single icon. Detached artwork keeps its exact saved point.
    if o.ring and ring then
        local sh=o.shape
        if sh=="Natural" then sh=self:ArtKey(r)=="ghostly" and "Sides" or "Top" end
        o.x,o.y=ring.x,ring.y
        if sh=="Top" then o.y=o.y+ring.radius
        elseif sh=="Bottom" then o.y=o.y-ring.radius
        elseif sh=="Right" then o.x=o.x+ring.radius
        else o.x=o.x-ring.radius end
    end
    o.art="glyph";o.ring=false;o.shape="Natural"
    -- Old 50% aura was 115px tall; its new compact 20% glyph is ~41px.
    o.size=math.max(10,math.min(250,o.size*.40))
end
-- Paint independent, centered side and top arcs. Size is linear and never depends
-- on the selected ring radius. The ring is a placement guide, not a warp.
S.signatureLong=1;S.signatureRadial=.75;S.signatureTopRadial=.375
function S:SignatureChord(o,horizontal,radius)
    return (horizontal and 2.65 or 4.2)*(o.size or 50)
end
function S:SignatureAspect(o)
    -- Avoid turning an authored bow back into a hairline or a fat sticker.
    local v=(o.aspect or 100)/100
    return v<1 and (.65+(v-.25)*(.35/.75)) or (1+(v-1)*.5)
end
function S:SignatureRenderSize(r,o,w,h)
    return w,h
end
function S:SignatureTexCoords(r,o,flip,w,h)
    if not self:UsesSignature(r,o) then return 0,1,0,1 end
    local shape=self:SignatureShape(r,o)
    local horizontal=shape=="Top" or shape=="Bottom"
    local l,rgt,t,btm=0,horizontal and 1 or .75,0,horizontal and .375 or 1
    if shape=="Bottom" then t,btm=btm,t elseif flip or shape=="Right" then l,rgt=rgt,l end
    return l,rgt,t,btm
end
function S:SignatureShape(r,o)
    if r.topOnly then return "Top" end
    if o.shape~="Natural" then return o.shape end
    local key=self:ArtKey(r)
    return (key=="ghostly" or key=="remorseless") and "Sides" or "Top"
end
function S:IsSignatureArt(id)
    local skin=self.skinByID[id]
    return id=="signature" or (skin and skin.signature==true)
end
function S:ArtAllowed(r,id)
    local skin=self.skinByID[id]
    return skin and (not skin.ghostlyOnly or r.key=="ghostly") and
        (not self:IsSignatureArt(id) or self:CanSignature(r))
end
function S:UsesSignature(r,o)
    return self:IsSignatureArt(o.art) and self:ArtAllowed(r,o.art)
end
function S:SkinChoices(r)
    local skins={}
    for _,skin in ipairs(self.skins) do if self:ArtAllowed(r,skin.id) then skins[#skins+1]=skin end end
    return skins
end
function S:ArtPath(r,o,shape)
    local key=self:ArtKey(r)
    local id=o.art
    local asset
    if self:UsesSignature(r,o) then
        local placement=r.topOnly and "Top" or shape
        if not placement or placement=="Natural" then placement=self:SignatureShape(r,o) end
        local horizontal=placement=="Top" or placement=="Bottom"
        local prefix=id=="signature" and ("signature_"..key) or id
        asset=prefix..(horizontal and "_top" or "_side")
    elseif type(id)=="string" and id:sub(1,6)=="glyph_" and self:ArtAllowed(r,id) then asset=id
    else asset="glyph_"..key end
    return "Interface\\AddOns\\FifthPoint\\textures\\identity\\"..asset..".tga"
end
-- The emission atlas is an original neutral-white mask on alpha, not a
-- second copy of the painting. Color follows the selected artwork by default.
S.glowStyles={"auto","off"}
S.glowNames={auto="Spell color",off="Off"}
local hue={blood={1,.14,.12},fel={.08,.88,.42},lava={1,.35,.08},violet={.70,.30,.88},
    red={.83,.16,.12},gold={.95,.58,.13},green={.46,.76,.22},blue={.33,.58,.86},teal={.28,.77,.74},
    dust={.81,.65,.49},slate={.53,.61,.68},olive={.60,.66,.35}}
local artworkHue={}
for name,keys in pairs({
    violet="sinister_strike shank ghostly ghostly_garrote ghostly_ambush sap distract evasion prep premeditation boot_knife",
    red="backstab garrote hemorrhage eviscerate rupture deathmark gouge kidney_shot",
    gold="ambush snd flurry rush riposte sprint",
    green="mutilate stealth remorseless venom",
    blue="expose_armor cheap_shot feint poised",
    teal="cold",dust="blind",slate="vanish",olive="kick",
}) do
    for key in keys:gmatch("%S+") do artworkHue[key]=name end
end
function S:GlowColor(r,o)
    local preset=o.glow or "auto"
    if preset=="off" then return end
    if not r then return .95,.58,.13 end
    local art=o.art
    local key=self:ArtKey(r)
    if type(art)=="string" and art:sub(1,6)=="glyph_" then key=art:sub(7) end
    local name=artworkHue[key] or "gold"
    local c=hue[name] or hue.gold
    return c[1],c[2],c[3]
end
function S:GlowPath(base)
    return (base:gsub("%.tga$","_glow.tga"))
end
-- Explicit alpha modulation makes expiry fade multiply emission strength
-- rather than fighting an animation track. Geometry never changes.
function S:GlowAlpha(pulsing,fade,now)
    local level=.34
    if pulsing then level=.37+.15*math.sin((now or GetTime())*5.7) end
    return level*(fade or 1)
end
function S:ComboGlowAlpha(pulsing,fade,now)
    local level=.36
    if pulsing then level=.38+.14*math.sin((now or GetTime())*5.7) end
    return level*(fade or 1)
end
S.shapes={"Top","Sides","Bottom","Left","Right","Natural"}
S.sources={"Auto","Vertical","Horizontal","Square"}
S.timerFonts={"Game","Clean","Fantasy","Bold"}
S.timerFontPaths={Game="Fonts\\FRIZQT__.TTF",Clean="Fonts\\ARIALN.TTF",Fantasy="Fonts\\MORPHEUS.TTF",Bold="Fonts\\SKURRI.TTF"}
S.timerAnchors={"Center","Below","Above","Left","Right"}
S.premedColors={edge={.66,.58,.96},halo={.48,.36,.95},point={.78,.65,1}}
function S:TimerSettings(old,defaultAnchor)
    old=type(old)=="table" and old or {}
    local t={size=18,font="Game",anchor=defaultAnchor or "Below",x=0,y=0}
    -- Callers use a separate numeric validator below when loading profiles.
    if type(old.size)=="number" and old.size==old.size then t.size=math.max(10,math.min(48,old.size)) end
    if self.timerFontPaths[old.font] then t.font=old.font end
    for _,a in ipairs(self.timerAnchors) do if old.anchor==a then t.anchor=a end end
    for _,k in ipairs({"x","y"}) do if type(old[k])=="number" and old[k]==old[k] then t[k]=math.max(-500,math.min(500,old[k])) end end
    return t
end
function S:StyleTimer(text,frame,t,w,h,baseX,baseY)
    local x,y=t.x+(baseX or 0),t.y+(baseY or 0)
    local tw,th=t.size*4.5,t.size*1.6
    if t.anchor=="Above" then y=y+h/2+th/2+3
    elseif t.anchor=="Below" then y=y-h/2-th/2-3
    elseif t.anchor=="Left" then x=x-w/2-tw/2-3
    elseif t.anchor=="Right" then x=x+w/2+tw/2+3 end
    text:ClearAllPoints()
    text:SetPoint("CENTER",frame,"CENTER",x,y)
    text:SetSize(tw,th)
    -- Font calls on native aura children are made only outside lockdown.
    local path=self.timerFontPaths[t.font] or self.timerFontPaths.Game
    if text.SetFont then
        local ok,result=pcall(text.SetFont,text,path,t.size,"OUTLINE")
        if not ok or (self.plain(result) and result==false) then
            pcall(text.SetFont,text,STANDARD_TEXT_FONT or self.timerFontPaths.Game,t.size,"OUTLINE")
        end
    end
    if text.SetTextColor then text:SetTextColor(1,.97,.9,1) end
end
function S:TimerText(seconds)
    seconds=math.ceil(seconds)
    if seconds>=60 then return string.format("%d:%02d",math.floor(seconds/60),seconds%60) end
    return tostring(seconds).."s"
end
S.orientations={"Bottom","Top","Left","Right"}
S.finisherKeys={"snd_ready","eviscerate","rupture","deathmark_ready","expose_armor","kidney_shot"}
S.finisherNames={snd_ready="Slice and Dice",eviscerate="Eviscerate",rupture="Rupture",deathmark_ready="Death Mark",expose_armor="Expose Armor",kidney_shot="Kidney Shot"}

local function numeric(n,d,lo,hi)
    if type(n)~="number" or n~=n then return d end
    return math.max(lo,math.min(hi,n))
end
local function flag(t,k,default)
    if type(t[k])=="boolean" then return t[k] end
    return default
end
local function defaultSize(r)
    if r.compact then return 16 end
    return r.art=="signature" and 50 or 24
end
S.comboDefaultSize=80
function S:Defaults(r,a)
    local scale=a and a.scale or 1
    local h=204.8*scale*(r.size or 1)
    local distance=102.4*scale+(a and a.offset/2 or 0)+h*(.25+(r.outer or 0)*.5)
    local x,y=a and a.center.x or 0,a and a.center.y or 0
    if r.x~=nil then x,y=r.x,r.y end
    if r.shape=="Top" then y=y+distance
    elseif r.shape=="Left" then x=x-distance
    elseif r.shape=="Right" then x=x+distance end
    return {on=r.default==true or (r.default~=false and r.core~=nil),art=r.art,alpha=r.alpha or 100,pulse=r.pulse or false,
        size=(a and scale~=1 and not r.compact) and scale*100 or defaultSize(r),shape=r.shape,x=x,y=y,gap=math.max(0,2*distance-h/2),
        locked=true,
        combatOnly=r.combatOnly==true,source="Auto",aspect=100,
        cooldown=false,timer=(a and Core.db.alert.countdown.text>0)==true,timerConfig=self:TimerSettings(nil,"Below"),
        fade=true,fadeSeconds=3,glow="auto",ring=r.art=="signature" and self:CanSignature(r) and not (a and (a.center.x~=0 or a.center.y~=0 or a.offset~=0 or scale~=1))}
end
function S:ReadSettings()
    local old=type(FifthPointPrefs)=="table" and FifthPointPrefs or {}
    local t={schema=Core.schema,version=Core.version,sizePreset=1,ringPreset=1}
    t.language=old.language=="csCZ" and "csCZ" or (old.language=="deDE" and "deDE" or "enUS")
    -- 0.9.0 previously defaulted to 28% compact and 100% major HUD art.
    -- Only migrate numeric factory-size matches once; every distinct user size
    -- and all saved coordinates, tints, and shapes stay untouched.
    local shrinkOld=old.sizePreset~=1
    local migrating=old.schema~=2 and old.schema~=3 and old.schema~=4 and old.schema~=Core.schema
    local shared=type(old.ring)=="table" and old.ring or {}
    t.ring={radius=numeric(shared.radius,150,60,360),x=numeric(shared.x,0,-8192,8192),y=numeric(shared.y,0,-8192,8192)}
    -- Canvas guides are independent of the live shared ring. Saving or
    -- changing these preferences never repositions existing alerts.
    local guide=type(old.canvasGuide)=="table" and old.canvasGuide or {}
    t.canvasGuide={grid=flag(guide,"grid",true),circle=flag(guide,"circle",true),
        cross=flag(guide,"cross",true),spacing=math.floor(numeric(guide.spacing,40,20,120)+.5),
        radius=numeric(guide.radius,t.ring.radius,60,360),
        x=numeric(guide.x,t.ring.x,-8192,8192),y=numeric(guide.y,t.ring.y,-8192,8192),
        snap="Off"}
    for _,mode in ipairs({"Grid","Ring","Axis"}) do
        if guide.snap==mode then t.canvasGuide.snap=mode end
    end
    local cp=type(old.combo)=="table" and old.combo or {}
    t.combo={on=flag(cp,"on",true),locked=flag(cp,"locked",true),x=numeric(cp.x,0,-8192,8192),y=numeric(cp.y,-150,-8192,8192),size=numeric(shrinkOld and cp.size==100 and S.comboDefaultSize or cp.size,S.comboDefaultSize,25,250),pulse=flag(cp,"pulse",true),combatOnly=flag(cp,"combatOnly",false),glow=self.glowNames[cp.glow] and cp.glow or "auto",
        orientation="Bottom",radius=numeric(cp.radius,150,60,360),energyOn=flag(cp,"energyOn",false),
        energyText=flag(cp,"energyText",true),hints=flag(cp,"hints",true),premed=flag(cp,"premed",true),premedPulse=flag(cp,"premedPulse",true),premedTimer=flag(cp,"premedTimer",true),premedOutside=flag(cp,"premedOutside",true),premedIntensity=numeric(cp.premedIntensity,100,25,100),premedGained=flag(cp,"premedGained",true),bootKnifeGained=flag(cp,"bootKnifeGained",true),emptyOutOfCombat=flag(cp,"emptyOutOfCombat",false),premedTimerConfig=self:TimerSettings(cp.premedTimerConfig,"Center"),finishers={}}
    t.combo.shape="Diamond"
    for _,shape in ipairs({"Diamond","Orb","Shank Blade"}) do
        if cp.shape==shape then t.combo.shape=shape end
    end
    t.halo=self:HaloSettings(old.halo)
    t.cdm=self:CDMSettings(old.cdm)
    t.poison=self:PoisonSettings(old.poison)
    local oldComboDefault=(cp.x==nil or cp.x==0) and (cp.y==nil or cp.y==-185 or cp.y==-150) and cp.radius==nil
    t.combo.followRing=flag(cp,"followRing",oldComboDefault)
    if t.combo.followRing then
        t.combo.radius=t.ring.radius
        t.combo.x,t.combo.y=t.ring.x,t.ring.y-t.ring.radius
    end
    for _,side in ipairs(self.orientations) do if cp.orientation==side then t.combo.orientation=side end end
    local oldFinishers=type(cp.finishers)=="table" and cp.finishers or {}
    for _,key in ipairs(self.finisherKeys) do
        local opts=type(oldFinishers[key])=="table" and oldFinishers[key] or {}
        t.combo.finishers[key]={on=flag(opts,"on",key=="snd_ready" or key=="eviscerate"),
            cp=math.floor(numeric(opts.cp,key=="snd_ready" and 3 or 5,1,5)+.5)}
    end
    t.selected=self.byKey[old.selected] and old.selected or "riposte"
    for _,r in ipairs(self.rows) do
        local o=self:Defaults(r,migrating and Core.db.alert or nil)
        local prev=type(old[r.key])=="table" and old[r.key] or {}
        if r.core then o.on=Core.db.classes.ROGUE.alert[r.core][0] end
        if r.core or not migrating then
            local art=prev.art
            if self:ArtAllowed(r,art) then o.art=art
            elseif type(art)=="string" and (art=="edge" or art=="venom" or art=="shadow" or art=="crimson" or art=="phantom" or art=="nightfall") then
                o.art=self:CanSignature(r) and "signature" or "glyph"
            end
            o.alpha=numeric(prev.alpha,o.alpha,5,100)
            o.pulse=flag(prev,"pulse",o.pulse)
        end
        if not migrating then
            o.on=flag(prev,"on",o.on)
            o.locked=flag(prev,"locked",true)
            local oldDefault=r.compact and 28 or 100
            -- Shank was a large noncompact aura before 0.9.0.
            local oldShank=r.key=="shank" and prev.size==100
            local priorSize=prev.size
            if shrinkOld and (prev.size==oldDefault or oldShank) and prev.size>o.size then priorSize=o.size end
            o.size=numeric(priorSize,o.size,10,250)
            o.combatOnly=not r.aura and not r.stealthState and flag(prev,"combatOnly",o.combatOnly) or false
            o.aspect=numeric(prev.aspect,100,25,200)
            o.cooldown=flag(prev,"cooldown",false)
            o.timer=flag(prev,"timer",o.timer)
            -- Replace previously enabled visual progress with numeric time.
            if not prev.timerConfig and (prev.timerStyle=="Bar" or prev.timerStyle=="Arc") then o.timer=true end
            o.timerConfig=self:TimerSettings(prev.timerConfig,"Below")
            o.fade=flag(prev,"fade",true)
            o.fadeSeconds=numeric(prev.fadeSeconds,3,1,5)
            o.glow=self.glowNames[prev.glow] and prev.glow or "auto"
            for _,source in ipairs(self.sources) do if prev.source==source then o.source=source end end
            -- Recognize exact old factory placement, preserving manually moved
            -- coordinates and valid glyph choices. Older unmodified signatures
            -- join the common ring; a moved aura stays independent.
            local function factory(v,d) return v==nil or (type(v)=="number" and math.abs(v-d)<1) end
            local untouched=factory(prev.x,o.x) and factory(prev.y,o.y) and factory(prev.gap,o.gap)
                and (prev.shape==nil or prev.shape==o.shape)
            o.ring=self:UsesSignature(r,o) and untouched
            if old.ringPreset==1 then o.ring=flag(prev,"ring",o.ring) end
            o.x=numeric(prev.x,o.x,-8192,8192)
            o.y=numeric(prev.y,o.y,-8192,8192)
            o.gap=numeric(prev.gap,o.gap,0,900)
            for _,shape in ipairs(self.shapes) do if prev.shape==shape then o.shape=shape end end
        end
        if self:RetiredSignature(r,prev.art) then self:NormalizeRetiredSignature(r,o,t.ring) end
        if not self:UsesSignature(r,o) then o.ring=false
        elseif r.topOnly then o.shape="Top" end
        if r.stealthState then
            o.combatOnly=false
            -- Existing "active" row was an opt-in aura-ID match; migrate once
            -- to the new real stealth indicator, preserving subsequent choices.
            if not old.stealthIndicator then o.on=true end
        end
        t[r.key]=o
    end
    t.stealthIndicator=true
    self.db=t
    if self.RefreshLocalizedFonts then self:RefreshLocalizedFonts() end
    FifthPointPrefs=t
end
