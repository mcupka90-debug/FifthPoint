local now,combat,cp,energy,target=100,false,0,40,false
local dead,level=false,32
local weapons={[16]=1000,[17]=1001};local enchants={[0]={},[1]={}}
local frames,after,cooldown,ccReady,known={},{},{},{},{}
local S={}
local rogue=(arg[1]~="other")
local secret=setmetatable({},{__le=function()error("secret le")end,__lt=function()error("secret lt")end,__tostring=function()error("secret str")end})
function issecretvalue(v)return rawequal(v,secret) end
function canaccessvalue(v)return not issecretvalue(v) end
function UnitClass()return rogue and "Rogue" or "Mage",rogue and "ROGUE" or "MAGE",4 end
function UnitExists()return target end
function UnitCanAttack()return target end
function UnitIsDeadOrGhost()return dead end
function UnitLevel()return level end
function GetInventoryItemID(_,slot)return weapons[slot] end
function UnitAffectingCombat()return combat end
function InCombatLockdown()return combat end
function GetComboPoints(unit,enemy)assert(unit=="player" and enemy=="target");return cp end
function UnitPower(_,p)if p==4 then return cp else return energy end end
function UnitPowerMax()return 100 end
function GetTime()return now end
function GetBuildInfo()return "1.60.1",arg[1]=="native_secret" and "71619" or "71542","",arg[1]=="wrong" and 16002 or 16001 end
local function nothing()end
function canaccesstable(v) return not rawequal(v,secret) end
-- Reproduce the 71542 report for all normal tests. In particular,
-- the UI and combat-reload tests run without the namespaced API.
C_RestrictedActions={}
if arg[1]=="namespace" then
 C_RestrictedActions.InCombatLockdown=InCombatLockdown
 InCombatLockdown=nil
elseif arg[1]=="fallback" then
 C_RestrictedActions=nil
 InCombatLockdown=nil
elseif arg[1]=="global" then
 C_RestrictedActions=nil
 InCombatLockdown=function() if combat then return 1 end end
elseif arg[1]=="both" then
 C_RestrictedActions.InCombatLockdown=function() error("must prefer global") end
 InCombatLockdown=function() if combat then return 1 end end
end
C_EventUtils={IsEventValid=function(name) return not (arg[1]=="limited" and name=="UNIT_COMBAT") end}
C_AddOns={LoadAddOn=function() return true end}
local skipped={}
local ids={}
C_SpecializationInfo={GetTalentInfo=function(q)
 local id=ids[q.talentIndex]
 if q.specializationIndex==1 and id then return {rank=skipped["skill"..id] and 0 or 1, spellID=id,name="skill"..id} end
end}
C_ActionBar={GetSpell=function(k) return ({14251,8676,703,1329283})[k] end}
function PlaySoundFile()return true end
local powerCost=35
function GetSpellPowerCost()return {{type=4,cost=1},{type=3,cost=powerCost}} end
local stealth=false
function IsStealthed()return stealth end
local tinsert=table.insert
Enum={PowerType={ComboPoints=4},SecrecyLevel={ContextuallySecret=2,AlwaysSecret=1},NumericRuleFormatRounding={},UnitAuraSoundTrigger={},StatusBarTimerDirection={},StatusBarFillStyle={}}
if arg[1]=="poison" or arg[1]=="halo_poison" then
 Enum.WeaponSlot={MainHand=0,OffHand=1,Ranged=2}
 Enum.ItemEnchantType={None=0,Permanent=1,Temporary=2,Imbue=3}
 C_Item={GetWeaponEnchantInfo=function(slot)return enchants[slot] end,GetItemInfoInstant=function(id)
    return id,nil,nil,id==2000 and "INVTYPE_SHIELD" or "INVTYPE_WEAPON",nil,id==2000 and 4 or 2,15
 end}
end
C_Spell={IsSpellInRange=function()return true end,GetSpellInfo=function(id)return {iconID=id,name='skill'..id,spellID=id}end,GetSpellPowerCost=GetSpellPowerCost,IsSpellUsable=function(id) if rawequal(ccReady[id],secret) then return secret end return ccReady[id]~=false,false end,
GetSpellCooldown=function(id) if type(cooldown[id])=="table" then return cooldown[id] end return {isActive=cooldown[id] or false, isOnGCD=false,isEnabled=true,startTime=0,duration=0}end}
C_SpellBook={IsSpellKnownOrInSpellBook=function(id)return known[id]~=false end}
C_UnitAuras={GetAuraDataByIndex=nothing,AddAuraSound=function()return 7 end,RemoveAuraSound=nothing,GetPlayerAuraBySpellID=nothing,GetUnitAuraInstanceIDs=function()return {}end}
C_Secrets={GetSpellAuraSecrecy=function() return 2 end}
C_StringUtil={CreateNumericRuleFormatter=function()return {AddBreakpoint=nothing}end}
AuraContainerSortMethod={};AuraContainerSortDirection={}
C_Timer={After=function(t,f)table.insert(after,{now+t,f})end, NewTimer=function(t,f)return {Cancel=nothing} end,NewTicker=function()return {Cancel=nothing} end}
SlashCmdList={};UISpecialFrames={}
local settingsPage
Settings={RegisterCanvasLayoutCategory=function(panel,name)
 assert(not combat and name=="Fifth Point")
 return {panel=panel}
end, RegisterAddOnCategory=function(category) settingsPage=category.panel end}
local m={}
for _,font in ipairs({"GameFontHighlight","GameFontHighlightSmall","GameFontNormal","GameFontNormalLarge","GameFontNormalSmall","GameFontDisableSmall"}) do _G[font]={} end
function m:SetWidth(w)self.width=w end
function m:SetHeight(h)self.height=h end
function m:SetMinMaxValues(a,b)self.lo=a;self.hi=b end
function m:SetJustifyH(v)self.align=v end
function m:SetColorTexture(r,g,b,a)self.color=table.concat({r,g,b,a},",") end
function m:SetAlpha(a)self.alpha=a end
function m:SetFrameLevel(n)self.level=n end
function m:GetFrameLevel()return self.level or 1 end
function m:SetTexture(id)self.source=id end
function m:SetVertexColor(...)self.tint={...} end
function m:SetTexCoord(...)self.uv={...} end
function m:SetBlendMode(mode)self.blend=mode end
function m:SetAllPoints()self.fillsParent=true end
function m:IsForbidden()return false end
function m:GetCenter()
 if self==UIParent then return 683,384 end
 if self==Minimap then return 1250,680 end
 if self.cx then return self.cx,self.cy end
 if self.position and self.position[1]=="CENTER" then return 683+(self.position[4] or 0),384+(self.position[5] or 0) end
 return 700,50
end
function m:StartMoving()assert(not combat and not self.moving);self.moving=true end
function m:StopMovingOrSizing()self.moving=false end
function m:EnableMouse(on)self.mouse=on end
function m:EnableMouseWheel(on)self.wheel=on end
function m:SetDesaturated(on)self.desat=on end
function m:ClearAllPoints()self.cx=nil;self.cy=nil;self.position=nil end
function m:GetEffectiveScale()return 1 end
function m:GetThumbTexture()return self:CreateTexture() end
function m:SetChecked(checked) self.checked=checked end
function m:IsEventRegistered(k)return self.events[k] end
function m:SetPoint(...)self.position={...} end
function m:SetSize(w,h) self.width=w;self.height=h end

function m:SetFont(path,size,flags)
 if self.fakeFontSuccess and path:find("NotoSans",1,true) and not path:find("Display",1,true) then return true end
 if self.rejectCzechFont and path:find("NotoSans",1,true) then return false end
 self.fontPath=path;self.fontSize=size;self.fontFlags=flags;return true
end
function m:GetStringWidth()
 if not self.text or self.text=="" then return 0 end
 if self.zeroPrimaryMetrics and self.fontPath and self.fontPath:find("NotoSans-",1,true) then return 0 end
 return #self.text*5
end
local originalFont="Fonts/FRIZQT__.TTF"
function m:GetFont()return self.fontPath or originalFont,self.fontSize or (self.font=="GameFontNormalLarge" and 16 or 12),self.fontFlags or "" end
function m:CopyFontObject(base)
 self.fontPath,self.fontSize,self.fontFlags=base:GetFont()
end
local buttonOriginal={}
for _,state in ipairs({"Normal","Highlight","Disabled"}) do
 buttonOriginal[state]=setmetatable({fontPath=originalFont,fontSize=12,fontFlags="",state=state},{__index=m})
 m["Get"..state.."FontObject"]=function(self)return self[state.."Font"] or buttonOriginal[state] end
 m["Set"..state.."FontObject"]=function(self,font)self[state.."Font"]=font end
end
function CreateFont(name)
 local f=setmetatable({fontPath=originalFont,fontSize=12,fontFlags=""},{__index=m})
 _G[name]=f;return f
end

function m:SetTextColor(...)self.textColor={...} end
function m:SetFormattedText(fmt,v) self.rawText=v;self.format=fmt end
function m:SetText(t) self.text=t;if self.kind=="EditBox" and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function m:GetText()return self.text or "" end
function m:SetAutoFocus() end
function m:ClearFocus() end
function m:SetShown(v)self.hidden=not v end
function m:SetAuraSlotEnabled(k,enabled)assert(not combat);self[k]=enabled end
function m:GetName()return self.name end
function m:GetParent()return self.parent end
function m:SetScript(k,f)self.scripts[k]=f end
function m:RegisterEvent(k)self.events[k]=true end
function m:UnregisterEvent(k)self.events[k]=nil end
m.RegisterUnitEvent=m.RegisterEvent
function m:CreateTexture(_,layer)local o=CreateFrame("Texture",nil,self);o.layer=layer;return o end
function m:CreateFontString(_,layer,font)local o=CreateFrame("FontString",nil,self);o.font=font;return o end
function m:SetStatusBarTexture(id)self.tex=self:CreateTexture();self.tex.id=id;assert(id)end
function m:GetStatusBarTexture()return self.tex or self:CreateTexture()end
function m:SetStatusBarColor(r,g,b)self.green=g end
function m:SetValue(v)self.value=v;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end end
function m:Hide()
 local visible=not self.hidden
 self.hidden=true
 if visible and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function m:Show()self.hidden=false end
function m:IsShown()return not self.hidden end
function m:IsVisible()return not self.hidden and (not self.parent or self.parent:IsVisible()) end
function m:CreateAnimationGroup() self.animationGroups=(self.animationGroups or 0)+1;return CreateFrame("AnimationGroup") end
m.CreateAnimation=m.CreateAnimationGroup
function m:Play()self.playing=true end
function m:Stop()self.playing=false end
function m:IsPlaying()return self.playing end
function m:GetWidth()return self==Minimap and 140 or 1366 end
function m:GetHeight()return self==Minimap and 140 or 768 end
function m:AddAuraSlot(k,filter,options)
 assert(not combat);if arg[1]=='limited' then error('unavailable')end
 local a=CreateFrame('Aura',nil,self)
 a.icon=a:CreateTexture()
 a.staticItem=a:CreateTexture()
 a.pulsableItem=a:CreateTexture()
 local app=a:CreateTexture()
 a.fifthPointBar=app
 for _,field in ipairs({'customTexture','cooldown','durationMask','durationBar','durationText','applicationCount'}) do app[field]=a:CreateTexture() end
 a.staticItem.applicationCount=a:CreateTexture()
 a.custom=options.candidateFilters
 options.initializeFrame(a)
 return a
end
function m:GetIcon()return self.icon end
local allow={}
for key in ("CreateFontString EnableMouse SetClampedToScreen SetMovable RegisterForDrag StartMoving StopMovingOrSizing SetFrameStrata SetEnabled SetUnit SetAllPoints SetApplicationBar SetDurationBar SetDurationText SetScale SetWidth SetHeight SetTexture SetVertexColor SetDesaturated SetBlendMode SetColorTexture SetAlpha SetTexCoord SetDuration SetLooping SetSmoothing SetOrder SetMinMaxValues SetOrientation SetThumbTexture SetValueStep SetObeyStepOnDrag SetJustifyH ClearAllPoints"):gmatch("%S+") do allow[key]=true end
function CreateFrame(kind,name,parent)
 local o=setmetatable({kind=kind,name=name,parent=parent,scripts={},events={}},{__index=function(t,k) if m[k] then return m[k] end if allow[k] then return nothing end end})
 tinsert(frames,o)
 if name then _G[name]=o end
 return o
end
UIParent=CreateFrame("Frame","UIParent")
local cursorX,cursorY=1250,680
if arg[1]~="limited" then
 Minimap=CreateFrame("Frame","Minimap",UIParent)
 -- Verify the shortcut never mutates the map itself.
 for _,k in ipairs({"ClearAllPoints","SetPoint","SetSize","SetFrameLevel","SetScale","SetScript","SetAlpha","Show","Hide"}) do
    Minimap[k]=function() error("attempted minimap mutation") end
 end
 if arg[1]~="minimap_nocursor" then function GetCursorPosition()return cursorX,cursorY end end
end
for i=1,4 do
 local b=CreateFrame('Button','ActionButton'..i,UIParent)
 b.action=i
 for _,k in ipairs({'Hide','Show','SetSize','SetPoint','SetAttribute','SetParent','SetAlpha','SetScale','SetScript','SetShown'}) do b[k]=function() error("attempted secure mutation") end end
end
if arg[1]=="cdm_integration" then
 Enum.CooldownViewerCategory={Essential=0,Utility=1,TrackedBuff=2}
 C_CooldownViewer={}
 local data={orderedCooldownIDs={91,92,93},cooldownInfoByID={
    [91]={category=0,isKnown=true,isInvisible=false,spellID=1766},
    [92]={category=1,isKnown=true,isInvisible=false,spellID=2983},
    [93]={category=2,isKnown=true,isInvisible=false,spellID=5171}
 }}
 CooldownViewerDataProvider={dirty=false,IsDirty=function(self)return self.dirty end,GetDisplayData=function()return data end}
 local realProvider=CooldownViewerDataProvider
 CooldownViewerSettings={GetDataProvider=function()return realProvider end}
 C_Spell.GetSpellCooldownDuration=function(id,ignoreGCD)
    assert(ignoreGCD)
    local n=id==1769 and 0 or 12
    return {GetRemainingDuration=function()return n end,IsZero=function()return n==0 end}
 end
 function m:SetCooldownFromDurationObject(obj) self.durationObject=obj;return true end
 function m:Clear()self.durationObject=nil end
end
local before={}
for k in pairs(_G) do before[k]=true end
if arg[1]=='limited' then Settings=nil;C_Spell.GetSpellInfo=nil;C_Spell.GetSpellPowerCost=nil;C_UnitAuras.GetAuraDataByIndex=nil;C_SpellBook=nil end
local function loadLua(f)assert(loadfile(f))("FifthPoint",S)end
for f in io.lines("FifthPoint.toc")do
 if f:match("%.lua$") then loadLua((f:gsub("\\","/"))) end
end
if not rogue then assert(not S.Signals and not SlashCmdList.FIFTHPOINT);print("Other class inert");os.exit()end
if arg[1]=="wrong" then assert(not S.Signals);SlashCmdList.FIFTHPOINT("audit");assert(not FifthPointPrefs);print("Unknown client safely disabled");os.exit() end
assert(S.enabled and S.Signals)
local s=S.Signals
for _,v in ipairs(s.skins) do assert(type(v.id)=="string" and v.name and v.index,v.id) end
for _,v in ipairs(s.rows) do if v.talent then ids[#ids+1]=v.talent end end
local handler
for _,o in ipairs(frames) do if o.events.ADDON_LOADED then handler=o end end
assert(handler)
local function fire(e,...)
  if handler.events[e] then handler.scripts.OnEvent(handler,e,...)end
end
local function step(dt)
 now=now+dt
 for i=#after,1,-1 do if now>=after[i][1] then local f=table.remove(after,i);f[2]()end end
 for _,o in ipairs(frames) do if o.scripts.OnUpdate then o.scripts.OnUpdate(o,dt) end end
end
assert(FifthPointDB==nil and FifthPointPrefs==nil and not S.db)
fire("ADDON_LOADED","Other")
fire("PLAYER_LOGIN")
assert(not S.db and not s.db)
local case=arg[1]
if case=="legacy" then
 FifthPointPrefs={schema=1,version="0.6.2-beta",riposte={skin=10,alpha=66,pulse=false},
     cp={on=true},poised={on=true},shank={on=true},boot={on=true},ghostly={skin=2}}
 FifthPointDB={schema=1,version="0.6.2-beta",alert={center={x=27,y=-12},scale=1.2,offset=8},
     classes={ROGUE={alert={[14143]={[0]=false}}}}}
elseif case=="rotation_removed" then
 FifthPointPrefs={schema=S.schema,version="0.13.1-beta",rotation={on=true,spec="manual",order={kick=1},enabled={kick=true}},combo={hints=true,x=44,y=-190,followRing=false,finishers={eviscerate={on=true,cp=4}}},cdm={mode="Hybrid"},poison={on=true}}
elseif case=="details" then
 FifthPointPrefs={schema=2,selected="crusader",crusader={size=150,art=450917,shape="Bottom",
    custom=true,red=24,green=77,blue=249,x=-80,y=-90,locked=false,alpha=71,on=true}}
elseif case=="saved080" then
 FifthPointPrefs={schema=3,selected="gouge",gouge={art=30000007,size=18,shape="Natural",
    source="Horizontal",aspect=140,x=43,y=-260,locked=false,on=true,combatOnly=false},shank={on=true,size=100,x=20,y=-225}}
 FifthPointDB={schema=3}
elseif case=="saved090" then
 FifthPointPrefs={schema=4,theme="Alliance",selected="premeditation",combo={on=true,locked=false,x=52,y=-94,size=130,pulse=false,combatOnly=true},
     premeditation={on=true,art="glyph_shank",timer=true,cooldown=true,fade=false,fadeSeconds=5,size=111,x=-72,y=38},
     riposte={on=true,art="edge",size=100,x=91,y=34},gouge={on=true,size=28,x=112,y=-196},
     crusader={on=true,size=100,x=8,y=90},ghostly={on=true,size=45,x=57,y=92},
     shank={on=true,size=100,x=37,y=-205,art="glyph_thistle_tea"}}
 FifthPointDB={schema=4}
elseif case=="locale_cz_start" then
 FifthPointPrefs={schema=S.schema,language="csCZ"}
elseif case=="locale_de_start" then
 FifthPointPrefs={schema=S.schema,language="deDE"}
elseif case=="minimap" then
 FifthPointDB={schema=3,minimap={angle=90}}
elseif case=="upgrade" then
 FifthPointPrefs={schema=2,selected="unknown",riposte={art=999999,shape="bad",size=0/0,red=-42,blue=788,locked="no",x="oops"},ghostly=77,combo={size=100,x=33,y=-110}}
 FifthPointDB={alert={center="oops",scale=0/0},glow="bad"}
elseif case=="future" then FifthPointPrefs={schema=S.schema+1}
end
fire("ADDON_LOADED","FifthPoint")
if case=="future" then assert(not s.db and FifthPointPrefs.schema==S.schema+1);print("Future profile left intact");os.exit() end
assert(s.db and S.db and S.db==FifthPointDB and s.db==FifthPointPrefs)
fire("ADDON_LOADED","FifthPoint")
if case=="reload" then combat=true end
fire("PLAYER_LOGIN")
assert(S.started and #s.rows==46 and #s.skins==41)
assert(s.byKey.poised and not s.byKey.cp and s.byKey.snd and s.byKey.cold and not s.byKey.premeditation_active and not s.byKey.premeditation)
assert(not s.db.poised.on and not s.db.cp and not s.db.boot)
assert(s.db.schema==S.schema and s.db.shank.combatOnly and not s.db.snd.on and s.db.combo.on)
local c=SlashCmdList.FIFTHPOINT
local function click(b) assert(b.scripts.OnClick);b.scripts.OnClick(b) end
local function visible(b) return b and not b.hidden and (not b.parent or visible(b.parent)) end
local function button(title)
 for _,b in ipairs(frames) do
  if b.kind=="Button" and b.text==title and b.scripts.OnClick and visible(b) then click(b);return end
 end
 error("Missing "..title)
end
local function near(a,b) return math.abs(a-b)<.001 end
if case=="boot_knife" then
 local dir=(arg[0] or ""):match("^(.*[/\\])") or ""
 assert(loadfile(dir.."test_boot_knife.lua"))()(s,c,fire,step,function(v) cp=v;fire("UNIT_POWER_UPDATE","player") end,function(v) target=v;fire("PLAYER_TARGET_CHANGED") end,secret)
 os.exit()
end
if case=="reload" then
 assert(not next(s.native) and not s.minimap);c("unlock riposte");assert(not s.demo)
 combat=false;fire("PLAYER_REGEN_ENABLED");assert(s.native.ghostly and s.minimap)
 print("Combat reload and deferred setup OK");os.exit()
end
if case=="legacy" then
 local r=s.db.riposte
 assert(r.size==120 and r.x==27 and near(r.y,-12+1.2*153.6+4) and r.alpha==66)
 assert(not r.pulse and r.art=="signature" and s.db.ghostly.art=="signature")
 assert(not s.db.shank.on and not s.db.remorseless.on and not s.db.garrote.on)
 print("0.6.2 migration OK");os.exit()
end
if case=="upgrade" then
 local r=s.db.riposte
 assert(s.db.selected=="riposte" and r.art=="signature" and r.shape=="Top" and r.size==50 and r.x==0)
 assert(r.red==nil and r.blue==nil and r.locked and S.db.alert.scale==1)
 assert(s.db.combo.size==80 and s.db.combo.x==33 and s.db.combo.y==-110 and s.db.sizePreset==1)
 print("Malformed saved variables repaired");os.exit()
end
if case=="details" then
 assert(not s.demo and not s.preview and s.db.selected=="riposte")
 assert(not s.db.crusader and not s.byKey.crusader and not s.native.crusader and not s.skinByID.glyph_crusader)
 assert(s.db.riposte and s.native.ghostly)
 print("Retired Crusader selection safely removed at startup");os.exit()
end
if case=="saved080" then
 local o=s.db.gouge
 assert(o.on and not o.combatOnly and o.size==18 and o.source=="Horizontal" and o.aspect==140 and o.x==43 and o.y==-260)
 assert(s.db.shank.on and s.db.shank.size==16 and s.db.shank.x==20 and s.db.shank.y==-225)
 target=true;fire("PLAYER_TARGET_CHANGED")
 assert(s.active.gouge)
 c("test gouge");assert(s.demo=="gouge")
 local t=s.preview.arcs[1].texture
 assert(near(t.width/t.height,1.4) and o.art=="glyph")
 c("stop");assert(s.active.gouge)
 print("Schema 3 saved readiness, placement, aspect and combat mode restored");os.exit()
end
if case=="limited" then
 c("");assert(s.panel:IsShown() and not next(s.native));c("test ghostly");step(120)
 assert(s.demo=="ghostly");c("stop")
 local aura={spellId=1329326,expirationTime=now+5}
 C_UnitAuras.GetAuraDataByIndex=function(unit,i,filter) if i==1 then return aura end end
 fire("UNIT_AURA","player");assert(s.active.ghostly)
 step(6);assert(not s.active.ghostly)
 aura={spellId=secret,expirationTime=secret}
 fire("UNIT_AURA","player");assert(not s.active.ghostly)
 aura={spellId=20007,expirationTime=secret}
 fire("UNIT_AURA","player");assert(not s.active.crusader)
 aura=nil;fire("UNIT_AURA","player");assert(not s.active.crusader)
 -- For an unavailable native API, use both readable Slice and Dice ranks.
 c("test snd");s.db.snd.on=true;c("stop")
 aura={spellId=6774,expirationTime=now+5};fire("UNIT_AURA","player");assert(s.active.snd)
 aura={spellId=5171,expirationTime=now+5};fire("UNIT_AURA","player");assert(s.active.snd)
 aura=nil;fire("UNIT_AURA","player");assert(not s.active.snd)
 print("Unavailable APIs, fallback, secret IDs and expiry OK");os.exit()
end
assert(S.requested==S.registered and not next(S.notes))
assert(settingsPage and SLASH_FIFTHPOINT1=="/fifth" and SLASH_FIFTHPOINT2=="/fifthpoint")
for _,k in ipairs({"ghostly","remorseless"}) do
 local ref=s.native[k]
 assert(ref and ref.button.custom.includeSpellIDs[s.byKey[k].core] and ref.button.icon.hidden,k)
 assert(ref.bar.durationBar.alpha==0 and ref.bar.durationText.alpha==0) -- numeric only
end
if case=="global" or case=="namespace" or case=="both" or case=="fallback" then
 local source=({namespace="C_RestrictedActions.InCombatLockdown",fallback="UnitAffectingCombat + combat events"})[case] or "InCombatLockdown"
 assert(S.lockSource==source)
 button("Open Fifth Point");assert(s.panel:IsShown());c("test");assert(s.demo)
 combat=true;fire("PLAYER_REGEN_DISABLED")
 assert(S.locked() and not s.panel:IsShown() and not s.demo)
 c("");c("test");button("Open Fifth Point");assert(not s.demo and not s.panel:IsShown())
 combat=false;fire("PLAYER_REGEN_ENABLED")
 c("");assert(s.panel:IsShown() and not S.locked())
 print("Slash, settings and combat guard OK: "..S.lockSource);os.exit()
end
c("");assert(s.panel:IsShown())
local ui=s.ui
for k in pairs(_G) do if not before[k] then
 assert(({FifthPointDB=true,FifthPointPrefs=true,SLASH_FIFTHPOINT1=true,SLASH_FIFTHPOINT2=true,FifthPointControls=true})[k] or k:match("^FifthPointCzechButtonFont%d+$"),k)
end end
assert(not s.demo and (case=="saved090" or s.db.selected=="riposte"))
if case=="halo_poison" then
 local h,w=s.db.halo,s.db.poison
 assert(not h.on and not w.on and #ui.tabs==9)
 c("halo");assert(ui.pages[8]:IsShown())
 click(ui.haloOn);assert(h.on and s.haloFrame:IsShown() and not s.poisonFrame:IsShown())
 c("poison");assert(ui.pages[9]:IsShown())
 click(ui.poisonEnable);assert(w.on and s.poisonFrame:IsShown() and s.haloFrame:IsShown())
 click(ui.canvas);click(ui.canvasAll)
 assert(s.canvasActive and s.haloFrame.mouse and s.poisonFrame.mouse)
 click(ui.guideTarget);assert(ui.guideTarget.text=="Resource HUD")
 click(ui.guideTarget);assert(ui.guideTarget.text=="Energy Halo")
 click(ui.guidePlaces.Left);local hx,hy=h.x,h.y
 click(ui.guideTarget);assert(ui.guideTarget.text=="Poison reminder")
 click(ui.guidePlaces.Right);assert(h.x==hx and h.y==hy and w.x==s.db.canvasGuide.x+s.db.canvasGuide.radius)
 click(ui.guideTarget);assert(ui.guideTarget.text:find("Spell: "))
 click(ui.canvasLock);assert(h.locked and w.locked and not s.haloFrame.mouse and not s.poisonFrame.mouse)
 click(ui.canvasExpand);c("stop")
 assert(not s.demo and not s.haloFrame:IsShown() and s.poisonFrame:IsShown())
 energy=65;combat=true;fire("PLAYER_REGEN_DISABLED")
 assert(s.haloFrame:IsShown() and s.haloPercent==65 and s.poisonFrame:IsShown())
 enchants[0]={{hasEnchant=true,enchantID=323,enchantType=3,timeLeft=60000}}
 fire("WEAPON_ENCHANT_CHANGED");assert(s.poisonMHText.text=="" and s.poisonOHText.text=="OH" and s.haloFrame:IsShown())
 enchants[1]={{hasEnchant=true,enchantID=22,enchantType=3,timeLeft=60000}}
 fire("WEAPON_ENCHANT_CHANGED");assert(not s.poisonFrame:IsShown() and s.haloFrame:IsShown())
 energy=secret;enchants[0]={};fire("UNIT_POWER_UPDATE","player");fire("WEAPON_ENCHANT_CHANGED")
 assert(not s.haloFrame:IsShown() and s.poisonFrame:IsShown() and s.poisonMHText.text=="MH" and s.poisonOHText.text=="")
 combat=false;energy=100;fire("PLAYER_REGEN_ENABLED")
 assert(not s.haloFrame:IsShown() and s.poisonFrame:IsShown())
 local code=assert(s:ProfileExport())
 local old=code:gsub("|e,[^|]*",""):gsub("|w,[^|]*","")
 assert(s:ProfileValidate(old))
 local oldHX,oldWX=h.x,w.x;h.x,w.x=11,22
 assert(s:ProfileImport(code,false));assert(h.x==11 and w.x==22)
 assert(s:ProfileImport(code,true));assert(h.x==oldHX and w.x==oldWX)
 c("cz");c("poison");assert(ui.tabs[9].title.text:find("Jed",1,true))
 print("Combined Halo and Poison: independent enable, Canvas locks and positions, live visibility, secret energy, coating and old/new profile import OK");os.exit()
end
if case=="poison" then
 c("poison");assert(ui.pages[9]:IsShown() and not s.db.poison.on and not s.poisonFrame:IsShown())
 click(ui.poisonPreview);assert(s.poisonFrame:IsShown() and s.poisonMHText.text=="MH" and s.poisonOHText.text=="OH")
 assert(s.poisonTexture.source:match("ampoule_3c.tga$"))
 local left,right=s.poisonMHText.position,s.poisonOHText.position
 assert(left[1]=="RIGHT" and left[2]==s.poisonFrame and left[3]=="LEFT" and left[4]<0 and left[5]==0)
 assert(right[1]=="LEFT" and right[2]==s.poisonFrame and right[3]=="RIGHT" and right[4]>0 and right[5]==0)
 click(ui.poisonPreview);assert(not s.poisonFrame:IsShown() and not s.demo)
 click(ui.poisonEnable);assert(s.poisonFrame:IsShown() and s.poisonMissingMH and s.poisonMissingOH)
 local function enchant(id,kind,time)
    return {hasEnchant=true,enchantID=id,enchantType=kind,timeLeft=time or 60000}
 end
 enchants[0]={enchant(323,3)};fire("WEAPON_ENCHANT_CHANGED")
 assert(not s.poisonMissingMH and s.poisonMissingOH and s.poisonMHText.text=="" and s.poisonOHText.text=="OH")
 enchants[1]={enchant(22,3)};fire("WEAPON_ENCHANT_CHANGED")
 assert(not s.poisonFrame:IsShown() and s.poisonMHText.text=="" and s.poisonOHText.text=="")
 enchants[0]={};fire("WEAPON_ENCHANT_CHANGED")
 assert(s.poisonFrame:IsShown() and s.poisonMHText.text=="MH" and s.poisonOHText.text=="")
 enchants[0]={enchant(323,3)};fire("WEAPON_ENCHANT_CHANGED")
 enchants[1]={enchant(40,2)};fire("UNIT_INVENTORY_CHANGED","player")
 assert(s.poisonMissingOH and not s.poisonMissingMH)
 weapons[17]=nil;fire("PLAYER_EQUIPMENT_CHANGED");assert(not s.poisonFrame:IsShown())
 weapons[17]=2000;fire("PLAYER_EQUIPMENT_CHANGED");assert(not s.poisonFrame:IsShown())
 weapons[17]=1002;enchants[1]={enchant(9999,3)};fire("PLAYER_EQUIPMENT_CHANGED");assert(not s.poisonFrame:IsShown())
 enchants[1]={enchant(9999,2)};fire("WEAPON_ENCHANT_CHANGED");assert(not s.poisonFrame:IsShown())
 enchants[1]=secret;fire("WEAPON_ENCHANT_CHANGED");assert(not s.poisonFrame:IsShown())
 enchants[1]={{hasEnchant=secret}};step(1.1);assert(not s.poisonFrame:IsShown())
 enchants[1]={enchant(22,3,0)};step(1.1);assert(s.poisonMissingOH)
 level=19;step(1.1);assert(not s.poisonFrame:IsShown())
 level=secret;step(1.1);assert(not s.poisonFrame:IsShown())
 level=32;fire("PLAYER_LEVEL_UP");assert(s.poisonFrame:IsShown())
 dead=true;fire("PLAYER_DEAD");assert(not s.poisonFrame:IsShown())
 dead=false;fire("PLAYER_ALIVE");assert(s.poisonFrame:IsShown())
 c("poison");click(ui.poisonLabels);assert(s.poisonMHText.text=="" and s.poisonOHText.text=="")
 click(ui.poisonCombat);assert(not s.poisonFrame:IsShown())
 combat=true;fire("PLAYER_REGEN_DISABLED");assert(s.poisonFrame:IsShown() and not s.poisonFrame.mouse)
 enchants[1]={enchant(22,3)};fire("WEAPON_ENCHANT_CHANGED");assert(not s.poisonFrame:IsShown())
 combat=false;fire("PLAYER_REGEN_ENABLED")
 c("poison");click(ui.poisonPreview);click(ui.poisonLock);assert(s.poisonFrame.mouse)
 s.poisonFrame.scripts.OnDragStart(s.poisonFrame);assert(s.poisonDragging)
 s.poisonFrame.cx,s.poisonFrame.cy=783,484
 s.poisonFrame.scripts.OnDragStop(s.poisonFrame)
 assert(s.db.poison.x==100 and s.db.poison.y==100)
 local code=s:ProfileExport();assert(code:find("|w:",1,true) or code:find("w.",1,true) or #code>0)
 click(ui.poisonPreview);assert(not s.poisonFrame:IsShown())
 print("Poison UI, preview, both hands, coating, nonpoison, equipment, unreadable, level, death, combat, drag and timeout OK");os.exit()
end
if case=="cdm_integration" then
 target=true;fire("PLAYER_TARGET_CHANGED")
 s.db.kick.on=true;s.db.kick.combatOnly=false;s.db.kick.cooldown=true
 s:Apply();assert(s.active.kick)
 c("cdm")
 click(ui.cdmModes.CDM)
 local state,count=s:CDMStatus()
 assert(state=="Ready" and count==2 and s.cdmFrame:IsShown())
 assert(s:CDMSuppresses("kick") and not s.active.kick)
 assert(s.cdmIcons[1].tex.source:match("glyph_kick%.tga$"))
 assert(s.cdmIcons[2].cd.durationObject~=nil)
 click(ui.cdmModes.Hybrid);assert(s:CDMSuppresses("kick") and not s.active.kick)
 s.db.cdm.buffs=true;s:Apply();assert(not s:CDMSuppresses("snd"))
 CooldownViewerDataProvider.dirty=true;s:RefreshCDM()
 assert(not s:CDMSuppresses("kick") and s.active.kick and not s.cdmFrame:IsShown())
 CooldownViewerDataProvider.dirty=false;s:RefreshCDM();assert(s.cdmFrame:IsShown())
 local old=CooldownViewerDataProvider
 CooldownViewerDataProvider={IsDirty=function()return true end,GetDisplayData=function()error("legacy global")end}
 s:RefreshCDM();local status,count,source=s:CDMStatus();assert(status=="Ready" and source=="Blizzard cache" and s.cdmFrame:IsShown())
 CooldownViewerDataProvider=old
 c("test enabled");assert(s.demo=="enabled")
 combat=true;fire("PLAYER_REGEN_DISABLED")
 assert(not s.demo and not s.panel:IsShown() and not s.cdmFrame.mouse)
 combat=false;fire("PLAYER_REGEN_ENABLED")
 c("cdm");click(ui.cdmModes.Manual);assert(not s:CDMSuppresses("kick") and s.active.kick)
 print("Integrated CDM list, live row, readiness deduplication, source loss and combat teardown OK");os.exit()
end
if case=="cdm_ui" then
 c("cdm");assert(ui.pages[6]:IsShown() and s.db.cdm.mode=="Manual")
 target=true;fire("PLAYER_TARGET_CHANGED")
 local before=s.db.shank.on
 click(ui.cdmModes.CDM);assert(s.db.cdm.mode=="CDM" and s:CDMStatus()=="No CDM API")
 assert(not s:CDMSuppresses("shank") and s.db.shank.on==before)
 click(ui.cdmModes.Hybrid);assert(s.db.cdm.mode=="Hybrid" and not s:CDMSuppresses("shank"))
 click(ui.cdmModes.Manual);assert(s.db.cdm.mode=="Manual" and s:CDMStatus()=="Manual")
 print("Cooldown tab and missing-source manual fallback OK");os.exit()
end
if case=="profiles_ui" then
 c("profiles");assert(ui.pages[7]:IsShown())
 local x,y,shape,energy=s.db.combo.x,s.db.combo.y,s.db.combo.shape,s.db.combo.energyOn
 local old=s.db.shank.on
 button("Export profile");local code=ui.profileCode:GetText()
 assert(code:match("^FP1:5|") and #code<65536)
 button("Validate code")
 click(ui.profileSpecs.Combat);click(ui.profileModes.PvE)
 button("Apply selected preset");assert(s.db.riposte.on and s.db.flurry.on and not s.db.blind.on)
 assert(s.db.combo.x==x and s.db.combo.y==y and s.db.combo.shape==shape and s.db.combo.energyOn==energy)
 ui.profileCode:SetText("FP1:5|malicious");button("Import profile");assert(s.db.riposte.on)
 ui.profileCode:SetText(code);button("Import profile");assert(s.db.shank.on==old)
 assert(s.db.combo.x==x and s.db.combo.y==y and s.db.combo.shape==shape)
 combat=true;fire("PLAYER_REGEN_DISABLED");assert(not s.panel:IsShown());assert(not s:ProfileImport(code,true))
 print("Profile tab, export, validated import, preset and combat guard OK");os.exit()
end
if case=="energy_halo_native" then
 local h=s.db.halo
 local f=s.haloFrame
 local styleKeys={["Low Profile"]="low",["Blade Crescent"]="blade",["Ground Sweep"]="ground",["Double Trace"]="double"}
 local pct,deliverSecret,fail=.65,true,false
 local curves={}
 C_CurveUtil={CreateCurve=function()
   local c={points={}}
   function c:AddPoint(x,y) self.points[#self.points+1]={x,y} end
   curves[#curves+1]=c
   return c
 end}
 UnitPowerPercent=function(unit,p,unmodified,c)
   assert(unit=="player" and p==3 and unmodified==false)
   if fail then error("native unavailable") end
   if not c then return secret end
   if deliverSecret then return secret end
   local points=c.points
   for j=2,#points do
     local a,b=points[j-1],points[j]
     if pct<=b[1] then return a[2]+(b[2]-a[2])*(pct-a[1])/(b[1]-a[1]) end
   end
   return 1
 end
 h.on=true
 combat=true;energy=secret;fire("PLAYER_REGEN_DISABLED")
 assert(f:IsShown() and s.haloMode=="Native curves" and not s.haloPercent and not s.haloValue and not s.haloMax)
 assert(#curves==32 and #s.haloNativeSlices==32)
 for i,sl in ipairs(s.haloNativeSlices) do
   assert(sl:IsShown() and rawequal(sl.alpha,secret))
   assert(sl.source:match("halo_blade_regular_native%.tga$"))
 end
 assert(rawequal(s.haloNumber.rawText,secret) and s.haloNumber:IsShown())
 deliverSecret=false
 for _,style in ipairs(s.haloStyles) do
   h.style=style
   for _,thickness in ipairs(s.haloThicknesses) do
     h.thickness=thickness
     for _,p in ipairs({0,.25,.65,1}) do
       pct=p;now=now+.2;s:UpdateEnergyHalo()
       for i,sl in ipairs(s.haloNativeSlices) do
         assert(near(sl.alpha,math.max(0,math.min(1,p*32-(i-1)))))
         assert(sl.source:match("halo_"..styleKeys[style].."_"..thickness:lower().."_native%.tga$"))
       end
     end
   end
 end
 h.style="Blade Crescent";h.thickness="Regular"
 
 h.showNumber=false;now=now+.2;s:UpdateEnergyHalo();assert(not s.haloNumber:IsShown())
 h.thickness="Bold";now=now+.2;s:UpdateEnergyHalo();assert(s.haloNativeSlices[1].source:match("halo_blade_bold_native%.tga$"))
 fail=true;now=now+.2;s:UpdateEnergyHalo();assert(not f:IsShown() and s.haloMode=="Native unavailable")
 for _,sl in ipairs(s.haloNativeSlices) do assert(not sl:IsShown()) end
 fail=false;now=now+.2;s:UpdateEnergyHalo();assert(f:IsShown())
 energy=45;now=now+.2;fire("UNIT_POWER_UPDATE","player","ENERGY");assert(s.haloMode=="Readable" and s.haloPercent==45)
 for i,sl in ipairs(s.haloNativeSlices) do assert(near(sl.alpha,math.max(0,math.min(1,.45*32-(i-1))))) end
 energy=secret;now=now+.2;fire("UNIT_POWER_UPDATE","player","ENERGY");assert(f:IsShown())
 combat=false;fire("PLAYER_REGEN_ENABLED");assert(not f:IsShown() and s.haloMode=="Outside combat")
 print("Restricted Energy Halo native curves, secret alpha/text sinks and safe transitions OK");os.exit()
end
if case=="energy_halo" then
 local h=s.db.halo
 local f=s.haloFrame
 local styleKeys={["Low Profile"]="low",["Blade Crescent"]="blade",["Ground Sweep"]="ground",["Double Trace"]="double"}
 assert(h and not h.on and h.locked and h.width==236 and h.height==100 and h.thickness=="Regular" and h.style=="Blade Crescent")
 assert(not f:IsShown() and s.db.combo.energyOn==false)
 local maximum=100
 UnitPowerMax=function(unit,p) assert(unit=="player" and p==3);return maximum end
 local function live(n,m)
    energy=n;maximum=m or 100;fire("UNIT_POWER_UPDATE","player","ENERGY")
 end
 local function charge(n,m)
    local percentage=math.floor(n/m*100+.5)
    assert(f:IsShown() and s.haloValue==n and s.haloMax==m and s.haloPercent==percentage)
    assert(s.haloTexture.source:match("halo_"..styleKeys[h.style].."_"..h.thickness:lower().."_base%.tga$"))
    local uv=s.haloTexture.uv
    assert(near(uv[1],10/512) and near(uv[2],246/512) and near(uv[3],14/128) and near(uv[4],114/128))
    assert(#s.haloNativeSlices==32)
    for i,sl in ipairs(s.haloNativeSlices) do
        local a=math.max(0,math.min(1,n/m*32-(i-1)))
        assert(sl.source:match("halo_"..styleKeys[h.style].."_"..h.thickness:lower().."_native%.tga$"))
        assert(near(sl.alpha,a) and sl:IsShown()==(a>0))
    end
    assert(s.haloNumber:IsShown()==h.showNumber and s.haloNumber.text==tostring(math.floor(n)))
 end
 local p=s.db.combo
 p.energyOn=true;s:Apply()
 assert(s.comboEnergySegments[1].track:IsShown())
 c("combo");click(ui.haloOpen);assert(ui.pages[8]:IsShown())
 click(ui.haloOn);assert(h.on and s.demo=="enabled")
 assert(not s.comboEnergySegments[1].track:IsShown() and p.energyOn)
 for _,style in ipairs(s.haloStyles) do
   click(ui.haloStyles[style]);assert(h.style==style)
   assert(ui.haloStyles[style].preview.source:match("halo_"..styleKeys[style].."_regular_base%.tga$"))
   for _,n in ipairs({0,25,65,100}) do click(ui.haloSamples[n]);charge(n,100);assert(s.haloCaption:IsShown()) end
 end
 click(ui.haloStyles["Blade Crescent"]);assert(h.style=="Blade Crescent")
 click(ui.haloNumber);assert(not h.showNumber and not s.haloNumber:IsShown());click(ui.haloNumber)
 click(ui.haloLock);assert(not h.locked and f.mouse)
 local px,py,ps=p.x,p.y,p.size
 ui.haloWidth:SetValue(260);ui.haloHeight:SetValue(125)
 ui.haloX:SetValue(34);ui.haloY:SetValue(-94)
 click(ui.haloThickness);assert(h.thickness=="Bold")
 assert(f.width==260 and f.height==125 and h.x==34 and h.y==-94)
 assert(p.x==px and p.y==py and p.size==ps)
 click(ui.canvas);assert(s.canvasActive and f.mouse)
 assert(s.demo=="enabled")
 f.scripts.OnDragStart(f);assert(s.haloDragging)
 f.cx,f.cy=683+65,384-110
 f.scripts.OnDragStop(f);assert(h.x==65 and h.y==-110 and not s.haloDragging)
 click(ui.guideTarget);click(ui.guideTarget)
 assert(ui.guideTarget.text=="Energy Halo")
 click(ui.guidePlaces.Center);assert(h.x==0 and h.y==0 and p.x==px and p.y==py)
 click(ui.guidePlaces.Bottom)
 assert(h.x==s.db.canvasGuide.x and h.y==s.db.canvasGuide.y-s.db.canvasGuide.radius)
 click(ui.canvasExpand)
 c("halo");click(ui.haloLock);assert(h.locked and not f.mouse)
 -- No dependence on CP HUD, no ordinary out-of-combat cue.
 p.on=false;s:Apply();assert(f:IsShown() and not s.comboFrame:IsShown())
 c("stop");assert(not f:IsShown())
 live(65);assert(not f:IsShown())
 stealth=true;fire("UPDATE_STEALTH");assert(not f:IsShown())
 c("halo");click(ui.haloStealth);assert(h.stealth);charge(65,100)
 stealth=false;fire("UPDATE_STEALTH");assert(not f:IsShown())
 combat=true;fire("PLAYER_REGEN_DISABLED");assert(f:IsShown() and not f.mouse and not s.haloCaption:IsShown())
 for _,n in ipairs({0,25,65,100}) do live(n);charge(n,100) end
 live(30,120);charge(30,120)
 live(secret);assert(not f:IsShown() and not s.haloPercent)
 live(50,secret);assert(not f:IsShown())
 live(50,0);assert(not f:IsShown())
 live(110,100);assert(not f:IsShown())
 live(65);charge(65,100)
 combat=false;fire("PLAYER_REGEN_ENABLED");assert(not f:IsShown())
 stealth=true;fire("UPDATE_STEALTH");charge(65,100)
 local isStealthed=IsStealthed
 IsStealthed=function() return secret end;fire("UPDATE_STEALTH");assert(not f:IsShown())
 IsStealthed=isStealthed;stealth=false;fire("UPDATE_STEALTH")
 -- Profile import defaults preserve layout; explicit layout can restore it.
 local oldW,oldH,oldX,oldY,oldStyle=h.width,h.height,h.x,h.y,h.thickness
 local design=h.style
 local code=assert(s:ProfileExport())
 local oldCode=code:gsub("|e,[^|]*","")
 assert(s:ProfileValidate(oldCode))
 local legacyStyle=code:gsub(",style=Blade Crescent","")
 assert(legacyStyle~=code and s:ProfileValidate(legacyStyle))
 h.width,h.height,h.x,h.y,h.thickness,h.style=300,140,20,-40,"Thin","Double Trace"
 assert(s:ProfileImport(code,false))
 assert(h.width==300 and h.height==140 and h.x==20 and h.y==-40 and h.thickness=="Thin" and h.style=="Double Trace")
 assert(s:ProfileImport(code,true));assert(h.style==design)
 assert(h.width==oldW and h.height==oldH and h.x==oldX and h.y==oldY and h.thickness==oldStyle)
 s:ReadSettings();h=s.db.halo;p=s.db.combo
 assert(h.on and h.stealth and h.locked and h.width==oldW and h.height==oldH and h.thickness==oldStyle and p.energyOn)
 h.on=false;p.on=true;s:Apply()
 assert(not f:IsShown() and p.energyOn and s.comboEnergySegments[1].track:IsShown())
 c("cz");c("combo");click(ui.haloOpen)
 assert(ui.tabs[8].title.text:find("Halo energie",1,true))
 assert(ui.haloLock.text=="Odemknout svatozář")
 assert(ui.haloStyles["Blade Crescent"].title.text=="Čepelový oblouk")
 print("Energy Halo: four designs and exact fractional fill, live combat/stealth, secret safety, CP independence, classic arc preservation, Canvas/lock/resize, profile and Czech UI OK")
 os.exit()
end
if case=="combo_styles" then
 local dir=arg[0]:match("^(.*[/\\])") or "./"
 assert(loadfile(dir.."test_combo_styles.lua"))()(s,ui,c,click,fire,function(v) cp=v;fire("UNIT_POWER_UPDATE","player") end,function(v) target=v;fire("PLAYER_TARGET_CHANGED") end,secret,near)
 os.exit()
end
if case=="saved090" then
 assert(not s.db.riposte.ring and not s.db.combo.followRing)
 assert(not s.db.theme and s.db.selected=="riposte" and not s.db.premeditation and s.db.combo.premed)
 assert(s.db.combo.on and not s.db.combo.locked and not s.db.combo.pulse and s.db.combo.combatOnly and s.db.combo.size==130)
 assert(s.db.combo.x==52 and s.db.combo.y==-94)
 assert(s.db.schema==5 and s.db.ringPreset==1 and s.db.sizePreset==1 and s.db.riposte.art=="signature" and s.db.riposte.size==50 and s.db.riposte.x==91 and s.db.riposte.y==34)
 assert(s.db.gouge.size==16 and s.db.gouge.x==112 and s.db.gouge.y==-196)
 assert(not s.db.crusader and s.db.ghostly.size==45 and s.db.ghostly.x==57)
 assert(s.db.shank.size==16 and s.db.shank.x==37 and s.db.shank.y==-205 and s.db.shank.art=="glyph")
 -- Once migrated, subsequently chosen sizes equal to the old defaults stay.
 assert(s.db.combo.glow=="auto" and s.db.riposte.glow=="auto")
 s.db.gouge.size=28;s.db.riposte.size=100
 s.db.gouge.glow="fel";s.db.combo.glow="lava";s.db.shank.glow="invalid"
 s.db.ring.radius=165;s.db.ring.x=12;s.db.ring.y=-6;s.db.riposte.ring=true;s.db.riposte.timerConfig.size=26
 s.db.combo.orientation="Left";s.db.combo.radius=177;s.db.combo.energyOn=true;s.db.combo.energyText=false
 s.db.combo.finishers.rupture.on=true;s.db.combo.finishers.rupture.cp=4;s:ReadSettings()
 assert(s.db.gouge.size==28 and s.db.riposte.size==100 and s.db.combo.size==130)
 assert(s.db.gouge.glow=="auto" and s.db.combo.glow=="auto" and s.db.shank.glow=="auto")
 assert(s.db.ring.radius==165 and s.db.ring.x==12 and s.db.ring.y==-6 and s.db.riposte.ring and s.db.riposte.timerConfig.size==26)
 assert(s.db.combo.orientation=="Left" and s.db.combo.radius==177 and s.db.combo.energyOn and not s.db.combo.energyText)
 assert(s.db.combo.finishers.rupture.on and s.db.combo.finishers.rupture.cp==4 and not s.db.combo.followRing)
 c("stop");print("Schema 4 to 5 art/ring/resource migration and new preferences restored");os.exit()
end
if case=="ringtimer" then
 -- New profile: one circular signature layout, optional graphical timers,
 -- and no fabricated seconds or progress in visual previews.
 assert(s.db.ring.radius==150 and s.db.combo.followRing and s.db.combo.radius==150 and not s.db.combo.energyOn)
 assert(s.db.combo.finishers.snd_ready.on and s.db.combo.finishers.snd_ready.cp==3)
 assert(s.db.riposte.ring and s.db.ghostly.ring and not s.db.riposte.timer and not s.db.riposte.timerStyle)
 c("test riposte")
 local v=s.preview
 assert(near(v.frame.position[5],150-.35*132.5*.375) and not v.timer:IsShown() and not v.progressFill and not v.arcs[1].segments)
 click(ui.tabs[3]);click(ui.previewTimer);assert(v.timer:IsShown() and v.timer.text=="30s" and v.caption.text:match("TIMER SAMPLE"))
 step(2);assert(v.timer.text=="28s")
 click(ui.previewTimer);assert(not v.timer:IsShown())
 click(ui.tabs[3]);ui.ringRadius:SetValue(170);ui.ringX:SetValue(12);ui.ringY:SetValue(8)
 assert(s.db.ring.radius==170 and v.frame.position[4]==12 and near(v.frame.position[5],178-.35*132.5*.375))
 assert(s.db.combo.x==12 and s.db.combo.y==-162 and s.db.combo.radius==170)
 c("unlock ghostly")
 local o=s.db.ghostly
 local w,h,d=s:Bounds(s.byKey.ghostly,o)
 assert(near(h,210) and near(w,210*.75) and near(d,170-.45*w) and v.frame.position[4]==12 and v.frame.position[5]==8)
 click(ui.shapes.Right);assert(near(v.frame.position[4],182-.45*w) and v.frame.position[5]==8)
 click(ui.shapes.Left);assert(near(v.frame.position[4],-158+.45*w))
 click(ui.shapes.Bottom);assert(v.frame.position[4]==12 and near(v.frame.position[5],-162+.35*132.5*.375))
 click(ui.ringCheck);assert(not o.ring and o.x==12 and near(o.y,-162+.35*132.5*.375))
 ui.x:SetValue(44);ui.y:SetValue(38);assert(v.frame.position[4]==44 and v.frame.position[5]==38)
 click(ui.ringCheck);assert(o.ring and v.frame.position[4]==12)
 local grip=v.arcs[1].handle
 grip.scripts.OnDragStart(grip);assert(not o.ring)
 v.frame.cx,v.frame.cy=683+29,384+41;grip.scripts.OnDragStop(grip)
 assert(o.x==29 and o.y==41 and not o.ring)
 -- Numeric timers: actual readable state, native text and independent styling.
 c("stop")
 local ref=s.native.ghostly
 o.on=true;o.timer=true
 local a={spellId=1329326,expirationTime=now+5,duration=10}
 C_UnitAuras.GetAuraDataByIndex=function(unit,i,filter) if i==1 and unit=="player" then return a end end
 s:Apply()
 assert(ref.bar.durationBar.alpha==0 and ref.bar.durationText.alpha==1 and not ref.view.progressFill)
 c("timers");click(ui.spellTimerFont);click(ui.spellTimerAnchor)
 ui.spellTimerSize:SetValue(32);ui.spellTimerX:SetValue(16);ui.spellTimerY:SetValue(-11)
 assert(o.timerConfig.font=="Clean" and o.timerConfig.anchor=="Above" and o.timerConfig.size==32)
 assert(ref.bar.durationText.fontSize==32 and ref.bar.durationText.fontPath:match("ARIALN"))
 click(ui.timerTest);assert(v.timer:IsShown() and v.timer.fontSize==32 and v.timer.position[4]==16)
 step(3);assert(v.timer.text=="27s")
 click(ui.timerTest);assert(not v.timer:IsShown())
 c("stop");a.duration=secret;fire("UNIT_AURA","player");assert(ref.bar.durationBar.alpha==0)
 o.timer=false;s:Apply();assert(ref.bar.durationText.alpha==0)
 -- Non-native cooldown keeps numbers only, never graphical indicators.
 local sh=s.db.shank
 sh.on=true;sh.combatOnly=false;sh.cooldown=true;sh.timer=true
 target=true;local id=s.ids.shank
 cooldown[id]={isActive=true,isOnGCD=false,isEnabled=true,startTime=now,duration=10}
 s:Apply()
 local ready=s.byKey.shank.view
 assert(ready.timer:IsShown() and ready.timer.text=="10s" and not ready.progressFill)
 step(4);assert(ready.timer.text=="6s")
 cooldown[id]={isActive=true,isOnGCD=false,isEnabled=true,startTime=secret,duration=secret}
 fire("SPELL_UPDATE_COOLDOWN");assert(not ready.timer:IsShown())
 print("Common ring, authored shapes, detach, real numeric timers and editable moving preview OK");os.exit()
end
if case=="native_secret" then
 -- Live build 71619 returned a secret boolean from native AuraContainer
 -- visibility. Stock Lua cannot make truly secret booleans; make the
 -- forbidden visibility query itself throw, and track whether it is called.
 local ref=assert(s.native.remorseless)
 local o=s.db.remorseless
 o.on=true;o.pulse=true;o.fade=true;o.fadeSeconds=3;o.glow="auto"
 s:Apply()
 local visCalls=0
 ref.bar.IsVisible=function() visCalls=visCalls+1;error("secret boolean visibility query") end
 local arc=ref.view.arcs[1]
 local initial=arc.glow.alpha
 step(.23)
 assert(visCalls==0 and not near(arc.glow.alpha,initial) and arc.glow:IsShown())
 assert(near(arc.texture.alpha,1) and near(arc.glow.alpha,s:GlowAlpha(true,1,now)))
 -- A native expiry remains useful only when independently readable.
 ref.expiry=now+1.5
 step(.15)
 local factor=(ref.expiry-now)/o.fadeSeconds
 assert(near(arc.texture.alpha,factor) and near(arc.glow.alpha,s:GlowAlpha(true,factor,now)))
 -- A forbidden/secret status must not trigger writes, including on layout
 -- and aura events. Resume normal updates after it is readable again.
 local previousBase,previousGlow=arc.texture.alpha,arc.glow.alpha
 ref.bar.IsForbidden=function()return secret end
 ref.button.IsForbidden=function()return secret end
 ref.expiry=now+1
 step(.1)
 assert(near(arc.texture.alpha,previousBase) and near(arc.glow.alpha,previousGlow))
 fire("UNIT_AURA","player");s:Apply()
 assert(near(arc.texture.alpha,previousBase) and near(arc.glow.alpha,previousGlow))
 ref.bar.IsForbidden=function()return true end
 step(.1)
 assert(near(arc.glow.alpha,previousGlow))
 ref.bar.IsForbidden=function()return false end
 ref.button.IsForbidden=function()return false end
 s:Apply()
 ref.expiry=nil
 step(.2)
 assert(near(arc.texture.alpha,1) and near(arc.glow.alpha,s:GlowAlpha(true,1,now)))
 for _=1,1100 do step(.052) end
 assert(visCalls==0 and arc.glow:IsShown())
 print("71619 native visibility regression: 1100 updates, secret/forbidden guards, pulse and expiry fade OK");os.exit()
end
if case=="glow" then
 c("test riposte")
 local o=s.db.riposte
 local v=s.preview
 local a=v.arcs[1]
 local base,glow=a.texture,a.glow
 assert(o.glow=="auto" and base.blend=="BLEND" and glow.blend=="BLEND")
 assert(base.source:match("identity.*signature_riposte_top.tga$") and glow.source:match("signature_riposte_top_glow.tga$"))
 assert(glow:IsShown() and a.pulsing and not base.animationGroups and not glow.animationGroups and not v.frame.animationGroups)
 local w,h,alpha=base.width,base.height,base.alpha
 local strength=glow.alpha
 step(.23)
 assert(base.width==w and base.height==h and near(base.alpha,alpha) and not near(glow.alpha,strength))
 assert(near(glow.alpha,s:GlowAlpha(true,1,now)))
 click(ui.pulse);assert(not a.pulsing and glow:IsShown() and near(glow.alpha,.34))
 step(.31);assert(near(glow.alpha,.34) and near(base.alpha,alpha))
 assert(not ui.red and not ui.glowChoices.blood and not ui.glowChoices.fel and not ui.glowChoices.lava and not s.db.theme)
 click(ui.glowChoices.off);assert(o.glow=="off" and not glow:IsShown() and not ui.selectedGlow:IsShown())
 click(ui.pulse);step(.4);assert(not glow:IsShown() and not a.pulsing and base:IsShown())
 click(ui.glowChoices.auto);assert(o.glow=="auto" and glow:IsShown() and a.pulsing and ui.selectedGlow:IsShown())
 o.art="glyph_venom";s:Apply()
 assert(glow.source:match("glyph_venom_glow.tga$") and near(glow.tint[1],.46) and near(glow.tint[2],.76))
 o.art="glyph_gouge";s:Apply();assert(near(glow.tint[1],.83) and near(glow.tint[2],.16))
 o.art="glyph_blind";s:Apply();assert(near(glow.tint[1],.81) and near(glow.tint[2],.65))
 o.art="glyph_shank";s:Apply();assert(near(glow.tint[1],.70) and near(glow.tint[3],.88))
 c("unlock riposte");o.art="signature";s:Apply();click(ui.shapes.Sides)
 for i,arc in ipairs(v.arcs) do
    assert(arc.texture:IsShown() and arc.glow:IsShown() and arc.glow.source:match("signature_riposte_side_glow.tga$"))
    assert(arc.texture.width==arc.glow.width and arc.texture.height==arc.glow.height)
    assert(table.concat(arc.texture.uv,",")==table.concat(arc.glow.uv,","))
    assert(arc.texture.position[4]==arc.glow.position[4])
 end
 assert(table.concat(v.arcs[1].glow.uv,",")~=table.concat(v.arcs[2].glow.uv,","))
 click(ui.shapes.Bottom);assert(glow.source:match("signature_riposte_top_glow.tga$") and not v.arcs[2].glow:IsShown())
 assert(table.concat(glow.uv,",")==table.concat(base.uv,",") and near(glow.width,base.width))
 assert(near(glow.tint[2],.58))
 o.cooldown=true;s:Apply();assert(glow:IsShown())
 click(ui.tabs[3]);click(ui.previewCooldown);assert(not glow:IsShown() and base.desat and near(base.tint[4],.38))
 click(ui.previewCooldown);assert(glow:IsShown() and near(base.tint[4],1))
 c("stop");assert(not glow:IsShown() and not a.pulsing and not v.frame:IsShown() and not s.previewCooldown)
 print("Restrained BLEND glow, identity hues, static base, aligned signature masks, independent theme and tint, cooldown hiding OK");os.exit()
end
if case=="timers" then
 c("edit shank")
 local o=s.db.shank
 o.on=true;o.combatOnly=false;o.pulse=true
 click(ui.cooldown);click(ui.timer)
 assert(o.cooldown and o.timer)
 c("stop")
 target=true
 local id=s.ids.shank
 cooldown[id]={isActive=true,isOnGCD=false,isEnabled=true,startTime=now,duration=10}
 fire("SPELL_UPDATE_COOLDOWN")
 local r=s.byKey.shank;local v=r.view
 assert(s.active.shank and r.mode=="cooldown" and v.timer:IsShown() and v.timer.text=="10s")
 assert(v.arcs[1].texture.desat and not v.arcs[1].pulsing and not v.arcs[1].glow:IsShown() and near(v.arcs[1].texture.tint[4],.38))
 step(4);assert(v.timer.text=="6s")
 o.timer=false;s:Apply();assert(s.active.shank and not v.timer:IsShown())
 o.timer=true;o.cooldown=false;s:Apply();assert(not s.active.shank)
 o.cooldown=true;s:Apply();assert(s.active.shank)
 step(7);assert(s.active.shank and r.mode=="ready" and not v.timer:IsShown() and not v.arcs[1].texture.desat and v.arcs[1].pulsing and v.arcs[1].glow:IsShown())
 cooldown[id]={isActive=true,isOnGCD=true,isEnabled=true,startTime=now,duration=1.5}
 fire("SPELL_UPDATE_COOLDOWN");assert(r.mode=="ready")
 cooldown[id]={isActive=secret,isOnGCD=false,isEnabled=true,startTime=secret,duration=secret}
 fire("SPELL_UPDATE_COOLDOWN");assert(not s.active.shank)
 cooldown[id]={isActive=true,isOnGCD=false,isEnabled=true,startTime=secret,duration=secret}
 fire("SPELL_UPDATE_COOLDOWN");assert(s.active.shank and r.mode=="cooldown" and not v.timer:IsShown())
 print("Cooldown dimming, independent text, live countdown, expiry, GCD and restricted values OK");os.exit()
end
if case=="fade" then
 local o=s.db.ghostly
 o.on=true;o.fade=true;o.fadeSeconds=3;o.timer=true
 local ref=s.native.ghostly
 local a={spellId=1329326,expirationTime=now+5}
 C_UnitAuras.GetAuraDataByIndex=function(unit,i,filter) if i==1 and unit=="player" then return a end end
 s:Apply()
 assert(ref.bar.durationText.alpha==1 and ref.view.arcs[1].texture.alpha==1)
 step(3);assert(near(ref.view.arcs[1].texture.alpha,2/3))
 assert(near(ref.view.arcs[1].glow.alpha,s:GlowAlpha(o.pulse,2/3,now)))
 o.fade=false;s:Apply();assert(ref.view.arcs[1].texture.alpha==1)
 assert(near(ref.view.arcs[1].glow.alpha,s:GlowAlpha(o.pulse,1,now)))
 o.timer=false;s:Apply();assert(ref.bar.durationText.alpha==0)
 a.expirationTime=secret;fire("UNIT_AURA","player");assert(ref.view.arcs[1].texture.alpha==1)
 -- A readable fallback uses exactly the same timer/fade behavior, not a native slot.
 s.native.ghostly=nil;o.fade=true;o.timer=true;a.expirationTime=now+4
 fire("UNIT_AURA","player");local v=s.byKey.ghostly.view
 assert(s.active.ghostly and v.timer.text=="4s")
 step(2);assert(v.timer.text=="2s" and near(v.arcs[1].texture.alpha,2/3))
 assert(near(v.arcs[1].glow.alpha,s:GlowAlpha(o.pulse,2/3,now)))
 step(3);assert(not s.active.ghostly and not v.frame:IsShown() and not v.arcs[1].glow:IsShown())
 print("Native and readable fallback duration toggle, fade and secret expiry OK");os.exit()
end
if case=="resource" then
 s.db.combo.emptyOutOfCombat=true
 local o=s.db.combo
 assert(o.on and not o.energyOn and o.hints and o.followRing)
 c("combo")
 click(ui.energyOn);assert(o.energyOn);click(ui.energyOn);assert(not o.energyOn)
 click(ui.comboHints);assert(not o.hints);click(ui.comboHints);assert(o.hints)
 click(ui.finisherToggle.rupture);assert(o.finishers.rupture.on)
 ui.finisherCP.rupture:SetValue(4);assert(o.finishers.rupture.cp==4)
 click(ui.finisherToggle.rupture);assert(not o.finishers.rupture.on)
 click(ui.comboLock);assert(not o.locked and s.demo=="enabled")
 click(ui.orientations.Top);assert(o.orientation=="Top" and o.y==s.db.ring.radius)
 click(ui.orientations.Bottom);assert(o.orientation=="Bottom" and o.y==-s.db.ring.radius)
 click(ui.comboLock);assert(o.locked);c("stop")
 local maxEnergy=100
 UnitPowerMax=function(unit,p) assert(unit=="player" and p==3);return maxEnergy end
 o.followRing=false;o.orientation="Bottom";o.radius=150;o.energyOn=false;o.energyText=true;o.hints=true
 o.finishers={snd_ready={on=true,cp=3},eviscerate={on=true,cp=5},rupture={on=false,cp=5},
    deathmark_ready={on=false,cp=5},expose_armor={on=false,cp=5},kidney_shot={on=false,cp=5}}
 target=true;cp=3;energy=65;powerCost=35;s:Apply()
 assert(s.comboCount==3 and s.comboHintKey=="snd_ready" and s.comboHintTexture:IsShown())
 assert(s.comboHintTexture.source:match("glyph_snd.tga$"))
 assert(not s.comboEnergySegments[1].track:IsShown() and not s.comboEnergyLabel:IsShown())
 o.energyOn=true;s:Apply()
 assert(s.comboEnergy==65 and s.comboEnergyMax==100 and s.comboEnergyLabel.text=="65/100")
 assert(s.comboEnergyLabel:IsShown() and s.comboEnergySegments[1].track:IsShown())
 assert(s.comboEnergySegments[20].fill:IsShown() and near(s.comboEnergySegments[20].fill.alpha,1))
 assert(s.comboEnergySegments[21].fill:IsShown() and near(s.comboEnergySegments[21].fill.alpha,.8))
 assert(not s.comboEnergySegments[22].fill:IsShown())
 cp=5;energy=80;fire("UNIT_POWER_UPDATE","player")
 assert(s.comboHintKey=="eviscerate" and s.comboHintTexture.source:match("glyph_eviscerate.tga$"))
 energy=20;fire("UNIT_POWER_FREQUENT","player")
 assert(not s.comboHintKey and not s.comboHintTexture:IsShown())
 energy=80;cp=secret;fire("UNIT_POWER_UPDATE","player")
 assert(s.comboFrame:IsShown() and s.comboEnergy==80 and s.comboCount==nil and not s.comboTextures[1]:IsShown() and not s.comboHintKey)
 cp=5;energy=secret;fire("UNIT_POWER_UPDATE","player")
 assert(s.comboCount==5 and not s.comboEnergyLabel:IsShown() and not s.comboEnergySegments[1].track:IsShown() and not s.comboHintKey)
 energy=80;maxEnergy=secret;fire("UNIT_MAXPOWER","player")
 assert(s.comboCount==5 and not s.comboEnergyLabel:IsShown() and s.comboHintKey=="eviscerate")
 maxEnergy=110;fire("UNIT_MAXPOWER","player");assert(s.comboEnergyMax==110 and s.comboEnergyLabel.text=="80/110")
 powerCost=secret;fire("UNIT_POWER_UPDATE","player");assert(not s.comboHintKey)
 powerCost=35;local getCost=C_Spell.GetSpellPowerCost;C_Spell.GetSpellPowerCost=nil;fire("UNIT_POWER_UPDATE","player");assert(not s.comboHintKey)
 C_Spell.GetSpellPowerCost=getCost
 local id=s.ids.eviscerate
 o.finishers.snd_ready.on=false;ccReady[id]=false;fire("SPELL_UPDATE_USABLE");assert(not s.comboHintKey)
 ccReady[id]=true;cooldown[id]=true;fire("SPELL_UPDATE_COOLDOWN");assert(not s.comboHintKey)
 cooldown[id]=false;C_Spell.IsSpellInRange=function()return secret end;fire("SPELL_UPDATE_USABLE");assert(not s.comboHintKey)
 C_Spell.IsSpellInRange=function()return false end;fire("SPELL_UPDATE_USABLE");assert(not s.comboHintKey)
 C_Spell.IsSpellInRange=function()return true end;fire("SPELL_UPDATE_USABLE");assert(s.comboHintKey=="eviscerate")
 target=false;fire("PLAYER_TARGET_CHANGED");assert(not s.comboHintKey)
 target=true;o.finishers.eviscerate.cp=4;cp=3;s:Apply();assert(not s.comboHintKey)
 cp=4;fire("COMBO_TARGET_CHANGED");assert(s.comboCount==4 and s.comboHintKey=="eviscerate")
 local comboAPI=GetComboPoints;GetComboPoints=function() return secret end;fire("COMBO_TARGET_CHANGED");assert(not s.comboCount and not s.comboHintKey)
 GetComboPoints=nil;fire("COMBO_TARGET_CHANGED");assert(s.comboCount==4 and s.comboHintKey=="eviscerate")
 GetComboPoints=comboAPI
 o.hints=false;s:Apply();assert(not s.comboHintKey and not s.comboHintTexture:IsShown())
 o.hints=true;maxEnergy=100;o.energyText=false;s:Apply();assert(not s.comboEnergyLabel:IsShown() and s.comboEnergySegments[1].track:IsShown())
 -- Distinct concave arc geometry and unchanged art for each orientation.
 local function coords(t) return t.position[4],t.position[5] end
 for _,side in ipairs({"Bottom","Top","Left","Right"}) do
    o.orientation=side;s:Apply()
    local x1,y1=coords(s.comboTextures[1]);local x3,y3=coords(s.comboTextures[3]);local x5,y5=coords(s.comboTextures[5])
    assert(near(x3,0) and near(y3,0))
    if side=="Bottom" then assert(x1<x3 and x5>x3 and y1>y3 and y5>y3)
    elseif side=="Top" then assert(x1<x3 and x5>x3 and y1<y3 and y5<y3)
    elseif side=="Left" then assert(y1>y3 and y5<y3 and x1>x3 and x5>x3)
    else assert(y1>y3 and y5<y3 and x1<x3 and x5<x3) end
    assert(s.comboTextures[1].source:match("combo_on.tga$"))
    assert(s.comboTextures[5].source:match("combo_off.tga$"))
 end
 -- Optional linkage uses the identical shared center/radius, then a drag
 -- deliberately detaches and retains a manually chosen location.
 s.db.ring={x=10,y=20,radius=140};o.followRing=true
 local expected={Bottom={10,-120},Top={10,160},Left={-130,20},Right={150,20}}
 for side,e in pairs(expected) do
    o.orientation=side;s:Apply();assert(o.radius==140 and o.x==e[1] and o.y==e[2])
 end
 s.db.ring.radius=165;o.orientation="Bottom";s:Apply();assert(o.radius==165 and o.x==10 and o.y==-145)
 c("combo");o.locked=false;s:Test("enabled");s:Apply();assert(s.comboCount==5 and s.comboFrame.mouse)
 s.comboFrame.scripts.OnDragStart(s.comboFrame);assert(s.comboDragging)
 s.comboFrame.cx,s.comboFrame.cy=683+77,384-88
 s.comboFrame.scripts.OnDragStop(s.comboFrame);assert(not o.followRing and o.x==77 and o.y==-88 and o.radius==165)
 o.on=false;s:Apply();assert(not s.comboFrame:IsShown())
 print("Resource arc: four orientations, shared-ring following/detach, energy, threshold hints, unknowns, preview OK");os.exit()
end

if case=="combo" then
 assert(s.panel.width==960 and s.panel.height==720)
 local f=s.comboFrame
 assert(not f:IsShown() and s.comboCount==nil)
 s.db.combo.emptyOutOfCombat=true;s:Apply()
 assert(f:IsShown() and s.comboCount==0 and not f.mouse)
 for i=1,5 do assert(s.comboTextures[i].source:match("combo_off.tga$") and not s.comboGlows[i]:IsShown()) end
 target=true;cp=3;fire("UNIT_POWER_UPDATE","player")
 assert(s.comboCount==3 and not s.comboPulsing)
 for i,t in ipairs(s.comboTextures) do
    assert(t.source:match(i<=3 and "combo_on.tga$" or "combo_off.tga$"))
    assert(s.comboGlows[i]:IsShown()==(i<=3) and s.comboGlows[i].blend=="ADD")
 end
 cp=5;fire("UNIT_POWER_UPDATE","player");assert(s.comboPulsing)
 local base=s.comboTextures[1];local glow=s.comboGlows[1];local strength=glow.alpha
 local w,h=base.width,base.height
 assert(glow.source:match("combo_on_glow.tga$") and glow.width==w and glow.height==h)
 step(.2);assert(not near(glow.alpha,strength) and base.width==w and base.height==h and base.alpha==1)
 assert(not f.animationGroups and not base.animationGroups)
 s.db.combo.glow="off";s:Apply();assert(not glow:IsShown() and base:IsShown() and not s.comboPulsing)
 s.db.combo.glow="auto";s:Apply();assert(glow:IsShown() and s.comboPulsing)
 cp=secret;fire("UNIT_POWER_UPDATE","player");assert(not f:IsShown() and not s.comboPulsing)
 cp=2;fire("UNIT_POWER_UPDATE","player");assert(f:IsShown() and s.comboCount==2)
 c("combo");click(ui.comboLock);assert(s.demo=="enabled" and f.mouse and s.comboCount==5)
 f.scripts.OnDragStart(f);assert(s.comboDragging)
 f.cx,f.cy=683+88,384-96
 f.scripts.OnDragStop(f);assert(s.db.combo.x==88 and s.db.combo.y==-96)
 f.scripts.OnMouseWheel(f,1);assert(s.db.combo.size==85)
 click(ui.canvas);assert(s.panel.width==460 and s.panel.height==288 and s.demo=="enabled")
 click(ui.canvasExpand);assert(s.panel.width==960 and s.panel.height==720 and s.demo=="enabled")
 click(ui.comboLock);assert(s.db.combo.locked and not f.mouse)
 click(ui.comboOn);assert(not s.db.combo.on and not f:IsShown())
 click(ui.comboOn);assert(s.db.combo.on and f:IsShown())
 c("stop");assert(s.comboCount==2 and f:IsShown())
 assert(s.comboTextures[1].source:match("resource.*combo_on.tga$") and not s.db.theme)
 stealth=true;fire("UPDATE_STEALTH");s.db.combo.combatOnly=true;s:Apply();assert(f:IsShown() and s.comboPremedStatus=="ready")
 s.db.combo.premedOutside=false;s:Apply();assert(not f:IsShown())
 combat=true;fire("PLAYER_REGEN_DISABLED");assert(f:IsShown())
 combat=false;fire("PLAYER_REGEN_ENABLED");assert(not f:IsShown())
 print("Combo 0–5, pulse, unreadable data, test/drag/wheel, Canvas, combat gating and themes OK");os.exit()
end
if case=="rotation_removed" then
 assert(s.db.rotation==nil and FifthPointPrefs.rotation==nil and s.RotationSettings==nil and s.UpdateRotation==nil)
 assert(s.db.combo.hints and s.db.combo.finishers.eviscerate.cp==4 and s.db.combo.x==44 and s.db.combo.y==-190)
 assert(s.db.cdm.mode=="Hybrid" and s.db.poison.on)
 c("combo");assert(s.panel:IsShown() and #ui.tabs==9 and #ui.pages==9 and visible(ui.pages[4]))
 target=true;combat=true;cp=3;fire("PLAYER_REGEN_DISABLED")
 assert(s.rotationFrame==nil)
 cp=secret;fire("UNIT_POWER_UPDATE","player");assert(s.rotationFrame==nil)
 combat=false;fire("PLAYER_REGEN_ENABLED")
 c("status");c("audit");assert(s.rotationFrame==nil)
 print("Legacy rotation removed, independent settings and live combat entry preserved");os.exit()
end
if case=="newprocs" then
 local po=s.db.poised;po.on=true;po.timer=true
 assert(s.native.poised.button.custom.includeSpellIDs[1328826] and not s.native.poised.button.custom.includeSpellIDs[1328825])
 assert(s.native.venom.button.custom.includeSpellIDs[1310703] and s.native.boot_knife.button.custom.includeSpellIDs[1329285])
 local d=s.db.deathmark;d.on=true;d.timer=true;target=true
 local mark={spellId=1325758,expirationTime=now+6}
 C_UnitAuras.GetAuraDataByIndex=function(unit,i,filter)
    if unit=="target" and i==1 and filter=="HARMFUL|PLAYER" then return mark end
 end
 fire("UNIT_AURA","target");assert(s.active.deathmark and s.byKey.deathmark.view.timer.text=="6s")
 target=false;fire("PLAYER_TARGET_CHANGED");assert(not s.active.deathmark)
 target=true;cp=2;fire("PLAYER_TARGET_CHANGED")
 assert(s.comboPremedStatus=="ready" and s.comboPremedEdges[1]:IsShown() and near(s.comboPremedEdges[1].tint[3],.96))
 -- Even at zero points before combat in stealth, all five glow.
 stealth=true;fire("UPDATE_STEALTH");cp=0;fire("UNIT_POWER_UPDATE","player")
 for i=1,5 do assert(s.comboPremedHalos[i]:IsShown() and s.comboTextures[i].source:match("combo_off.tga$")) end
 local halo=s.comboPremedHalos[1];local initial=halo.alpha;step(.2);assert(not near(halo.alpha,initial))
 s.db.combo.premedPulse=false;s.db.combo.premedIntensity=50;s:Apply();assert(near(halo.alpha,.45))
 step(.3);assert(near(halo.alpha,.45))
 s.db.combo.premedPulse=true;s.db.combo.premedIntensity=100;s:Apply()
 cooldown[14183]={isActive=true,isOnGCD=false,isEnabled=true,startTime=now,duration=120}
 fire("SPELL_UPDATE_COOLDOWN");assert(s.comboPremedStatus=="unavailable" and near(s.comboPremedEdges[1].tint[1],.52) and not halo:IsShown())
 assert(s.comboPremedTimer:IsShown() and s.comboPremedTimer.text:match("2:00"))
 step(1);assert(s.comboPremedTimer.text:match("1:59"))
 s.db.combo.premedTimer=false;s:Apply();assert(not s.comboPremedTimer:IsShown())
 s.db.combo.premedTimer=true;s:Apply();assert(s.comboPremedTimer:IsShown())
 step(119.1);assert(s.comboPremedStatus=="ready" and halo:IsShown() and not s.comboPremedTimer:IsShown())
 -- No invented countdown on a secret duration.
 cooldown[14183]={isActive=true,isOnGCD=false,isEnabled=true,startTime=secret,duration=secret}
 fire("SPELL_UPDATE_COOLDOWN");assert(s.comboPremedStatus=="unavailable" and not s.comboPremedTimer:IsShown() and not halo:IsShown())

 cooldown[14183]=false;ccReady[14183]=secret;fire("SPELL_UPDATE_USABLE");assert(s.comboPremedStatus=="unavailable")
 ccReady[14183]=true;fire("SPELL_UPDATE_USABLE");assert(s.comboPremedStatus=="ready")
 target=false;fire("PLAYER_TARGET_CHANGED");assert(s.comboPremedStatus=="unavailable")
 known[14183]=false;fire("SPELLS_CHANGED");step(.1);assert(not s.comboPremedStatus and not s.comboPremedEdges[1]:IsShown())
 known[14183]=true;fire("SPELLS_CHANGED");step(.1);target=true;fire("PLAYER_TARGET_CHANGED");assert(s.comboPremedStatus=="ready")
 s.db.combo.premed=false;s:Apply();assert(not s.comboPremedEdges[1]:IsShown() and not s.comboPremedHalos[1]:IsShown() and not s.comboPremedTimer:IsShown())
 print("Real buff IDs, own target debuff, and resource Premeditation readiness OK");os.exit()
end
if case=="premedstealth" then
 assert(s.db.stealth_active.on and not s.db.stealth_active.combatOnly)
 assert(not s.active.stealth_active)
 stealth=true;fire("UPDATE_STEALTH");assert(s.active.stealth_active)
 combat=true;fire("PLAYER_REGEN_DISABLED");assert(s.active.stealth_active)
 stealth=false;fire("UPDATE_STEALTH");assert(not s.active.stealth_active)
 stealth=true;fire("UNIT_AURA","player");assert(s.active.stealth_active)
 combat=false;fire("PLAYER_REGEN_ENABLED")
 target=true;cp=0;fire("PLAYER_TARGET_CHANGED")
 -- Cast first, then confirmed power gain.
 fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",14183)
 cp=2;fire("UNIT_POWER_UPDATE","player")
 assert(s.comboPurple[1] and s.comboPurple[2] and s.comboTextures[1].source:match("combo_purple.tga$") and not s.comboPurple[3])
 fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",1752)
 cp=3;fire("UNIT_POWER_UPDATE","player");assert(s.comboPurple[1] and not s.comboPurple[3])
 cp=0;fire("UNIT_POWER_UPDATE","player");assert(not s.comboPurple[1])
 -- Power before cast and cap at five.
 cp=4;fire("UNIT_POWER_UPDATE","player");step(1)
 cp=5;fire("UNIT_POWER_UPDATE","player")
 fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",14183)
 assert(s.comboPurple[5] and not s.comboPurple[4])
 fire("PLAYER_TARGET_CHANGED");assert(not s.comboPurple[5])
 cp=secret;fire("UNIT_POWER_UPDATE","player");assert(not s.comboCount and not s.comboPurple[5])
 cp=0;fire("UNIT_POWER_UPDATE","player")
 fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",14183);step(.7)
 cp=2;fire("UNIT_POWER_UPDATE","player");assert(not s.comboPurple[1])
 -- Preview even if the live checkbox is disabled. Rotation UVs point to center.
 s.db.combo.premedTimer=false;c("timers")
 click(ui.premedTimerTest);assert(s.comboPremedTimer:IsShown() and s.comboCount==2 and s.comboPurple[1])
 ui.premedTextSize:SetValue(28);assert(s.comboPremedTimer.fontSize==28)
 step(2);assert(s.comboPremedTimer.text=="1:28")
 click(ui.canvas);assert(s.previewPremedTimer and s.comboPremedTimer:IsShown())
 click(ui.canvasExpand);click(ui.premedTimerTest);assert(not s.previewPremedTimer)
 c("stop")
 s.db.combo.followRing=false
 for _,side in ipairs({"Top","Bottom","Left","Right"}) do
  s.db.combo.orientation=side;s:Apply()
  local t=s.comboTextures[3];local uv=t.uv
  -- Point down in source space must map toward HUD center in screen space.
  local dx=(uv[6]-uv[2]+uv[8]-uv[4])/2
  local dy=(uv[2]-uv[4]+uv[6]-uv[8])/2
  if side=="Top" then assert(near(dx,0) and dy<-.99)
  elseif side=="Bottom" then assert(near(dx,0) and dy>.99)
  elseif side=="Left" then assert(dx>.99 and near(dy,0))
  else assert(dx<-.99 and near(dy,0)) end
 end
 print("Stealth event, Premeditation confirmed gains and capped/reordered events, timer preview and radial orientation OK");os.exit()
end
if case=="minimap" or case=="minimap_nocursor" then
 local b=assert(s.minimap)
 assert(b.parent==Minimap and b:IsShown() and b.mouse)
 assert(b.position[2]==Minimap and b.position[3]=="CENTER")
 if case=="minimap" then
    assert(near(b.position[4],0) and near(b.position[5],75))
 else
    assert(S.db.minimap.angle==225 and not b.scripts.OnDragStart)
 end
 click(b);assert(not s.panel:IsShown())
 click(b);assert(s.panel:IsShown())
 c("test all");assert(s.demo=="all")
 click(b);assert(not s.panel:IsShown() and not s.demo)
 if case=="minimap" then
    b.scripts.OnDragStart(b)
    cursorX,cursorY=1325,680;step(.1)
    assert(near(S.db.minimap.angle,0) and near(b.position[4],75) and near(b.position[5],0))
    cursorX,cursorY=1250,605;b.scripts.OnDragStop(b)
    assert(near(S.db.minimap.angle,270) and near(b.position[5],-75) and not b.scripts.OnUpdate)
    b.scripts.OnDragStart(b);assert(b.scripts.OnUpdate)
 end
 combat=true;fire("PLAYER_REGEN_DISABLED");step(.1)
 assert(not b.scripts.OnUpdate)
 click(b);assert(not s.panel:IsShown() and not s.demo)
 combat=false;fire("PLAYER_REGEN_ENABLED")
 assert(s.minimap==b)
 click(b);assert(s.panel:IsShown())
 print("Minimap shortcut, optional drag, saved angle and combat guard OK");os.exit()
end
if case=="locale_de_start" then
    assert(s.db.language=="deDE" and ui.language.text=="Sprache: Deutsch")
    assert(ui.tabs[3].title:GetFont():find("NotoSans",1,true))
    assert(ui.language:GetNormalFontObject():GetFont():find("NotoSans",1,true))
    local tip=s.minimapTooltip
    assert(tip and not tip:IsShown())
    s.minimap.scripts.OnEnter(s.minimap);assert(tip:IsShown())
    local count=0
    for _,fs in ipairs(frames) do
        if fs.parent==tip and fs.kind=="FontString" then
            assert(fs:GetFont():find("NotoSans",1,true));count=count+1
        end
    end
    assert(count==3)
    s.minimap.scripts.OnLeave(s.minimap)
    c("en");assert(s.db.language=="enUS" and ui.language.text=="Language: English")
    print("Persisted German startup, own tooltip and English restoration OK");os.exit()
end
if case=="locale_de" then
    local function bundled(fs) return fs:GetFont():find("NotoSans",1,true)~=nil end
    assert(s.db.language=="enUS")
    click(ui.tabs[3]);click(ui.language)
    assert(s.db.language=="csCZ" and ui.language.text=="Jazyk: Čeština")
    click(ui.language);assert(s.db.language=="deDE" and ui.language.text=="Sprache: Deutsch")
    local expected={"Auren","Grafiken","Optionen","Combo-HUD","Timer","Cooldowns","Profile","Energie-Halo","Gift"}
    assert(#ui.tabs==#expected)
    for i,b in ipairs(ui.tabs) do assert(b.title.text:find(expected[i],1,true) and bundled(b.title) and b.title:GetStringWidth()>0,i) end
    for _,key in ipairs({"comboOn","comboPulse","comboCombat","energyOn","energyText","comboFollow","premed","premedPulse","premedTimer","premedOutside","premedGained","comboHints","haloOn","haloNumber","haloStealth","poisonEnable","poisonLabels","poisonPulse"}) do
       local fs=ui[key] and ui[key].title
       assert(fs and fs.text and fs.text~="" and bundled(fs),key)
    end
    assert(s:L("Ghostly Strike (ready)")=="Ghostly Strike (bereit)")
    assert(s:L("[ICON] Ambush glyph")=="[SYMBOL] Ambush • Symbol")
    assert(s:L("3 matches")=="3 Treffer" and s:L("5 checked spells")=="5 aktivierte Zauber")
    assert(s:SearchText("GRÖẞE")==s:SearchText("Groesse") and s:SearchText("Größe")==s:SearchText("Grosse"))
    assert(s:SearchText("ÜBERSICHT")==s:SearchText("Uebersicht"))
    assert(s:L("CP shape: Diamond")=="CP-Form: Diamant")
    click(ui.tabs[1]);click(ui.spells.ghostly)
    assert(ui.name.text=="Ghostly Strike" and ui.desc.text:find("Der nächste Ambush",1,true))
    click(ui.tabs[2]);ui.artSearch:SetText("SYMBOL");click(ui.artFilters.icon)
    assert(ui.cells[1].item and ui.cells[1].title.text:find("[SYMBOL]",1,true))
    ui.artSearch:SetText("");click(ui.artFilters.all)
    click(ui.tabs[5]);click(ui.timerTest)
    assert(s.preview.caption.text:find("TIMER-VORSCHAU",1,true) and bundled(s.preview.caption) and not bundled(ui.spellTimerSample))
    click(ui.timerTest)
    s:ReadSettings();assert(s.db.language=="deDE")
    c("en");assert(s.db.language=="enUS" and not bundled(ui.tabs[3].title))
    c("cz");assert(s.db.language=="csCZ")
    c("de");assert(s.db.language=="deDE")
    click(ui.languageHeader);assert(s.db.language=="enUS")
    c("de");combat=true;fire("PLAYER_REGEN_DISABLED");c("en");assert(s.db.language=="deDE")
    combat=false;fire("PLAYER_REGEN_ENABLED")
    print("German full UI, persisted EN/CZ/DE cycle, direct commands, umlaut search, glyph metrics, previews, timers and combat guard OK");os.exit()
end
if case=="locale_cz_start" then
    assert(s.db.language=="csCZ" and ui.language.text=="Jazyk: Čeština")
    assert(ui.tabs[3].title:GetFont():find("NotoSans",1,true))
    assert(ui.language:GetNormalFontObject():GetFont():find("NotoSans",1,true))
    local tip=s.minimapTooltip
    assert(tip and not tip:IsShown())
    s.minimap.scripts.OnEnter(s.minimap);assert(tip:IsShown())
    local count=0
    for _,fs in ipairs(frames) do
        if fs.parent==tip and fs.kind=="FontString" then
            assert(fs:GetFont():find("NotoSans",1,true));count=count+1
        end
    end
    assert(count==3)
    s.minimap.scripts.OnLeave(s.minimap);assert(not tip:IsShown())
    print("Persisted Czech font at startup, own minimap tooltip, restored button state OK");os.exit()
end
if case=="locale_cz" then
    local function bundled(fs) return fs:GetFont():find("NotoSans",1,true)~=nil end
    local function buttonFontState(b,expected)
        for _,state in ipairs({"Normal","Highlight","Disabled"}) do
            local base=b["Get"..state.."FontObject"](b)
            assert(bundled(base)==expected,state)
            assert(buttonOriginal[state]:GetFont()==originalFont)
        end
    end
    assert(not bundled(ui.tabs[3].title) and not bundled(ui.artSearch))
    buttonFontState(ui.language,false)
    assert(s.db.language=="enUS" and ui.language.text=="Language: English")
    local o=s.db.ghostly
    local x,y=o.x,o.y
    click(ui.tabs[3]);click(ui.language)
    assert(s.db.language=="csCZ" and ui.language.text=="Jazyk: Čeština")
    assert(bundled(ui.tabs[3].title) and bundled(ui.name) and bundled(ui.artSearch) and bundled(ui.profileCode))
    for _,button in ipairs({ui.language,ui.languageHeader,ui.test,ui.poisonPreview,ui.timerTest,ui.guideSnap}) do buttonFontState(button,true) end
    for _,fs in ipairs(frames) do
        if fs.kind=="FontString" and type(fs.text)=="string" and fs.text:find("[\128-\255]") and (fs.text:find("ě",1,true) or fs.text:find("š",1,true) or fs.text:find("č",1,true) or fs.text:find("ř",1,true) or fs.text:find("ž",1,true) or fs.text:find("á",1,true) or fs.text:find("ů",1,true) or fs.text:find("í",1,true)) then
            assert(bundled(fs),"Czech widget font: "..fs.text)
        end
    end
    assert(ui.languageHeader.text=="Jazyk: Čeština" and ui.tabs[3].title.text:find("Nastavení",1,true))
    assert(ui.canvas.text=="Plátno" and ui.test.text=="Spustit test")
    -- Check every reported tab and fixed label, including ASCII Czech labels;
    -- prior tests checked only tab 3 and missed these.
    local expected={"Aury","Grafika","Nastavení","Combo HUD","Časovače","Cooldowny","Profily","Halo energie","Jed","Rotace"}
    for i,b in ipairs(ui.tabs) do
        assert(b.title.text:find(expected[i],1,true),"tab "..i..": "..b.title.text)
        assert(b.title:GetStringWidth()>0 and b.title.height==18 and b.title.width>0 and bundled(b.title))
    end
    click(ui.tabs[4])
    assert(ui.orientations.Bottom.title.text=="Dole")
    for _,key in ipairs({"comboOn","comboPulse","comboCombat","energyOn","energyText","comboFollow","premed","premedPulse","premedTimer","premedOutside","premedGained","comboHints"}) do
        local fs=ui[key].title
        assert(fs and fs.text and fs.text~="" and fs:GetStringWidth()>0 and fs.height==20 and fs.width>0 and bundled(fs),key)
    end
    click(ui.tabs[2])
    -- Simulate a client that lies about SetFont succeeding and a rasterizer
    -- giving zero metrics for the primary font even with correct readback.
    c("en")
    ui.tabs[2].title.fakeFontSuccess=true
    ui.tabs[4].title.zeroPrimaryMetrics=true
    ui.tabs[9].title.rejectCzechFont=true
    c("cz")
    assert(ui.tabs[2].title:GetFont():find("NotoSansDisplay",1,true))
    assert(ui.tabs[4].title:GetFont():find("NotoSansDisplay",1,true))
    assert(ui.tabs[9].title.text:find("Jed",1,true) and ui.tabs[9].title:GetStringWidth()>0)
    ui.tabs[2].title.fakeFontSuccess=nil;ui.tabs[4].title.zeroPrimaryMetrics=nil;ui.tabs[9].title.rejectCzechFont=nil
    c("en");c("cz")

    click(ui.tabs[1]);click(ui.spells.ghostly)
    assert(ui.name.text=="Ghostly Strike" and ui.desc.text:find("Další Ambush",1,true))
    assert(ui.timerSettings.text=="Nastavit čas")
    click(ui.openerButtons.signature_ghostly_garrote)
    assert(ui.texture.text=="Ghostly + Garrote aura" and o.art=="signature_ghostly_garrote" and o.x==x and o.y==y)
    click(ui.tabs[2]);ui.artSearch:SetText("IKONA");click(ui.artFilters.icon)
    assert(ui.cells[1].item and ui.cells[1].title.text:find("[IKONA]",1,true))
    ui.artSearch:SetText("");click(ui.artFilters.all)
    click(ui.tabs[5]);assert(ui.timerTest.text=="Náhled času kouzla" and ui.spellTimerFont.text=="Písmo: Herní")
    click(ui.timerTest);assert(s.preview.caption.text:find("UKÁZKA ČASOVAČE",1,true) and bundled(s.preview.caption))
    assert(not bundled(ui.spellTimerSample))
    click(ui.timerTest);click(ui.canvas)
    assert(ui.guideSnap.text=="Přichytit: Vyp" and ui.guidePlaces.Bottom.text=="Dole")
    click(ui.guideSnap);assert(s.db.canvasGuide.snap=="Grid" and ui.guideSnap.text=="Přichytit: Mřížka")
    click(ui.canvasExpand);click(ui.tabs[4]);assert(ui.comboGlow.text=="Záře: Barva kouzla")
    assert(s:L("Ghostly Strike (ready)")=="Ghostly Strike (připraveno)" and s:SearchText("ČEŠTINA")=="cestina")
    s:ReadSettings();assert(s.db.language=="csCZ" and s.db.canvasGuide.snap=="Grid")
    c("en");assert(s.db.language=="enUS" and ui.canvas.text=="Canvas" and ui.language.text=="Language: English")
    assert(not bundled(ui.tabs[3].title) and not bundled(ui.artSearch) and not bundled(s.preview.caption))
    buttonFontState(ui.language,false)
    c("cz");assert(s.db.language=="csCZ" and ui.canvas.text=="Plátno" and ui.tabs[3].title.text:find("Nastavení",1,true))
    assert(bundled(ui.tabs[3].title));buttonFontState(ui.language,true)
    c("stop");combat=true;fire("PLAYER_REGEN_DISABLED");c("en");assert(s.db.language=="csCZ")
    combat=false;fire("PLAYER_REGEN_ENABLED")
    print("Czech/English toggle, localized static/dynamic labels and previews, accent-insensitive search, persisted locale, combat guard and unchanged spell IDs OK");os.exit()
end
if case=="ghostlycombo" then
    local o=s.db.ghostly
    assert(not ui.openerOptions:IsShown())
    click(ui.spells.ghostly);assert(ui.openerOptions:IsShown())
    s.db.ambush.on=true;s.db.garrote.on=true
    click(ui.openerButtons.signature_ghostly_garrote)
    assert(o.on and o.art=="signature_ghostly_garrote" and not s.db.ambush.on and not s.db.garrote.on)
    assert(s.native.ghostly.button.custom.includeSpellIDs[1329326])
    assert(s.native.ghostly.view.arcs[1].texture.source:match("signature_ghostly_garrote_side.tga$"))
    assert(s.native.ghostly.renderEnabled and not s.active.ambush and not s.active.garrote)
    c("test ghostly")
    local v=s.preview
    assert(v.arcs[1].texture.source:match("signature_ghostly_garrote_side.tga$") and v.arcs[2].texture:IsShown())
    c("unlock ghostly")
    click(ui.shapes.Top)
    assert(v.arcs[1].texture.source:match("signature_ghostly_garrote_top.tga$") and not v.arcs[2].texture:IsShown())
    click(ui.openerButtons.glyph_ghostly_ambush)
    assert(v.arcs[1].texture.source:match("glyph_ghostly_ambush.tga$") and near(v.frame.width,v.frame.height))
    click(ui.openerButtons.signature_ghostly_ambush)
    assert(v.arcs[1].texture.source:match("signature_ghostly_ambush_top.tga$"))
    click(ui.tabs[2]);ui.artSearch:SetText("Ghostly +");click(ui.artFilters.aura)
    assert(ui.cells[1].item and ui.cells[2].item and not ui.cells[3]:IsShown())
    click(ui.artFilters.icon)
    assert(ui.cells[1].item and ui.cells[2].item and not ui.cells[3]:IsShown())
    assert(not s:ArtAllowed(s.byKey.gouge,"glyph_ghostly_garrote"))
    c("stop");target=true;combat=true;fire("PLAYER_REGEN_DISABLED")
    fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",14278)
    assert(not s.active.ambush and not s.active.garrote)
    fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",703)
    assert(not s.ghostUntil and not s.active.ambush and not s.active.garrote)
    combat=false;fire("PLAYER_REGEN_ENABLED")
    s:ReadSettings()
    assert(s.db.ghostly.art=="signature_ghostly_ambush" and not s.db.ambush.on and not s.db.garrote.on)
    print("Ghostly opener variants, actual native buff filter, duplicate suppression, aura/icon filters and saved settings OK");os.exit()
end
if case=="canvasguides" then
    local guide=s.db.canvasGuide
    assert(guide.grid and guide.circle and guide.cross and guide.snap=="Off")
    assert(not s.guideFrame or not s.guideFrame:IsShown())
    local prevX,prevY=s:Position(s.byKey.riposte,s.db.riposte)
    click(ui.canvas)
    assert(s.canvasActive and s.demo=="enabled" and s.guideFrame:IsShown() and not s.guideFrame.mouse)
    assert(#s.guideRing==120 and #s.guideCross==4 and #s.guideGrid>20)
    ui.guideRadius:SetValue(220);ui.guideX:SetValue(30);ui.guideY:SetValue(-20)
    local gx,gy=s:GuideCenter();assert(gx==30 and gy==-20)
    local x,y=s:Position(s.byKey.riposte,s.db.riposte)
    assert(x==prevX and y==prevY and s.db.ring.radius==150)
    assert(near(s.guideRing[1].position[4],250) and near(s.guideRing[1].position[5],-20))
    click(ui.guidePlaces.Bottom);assert(s.db.riposte.ring) -- locked
    click(ui.canvasAll)
    click(ui.guidePlaces.Bottom);assert(s.db.riposte.x==30 and s.db.riposte.y==-240 and not s.db.riposte.ring)
    click(ui.guidePlaces.Center);assert(s.db.riposte.x==30 and s.db.riposte.y==-20)
    local v=s.previews.riposte
    local h=v.arcs[1].handle
    click(ui.guideSnap);assert(guide.snap=="Grid")
    h.scripts.OnDragStart(h);v.frame.cx,v.frame.cy=683+77,384+19;h.scripts.OnDragStop(h)
    assert(s.db.riposte.x==70 and s.db.riposte.y==20)
    click(ui.guideSnap);assert(guide.snap=="Ring")
    h.scripts.OnDragStart(h);v.frame.cx,v.frame.cy=683+239,384-12;h.scripts.OnDragStop(h)
    assert(s.db.riposte.x==250 and s.db.riposte.y==-20)
    h.scripts.OnDragStart(h);v.frame.cx,v.frame.cy=683+110,384+60;h.scripts.OnDragStop(h)
    assert(s.db.riposte.x==110 and s.db.riposte.y==60) -- far from ring remains free
    click(ui.guideSnap);assert(guide.snap=="Axis")
    h.scripts.OnDragStart(h);v.frame.cx,v.frame.cy=683+41,384-125;h.scripts.OnDragStop(h)
    assert(s.db.riposte.x==30 and s.db.riposte.y==-125)
    click(ui.guideCross);assert(not guide.cross and not s.guideCross[1]:IsShown())
    click(ui.guideCircle);assert(not guide.circle and not s.guideRing[1]:IsShown())
    click(ui.guideGrid);assert(not guide.grid and not s.guideFrame:IsShown())
    click(ui.guideGrid);assert(s.guideFrame:IsShown())
    click(ui.guideCircle);click(ui.guideCross)
    click(ui.guideTarget);click(ui.guidePlaces.Left)
    assert(s.db.combo.orientation=="Left" and s.db.combo.radius==220 and s.db.combo.x==-190 and s.db.combo.y==-20)
    s.comboFrame.scripts.OnDragStart();s.comboFrame.cx,s.comboFrame.cy=683+40,384-138;s.comboFrame.scripts.OnDragStop()
    assert(s.db.combo.x==30 and s.db.combo.y==-138)
    click(ui.guideTarget)
    s.db.selected="ghostly";s:Apply()
    local o=s.db.ghostly
    assert(o.shape=="Sides" and not o.locked)
    click(ui.guidePlaces.Pair)
    local w,_,d=s:Bounds(s.byKey.ghostly,o)
    assert(o.x==30 and o.y==-20 and near(d,220) and not o.ring)
    click(ui.canvasExpand);assert(not s.canvasActive and not s.guideFrame:IsShown())
    click(ui.canvas);assert(s.guideFrame:IsShown())
    click(ui.canvasTest);assert(not s.demo and not s.guideFrame:IsShown())
    click(ui.canvasTest);assert(s.demo=="enabled" and s.guideFrame:IsShown())
    combat=true;fire("PLAYER_REGEN_DISABLED")
    assert(not s.demo and not s.canvasActive and not s.guideFrame:IsShown())
    combat=false;fire("PLAYER_REGEN_ENABLED")
    -- Reload sanitization preserves guide preferences and independent layout.
    s:ReadSettings();guide=s.db.canvasGuide
    assert(guide.radius==220 and guide.x==30 and guide.y==-20 and guide.snap=="Axis")
    assert(s.db.riposte.x==30 and s.db.riposte.y==-125 and s.db.combo.x==30 and s.db.combo.y==-138)
    assert(not s.guideFrame:IsShown())
    print("Canvas grid, independent ring and center, snap modes, placement, paired art, resource HUD, settings and combat teardown OK");os.exit()
end
if case=="all" then
 local enabled,locks={},{}
 for _,r in ipairs(s.rows) do enabled[r.key]=s.db[r.key].on;locks[r.key]=s.db[r.key].locked end
 known[11305]=false;known[8696]=false;known[2983]=false
 fire("SPELLS_CHANGED");step(.1);assert(not s.ids.sprint)
 click(ui.test);local single=s.preview
 c("test all")
 assert(s.demo=="all" and single.frame.hidden and s.root.alpha==0 and ui.allTest.text=="Preview enabled")
 local views={}
 for _,r in ipairs(s.rows) do
    local v=assert(s.previews[r.key])
    assert(v.frame:IsShown() and v.caption:IsShown() and v.key==r.key)
    assert(not views[v] and s.db[r.key].on==enabled[r.key] and s.db[r.key].locked==locks[r.key])
    assert(not v.arcs[1].handle:IsShown())
    views[v]=true
 end
 assert(s.previews.riposte.frame.level>s.previews.shank.frame.level)
 click(ui.unlockAll)
 for _,r in ipairs(s.rows) do assert(not s.db[r.key].locked and s.previews[r.key].arcs[1].handle:IsShown()) end
 local g=s.previews.gouge
 local h=g.arcs[1].handle
 h.scripts.OnDragStart(h);assert(s.dragging=="gouge" and s.db.selected=="gouge")
 g.frame.cx,g.frame.cy=683+86,384-124
 h.scripts.OnDragStop(h)
 assert(s.db.gouge.x==86 and s.db.gouge.y==-124 and s.demo=="all")
 h.scripts.OnMouseWheel(h,1)
 assert(s.db.gouge.size==21 and s.db.riposte.size==50 and s.db.selected=="gouge")
 local blind=s.previews.blind.arcs[1].handle
 blind.scripts.OnMouseWheel(blind,1)
 assert(s.db.selected=="blind" and s.db.blind.size==21 and s.db.gouge.size==21)
 click(ui.spells.riposte);assert(s.demo=="all" and s.db.selected=="riposte")
 assert(s.previews.riposte.frame.level>g.frame.level)
 ui.size:SetValue(135);assert(s.db.riposte.size==135 and s.db.gouge.size==21)
 click(ui.lock);assert(s.db.riposte.locked and not s.previews.riposte.arcs[1].handle:IsShown() and h:IsShown())
 click(ui.lockAll)
 for _,r in ipairs(s.rows) do assert(s.db[r.key].locked and not s.previews[r.key].arcs[1].handle:IsShown()) end
 c("stop")
 assert(not s.demo and s.root.alpha==1)
 for _,r in ipairs(s.rows) do
    local v=s.previews[r.key]
    assert(v.frame.hidden and v.caption.hidden and v.arcs[1].handle.hidden and not v.arcs[1].pulsing and not v.arcs[1].glow:IsShown())
    assert(s.db[r.key].on==enabled[r.key])
 end
 c("test all");c("unlock all");assert(s.demo=="all")
 c("test gouge");assert(s.demo=="gouge" and single.frame:IsShown() and g.frame.hidden)
 c("test all");assert(s.demo=="all" and g.frame:IsShown() and single.frame.hidden)
 h.scripts.OnDragStart(h);assert(s.dragging=="gouge")
 g.frame.cx,g.frame.cy=683-43,384-75
 combat=true;fire("PLAYER_REGEN_DISABLED")
 assert(not s.demo and not s.dragging and s.db.gouge.x==-43 and s.db.gouge.y==-75 and s.root.alpha==1 and s.panel.hidden)
 for _,v in pairs(s.previews) do assert(v.frame.hidden and v.arcs[1].handle.hidden) end
 combat=false;fire("PLAYER_REGEN_ENABLED")
 assert(s.db.gouge.x==-43 and not s.db.gouge.on)
 c("test all");assert(s.demo=="all")
 -- Live workflow: entering Canvas must hide unchecked spells even when the
 -- explicit diagnostic just rendered the entire catalog.
 s.db.combo.on=false;s:Apply();assert(not s.comboFrame:IsShown())
 click(ui.canvas);assert(s.demo=="enabled" and s.panel.width==460 and s.panel.height==288)
 for _,r in ipairs(s.rows) do
    local v=s.previews[r.key];assert(v.frame:IsShown()==s.db[r.key].on,r.key)
    if not s.db[r.key].on then assert(not v.caption:IsShown() and not v.arcs[1].handle:IsShown(),r.key) end
 end
 assert(not s.comboFrame:IsShown())
 s.db.gouge.locked=true
 click(ui.canvasAll);assert(s.demo=="enabled" and not s.db.riposte.locked and s.db.gouge.locked)
 assert(not s.previews.gouge.arcs[1].handle:IsShown())
 click(ui.canvasExpand);assert(s.panel.width==960 and s.panel.height==720 and s.demo=="enabled")
 click(ui.spells.gouge);assert(s.demo=="enabled" and not s.previews.gouge.frame:IsShown())
 click(ui.enable);assert(s.db.gouge.on and s.previews.gouge.frame:IsShown())
 click(ui.enable);assert(not s.db.gouge.on and not s.previews.gouge.frame:IsShown())
 click(ui.tabs[4]);click(ui.comboOn);assert(s.db.combo.on and s.comboFrame:IsShown())
 click(ui.comboOn);assert(not s.db.combo.on and not s.comboFrame:IsShown())
 c("stop");assert(not s.demo)
 -- Canvas from live state starts the checked preview without a prior test.
 click(ui.canvas);assert(s.demo=="enabled")
 assert(s.previews.riposte.frame:IsShown() and not s.previews.gouge.frame:IsShown())
 click(ui.canvasTest);assert(not s.demo and s.root.alpha==1)
 click(ui.canvasTest);assert(s.demo=="enabled")
 c("");assert(not s.demo and not s.panel:IsShown())
 print("Checked-only Canvas, no disabled handles, live enable/disable, explicit catalog test, drag/resize and teardown OK");os.exit()
end
if case=="ready" then
    -- User-reported bug: choosing a hostile target is not combat.
    c("test shank");assert(s.demo=="shank");c("stop")
    click(ui.enable);assert(s.db.shank.on and s.db.shank.combatOnly)
    target=true;fire("PLAYER_TARGET_CHANGED")
    assert(not s.active.shank)
    click(ui.combat);assert(s.active.shank)
    click(ui.combat);assert(not s.active.shank)
    -- Compact readiness rows are off until enabled; independent controls.
    for _,key in ipairs({"sprint","gouge","blind","snd_ready","evasion","vanish","kick","cold","flurry","rush","prep"}) do
        c("test "..key);assert(s.demo==key and not s.db[key].on and s.db[key].size==16)
        click(ui.enable);c("stop")
        assert(not s.active[key])
    end
    target=true;combat=true;cp=0;fire("PLAYER_REGEN_DISABLED")
    assert(s.active.shank and s.active.sprint and s.active.gouge and s.active.blind)
    assert(not s.active.snd_ready)
    cp=2;fire("UNIT_POWER_UPDATE","player");assert(s.active.snd_ready)
    cp=secret;fire("UNIT_POWER_UPDATE","player");assert(not s.active.snd_ready)
    cp=2
    cooldown[11305]=true;ccReady[11286]=false
    fire("SPELL_UPDATE_COOLDOWN");assert(not s.active.sprint and not s.active.gouge and s.active.blind)
    cooldown[11305]=false;ccReady[11286]=true;fire("SPELL_UPDATE_COOLDOWN")
    assert(s.active.sprint and s.active.gouge)
    ccReady[2094]=secret;fire("SPELL_UPDATE_USABLE");assert(not s.active.blind)
    target=false;fire("PLAYER_TARGET_CHANGED")
    assert(s.active.sprint and not s.active.shank and not s.active.gouge and not s.active.snd_ready)
    target=true;combat=false;fire("PLAYER_REGEN_ENABLED")
    for _,r in ipairs(s.rows) do if r.ready or r.key=="shank" then assert(not s.active[r.key],r.key) end end
    known[11305]=false;known[8696]=false;known[2983]=false
    fire("SPELLS_CHANGED");step(.1)
    c("test sprint");c("stop");click(ui.combat);assert(not s.ids.sprint and not s.active.sprint)
    -- Native Slice and Dice active buff is independent of readiness.
    assert(s.native.snd.button.custom.includeSpellIDs[5171] and s.native.snd.button.custom.includeSpellIDs[6774])
    print("Combat-only, readiness/ranks, cooldown, resource, secret and both buff ranks OK");os.exit()
end
if case=="proc_auras" then
    local core={riposte=true,ghostly=true,remorseless=true,snd=true,boot_knife=true}
    for _,r in ipairs(s.rows) do assert(s:CanSignature(r)==(core[r.key]==true),r.key) end
    assert(s:ArtAllowed(s.byKey.ghostly,"signature_ghostly_garrote") and s:ArtAllowed(s.byKey.ghostly,"signature_ghostly_ambush"))
    local boot,bo=s.byKey.boot_knife,s.db.boot_knife;bo.art="signature";bo.shape="Left";assert(s:SignatureShape(boot,bo)=="Top" and s:ArtPath(boot,bo,"Left"):match("signature_boot_knife_top.tga$"));bo.shape="Top"
    assert(not s:ArtAllowed(s.byKey.ghostly_ready,"signature") and not s:ArtAllowed(s.byKey.poised,"signature") and not s:ArtAllowed(s.byKey.snd_ready,"signature"))
    local row=s.byKey.ghostly;local o=s.db.ghostly;o.art="signature_ghostly_garrote";o.ring=true;o.shape="Left";o.size=50;o.aspect=100
    c("test ghostly");s:Apply()
    local a=s.preview.arcs[1];local same
    for _,radius in ipairs({60,150,360}) do
        s.db.ring.radius=radius;s:Apply()
        assert(near(s.preview.frame.position[4],s.db.ring.x-radius+.45*a.texture.width))
        local coords=table.concat(a.texture.uv,",");assert(not same or same==coords);same=coords
        assert(coords==table.concat(a.glow.uv,",") and a.texture.source:find("signature_ghostly_garrote_side.tga",1,true))
        assert(near(a.texture.height,210) and near(a.texture.width,157.5))
    end
    for _,radius in ipairs({60,150,360}) do
        s.db.ring.radius=radius
        for _,shape in ipairs({"Left","Top"}) do
            o.shape=shape
            for _,size in ipairs({50,70,100,150}) do
                o.size=size;s:Apply()
                local long=shape=="Left" and a.texture.height or a.texture.width
                assert(near(long,size*(shape=="Left" and 4.2 or 2.65)))
                assert(table.concat(a.texture.uv,",")==table.concat(a.glow.uv,","))
            end
        end
    end
    o.shape="Left";o.size=50;s.db.ring.radius=150;s:Apply()
    local sideH=a.texture.height;local sideUV=table.concat(a.texture.uv,",")
    o.aspect=150;s:Apply();assert(table.concat(a.texture.uv,",")==sideUV and near(a.texture.width,210*.75*1.25))
    o.aspect=100;o.shape="Top";s:Apply();assert(a.texture.width<sideH and near(s.preview.frame.position[5],s.db.ring.y+150-.35*a.texture.height))
    o.shape="Right";s:Apply();assert(a.texture.uv[1]>a.texture.uv[2] and near(s.preview.frame.position[4],s.db.ring.x+150-.45*a.texture.width))
    o.shape="Bottom";s:Apply();assert(a.texture.uv[3]>a.texture.uv[4])
    c("stop")
    c("test snd");click(ui.ownAura);assert(s.db.snd.art=="signature" and s.db.snd.size==50)
    assert(s.preview.arcs[1].texture.source:match("signature_snd_top.tga$"))
    assert(s.native.snd.button.custom.includeSpellIDs[5171] and s.native.snd.button.custom.includeSpellIDs[6774])
    c("stop")
    local venom=s.db.venom;venom.art="signature";venom.ring=true;venom.shape="Left";venom.size=50;venom.on=true
    s:ReadSettings();venom=s.db.venom;assert(venom.art=="glyph" and venom.shape=="Natural" and not venom.ring and venom.size==20 and venom.on and venom.x==s.db.ring.x-150)
    local code=assert(s:ProfileExport());local legacy=code:gsub("(s%.venom,[^|]-art=)glyph","%1signature",1)
    assert(legacy~=code and s:ProfileValidate(legacy) and s:ProfileImport(legacy,true));assert(s.db.venom.art=="glyph" and not s.db.venom.ring)
    print("Seven complete arcs; unchanged UV at all radii, linear size, masks, orientation, Slice and Dice option and legacy migration OK");os.exit()
end
if case=="geometry" then
    c("unlock gouge")
    local o=s.db.gouge
    local v=s.preview
    local t=v.arcs[1].texture
    assert(o.shape=="Natural" and o.size==16 and near(t.width,t.height) and not s:CanSignature(s.byKey.gouge))
    assert(#s:SkinChoices(s.byKey.gouge)==36 and not ui.ringRow:IsShown())
    click(ui.shapes.Top);assert(o.shape=="Natural")
    c("unlock ghostly")
    o=s.db.ghostly
    assert(o.ring and s:CanSignature(s.byKey.ghostly))
    click(ui.ringCheck);assert(not o.ring)
    click(ui.shapes.Left)
    assert(t.height>t.width and near(t.height,210) and near(t.width,210*.75) and table.concat(t.uv,",")==table.concat({s:SignatureTexCoords(s.byKey.ghostly,o,false,t.width,t.height)},","))
    click(ui.shapes.Top);assert(near(t.width,132.5) and near(t.height,132.5*.375) and t.source:match("signature_ghostly_top.tga$"))
    local uv=table.concat(t.uv,",");ui.aspect:SetValue(160);assert(table.concat(t.uv,",")==uv and near(t.height,132.5*.375*1.3))
    click(ui.shapes.Sides);ui.size:SetValue(250);ui.gap:SetValue(900);ui.x:SetValue(9999);ui.y:SetValue(-9999)
    local w,h,d,mx,my=s:Bounds(s.byKey.ghostly,o)
    assert(math.abs(o.x)+d+w/2<=683.001 and math.abs(o.y)+h/2<=384.001)
    assert(v.arcs[2].texture:IsShown())
    click(ui.lock);local old=o.aspect;ui.aspect:SetValue(25);assert(o.aspect==old)
    assert(s.db.riposte.aspect==100 and s.db.riposte.source=="Auto")
    print("Glyph eligibility, authored signature shapes, top orientation, aspect and bounds OK");os.exit()
end
if case=="ui" then
 click(ui.test)
 local preview=s.preview
 local t=preview.arcs[1].texture
 local grip=preview.arcs[1].handle
 local r=s.db.riposte
 assert(s.demo=="riposte" and not grip:IsShown() and not preview.arcs[2].texture:IsShown())
 assert(t.source:match("signature_riposte_top.tga$") and near(t.width,132.5) and near(t.height,132.5*.375) and not t.desat)
 assert(table.concat(t.uv,",")==table.concat({s:SignatureTexCoords(s.byKey.riposte,r,false,t.width,t.height)},",") and near(preview.frame.position[5],150-.35*132.5*.375))
 step(1000);fire("SPELLS_CHANGED");step(.1);assert(s.demo=="riposte" and s.root.alpha==0)
 ui.size:SetValue(144);assert(r.size==50)
 click(ui.lock);assert(not r.locked and grip:IsShown() and ui.lock.text=="Lock")
 grip.scripts.OnDragStart(grip);assert(s.dragging=="riposte" and preview.frame.moving)
 preview.frame.cx,preview.frame.cy=683+99,384-42
 grip.scripts.OnDragStop(grip)
 assert(r.x==99 and r.y==-42 and not s.dragging)
 grip.scripts.OnMouseWheel(grip,1);assert(r.size==55 and near(t.width,132.5*1.1))
 ui.size:SetValue(180);ui.opacity:SetValue(81)
 assert(not ui.red and not t.desat and not r.custom and near(t.tint[2],1) and near(preview.frame.alpha,.81))
 r.art="signature";s:Apply();click(ui.shapes.Sides);ui.gap:SetValue(74)
 assert(preview.arcs[2].handle:IsShown() and r.gap==74 and near(preview.frame.width,t.width*2+74))
 local retainedX,retainedY=r.x,r.y -- wider side frame may clamp when a previous top setting changes shape
 click(ui.lock);assert(r.locked and not grip:IsShown() and s.demo)
 grip.scripts.OnMouseWheel(grip,-1);grip.scripts.OnDragStart(grip)
 assert(r.size==180 and not s.dragging)
 click(ui.spells.ghostly);local g=s.db.ghostly
 assert(s.demo=="ghostly" and g.locked and g.size==50 and not g.custom and g.shape=="Sides")
 click(ui.lock);click(ui.ringCheck);ui.x:SetValue(-46);ui.y:SetValue(85);ui.size:SetValue(140)
 g.art="signature";s:Apply();click(ui.shapes.Bottom)
 assert(g.x==-46 and g.y==85 and g.size==140 and g.art=="signature" and g.shape=="Bottom")
 local live=s.native.ghostly
 assert(live.bar.position[4]==-46 and live.bar.position[5]==85 and near(live.bar.width,t.width))
 assert(near(live.view.arcs[1].texture.tint[1],t.tint[1]) and live.view.arcs[2].texture.hidden)
 click(ui.spells.riposte);assert(s.demo=="riposte" and r.x==retainedX and r.y==retainedY and r.size==180 and r.locked)
 assert(not r.custom and not t.desat and r.size==180 and r.x==retainedX)
 click(ui.test);assert(not s.demo and preview.frame.hidden and s.root.alpha==1)
 click(ui.spells.ghostly);click(ui.test);assert(s.demo=="ghostly" and grip:IsShown())
 click(ui.reset);assert(s.db.ghostly.size==50 and s.db.ghostly.on and s.db.riposte.size==180)
 click(ui.tabs[3]);button("Run audit");button("Print status")
 button("X");assert(not s.demo and not s.panel:IsShown() and not grip:IsShown())
 print("UI drag, lock, wheel, color, size, toggle, reset and editing isolation OK");os.exit()
end
if case=="bounds" then
 c("unlock remorseless")
 local o=s.db.remorseless
 o.art="signature";s:Apply();click(ui.ringCheck)
 for _,shape in ipairs(s.shapes) do
    click(ui.shapes[shape])
    ui.size:SetValue(250)
    if shape=="Sides" then ui.gap:SetValue(900) end
    for _,sign in ipairs({1,-1}) do
        ui.x:SetValue(3000*sign)
        ui.y:SetValue(3000*sign)
        local w,h,d,mx,my=s:Bounds(s.byKey.remorseless,o)
        assert(o.x==sign*mx and o.y==sign*my)
        assert(math.abs(o.x)+d+w/2<=683.001 and math.abs(o.y)+h/2<=384.001)
        assert(s.preview.frame.position[4]==o.x and s.preview.frame.position[5]==o.y)
        assert(s.native.remorseless.bar.position[4]==o.x and s.native.remorseless.bar.position[5]==o.y)
    end
    ui.size:SetValue(10)
    local handle=s.preview.arcs[1].handle
    handle.scripts.OnMouseWheel(handle,-5)
    assert(o.size==10)
    handle.scripts.OnMouseWheel(handle,100)
    assert(o.size==250)
 end
 button("Center");assert(o.x==0 and o.y==0)
 print("Screen edges, unscaled pulse, wheel range and all six arrangements OK")
 os.exit()
end
if case=="light" then
 local count=0
 local inspected={}
 local function size(path)
    local rel=path:match("FifthPoint\\(.*)"):gsub("\\","/")
    local fh=assert(io.open(rel,"rb"),rel);local header=assert(fh:read(18));fh:close()
    local w=header:byte(13)+256*header:byte(14)
    local h=header:byte(15)+256*header:byte(16)
    assert(w>0 and h>0 and header:byte(17)==32 and header:byte(18)%16==8,rel)
    return w,h,header,rel
 end
 local function verifyPair(file)
    local mask=s:GlowPath(file)
    if not inspected[mask] then
        local w,h=size(file);local mw,mh,header,rel=size(mask)
        if mask:find("textures\\resource\\",1,true) then
            assert(mw==w and mh==h,mask)
        else assert(mw*2==w and mh*2==h,mask) end
        assert(header:byte(2)==0 and header:byte(3)==2,mask)
        local fh=assert(io.open(rel,"rb"));fh:seek("set",18+header:byte(1))
        local rgba=assert(fh:read(mw*mh*4));fh:close()
        assert(#rgba==mw*mh*4,mask)
        local empty,lit=0,0
        for i=1,#rgba,4 do
            local blue,green,red,alpha=rgba:byte(i,i+3)
            if alpha==0 then empty=empty+1
            else
                lit=lit+1
                assert(red==green and green==blue and red>=180,mask)
            end
        end
        -- A white, locally emitted mask with real transparency cannot
        -- introduce a dark rectangular backing when rendered additively.
        assert(lit>0 and empty>=mw*mh*.05,mask)
        inspected[mask]=true
    end
    count=count+1
 end
 for _,r in ipairs(s.rows) do
    for _,skin in ipairs(s:SkinChoices(r)) do
        verifyPair(s:ArtPath(r,{art=skin.id,shape="Top"},"Top"))
        if s:IsSignatureArt(skin.id) and s:CanSignature(r) then verifyPair(s:ArtPath(r,{art=skin.id,shape="Sides"},"Sides")) end
    end
 end
 local path="Interface\\AddOns\\FifthPoint\\textures\\resource\\combo_"
 verifyPair(path.."on.tga");size(path.."off.tga");size(path.."premed.tga")
 c("test riposte")
 local v=s.preview
 assert(v.arcs[1].texture.blend=="BLEND" and v.arcs[1].texture.source:match("signature_riposte_top.tga$"))
 click(ui.tabs[2])
 local seen={}
 for i=1,math.ceil(#s.skins/#ui.cells) do
    for _,cell in ipairs(ui.cells) do
        if cell.item then
            local id=cell.item.id
            assert(cell:IsShown() and not seen[id])
            click(cell)
            assert(s.db.riposte.art==id and v.arcs[1].texture.source==s:ArtPath(s.byKey.riposte,s.db.riposte,s.db.riposte.shape))
            assert(cell.marker:IsShown())
            seen[id]=true
        else assert(not cell:IsShown()) end
    end
    button("Next >")
 end
 for _,skin in ipairs(s:SkinChoices(s.byKey.riposte)) do assert(seen[skin.id],skin.id) end
 assert(not ui.themeButtons and not ui.theme)
 -- Find a specific glyph, then filter to the selected spell's signature.
 ui.artSearch:SetText("gouge");assert(ui.cells[1].item.id=="glyph_gouge" and not ui.cells[2]:IsShown())
 click(ui.cells[1]);assert(s.db.riposte.art=="glyph_gouge")
 ui.artSearch:SetText("");click(ui.artFilters.aura);assert(ui.cells[1].item.id=="signature" and not ui.cells[2]:IsShown())
 click(ui.cells[1]);assert(s.db.riposte.art=="signature")
 click(ui.artFilters.all)
 button("Edit aura");click(ui.reset)
 assert(s.db.riposte.art=="signature")
 ui.spellSearch:SetText("backstab");assert(ui.spells.backstab:IsShown() and not ui.spells.riposte:IsShown())
 click(ui.spells.backstab);assert(not ui.ownAura:IsShown());ui.spellSearch:SetText("");click(ui.spells.riposte)
 click(ui.test);assert(not s.demo and not v.frame:IsShown())
 print("All artwork masks validated; gallery search, filters and original colors OK",count)
 os.exit()
end

local function glowCount()
 local n=0
 for _,f in ipairs(frames) do
    if f.parent==UIParent and f.kind=="Frame" and f.position and f.position[3]=="BOTTOMLEFT" and f:IsShown() then n=n+1 end
 end
 return n
end
target=true;ccReady[14251]=false;fire("PLAYER_TARGET_CHANGED")
assert(not s.active.riposte and glowCount()==0 and not s.active.shank)
ccReady[14251]=true;fire("SPELL_UPDATE_USABLE")
assert(s.active.riposte and glowCount()==1)
local live=s.byKey.riposte.view
assert(near(live.frame.position[5],150-.35*132.5*.375) and live.arcs[1].texture.source:match("signature_riposte_top.tga$"))
c("unlock riposte");click(ui.ringCheck);ui.size:SetValue(133);ui.x:SetValue(117)
assert(s.demo and not s.active.riposte and glowCount()==0)
local version=s.preview.arcs[1].texture
c("lock");assert(s.demo and s.db.riposte.locked)
c("test");assert(not s.demo and s.active.riposte and glowCount()==1)
assert(live.frame.position[4]==117 and near(live.arcs[1].texture.width,version.width))
assert(not live.arcs[1].texture.desat and near(live.arcs[1].texture.tint[1],1))
for _,k in ipairs({"ambush","garrote","shank"}) do
 click(ui.spells[k]);assert(not s.db[k].on);click(ui.enable);assert(s.db[k].on)
end
assert(not s.active.shank)
click(ui.combat);assert(not s.db.shank.combatOnly and s.active.shank)
fire("UNIT_SPELLCAST_SUCCEEDED","player",nil,14278)
assert(s.active.ambush and s.active.garrote and glowCount()==3)
fire("UNIT_SPELLCAST_SUCCEEDED","player",nil,secret)
fire("UNIT_SPELLCAST_SUCCEEDED","player",nil,8676)
assert(not s.active.ambush and not s.active.garrote and glowCount()==1)
fire("UNIT_SPELLCAST_SUCCEEDED","player",nil,14278);step(7.1)
assert(not s.active.ambush and not s.active.garrote)
c("unlock ghostly")
local handle=s.preview.arcs[1].handle
handle.scripts.OnDragStart(handle)
s.preview.frame.cx,s.preview.frame.cy=683-41,384+39
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(not s.demo and not s.dragging and s.preview.frame.hidden and handle.hidden and not s.panel:IsShown())
assert(s.root.alpha==1 and s.db.ghostly.x==-41 and s.db.ghostly.y==39)
c("unlock");assert(not s.demo)
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(s.native.ghostly.bar.position[4]==-41)
c("test ghostly");c("test off");assert(not s.demo)
c("unlock riposte");c("stop");assert(not s.demo)
c("test removed");assert(not s.demo)
c("test riposte");c("");assert(not s.demo and s.panel.hidden)
ccReady[14251]=secret;fire("SPELL_UPDATE_USABLE");assert(not s.active.riposte)
C_Spell.GetSpellCooldown=function()return {isActive=secret} end
fire("SPELL_UPDATE_USABLE");assert(not s.active.riposte)
C_Spell.GetSpellCooldown=function()return nil end
fire("SPELL_UPDATE_USABLE");assert(not s.active.riposte)
assert(not next(S.notes))
fire("ADDON_ACTION_BLOCKED","Other","f");assert(not next(S.notes))
fire("ADDON_ACTION_FORBIDDEN","FifthPoint","test");assert(S.notes["ADDON_ACTION_FORBIDDEN test"])
print("Live alerts, protected buttons, combat during drag, restricted values and teardown OK")
