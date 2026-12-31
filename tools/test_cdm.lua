-- Targeted independent CDM simulation. Run from source root: texlua tools/test_cdm.lua
-- All imported state is from mocked verified client APIs, never fake live game data.
local combat,dead,secretState=false,false,false
local now=100
local secret=setmetatable({},{__index=function()error("secret index")end,
 __eq=function()error("secret equality")end,__lt=function()error("secret compare")end,
 __le=function()error("secret compare")end,__tostring=function()error("secret tostring")end})
function issecretvalue(v)return rawequal(v,secret) end
function canaccessvalue(v)return not rawequal(v,secret) end
function canaccesstable(v)return not rawequal(v,secret) end
function GetTime()return now end
function UnitIsDeadOrGhost()return dead end
local fcount,frames=0,{}
local m={}
function m:SetFrameStrata()end
function m:SetMovable()end
function m:SetClampedToScreen()end
function m:RegisterForDrag()end
function m:EnableMouse(v)self.mouse=v end
function m:SetPoint(...)self.point={...} end
function m:ClearAllPoints()end
function m:SetAllPoints()end
function m:SetSize(w,h)self.w,self.h=w,h end
function m:GetWidth()return self.w or 1000 end
function m:GetHeight()return self.h or 800 end
function m:GetCenter()return 500,400 end
function m:SetScript(k,v)self.scripts[k]=v end
function m:RegisterEvent(k)self.events[k]=true end
function m:Hide()self.shown=false end
function m:Show()self.shown=true end
function m:SetShown(v)self.shown=v end
function m:SetAlpha(v)self.alpha=v end
function m:SetColorTexture(...)end
function m:SetVertexColor(...)self.vertex={...} end
function m:SetBlendMode()end
function m:SetTexture(t)self.texture=t end
function m:SetDesaturated(v)self.desat=v end
function m:SetText(t)self.text=t end
function m:SetFont()end
function m:SetTextColor()end
function m:StartMoving()assert(not combat);self.moving=true end
function m:StopMovingOrSizing()self.moving=false end
function m:SetDrawSwipe(v)self.drawSwipe=v end
function m:SetDrawEdge()end
function m:SetDrawBling()end
function m:SetHideCountdownNumbers(v)self.hideNumber=v end
function m:GetCountdownFontString()return self.font end
function m:SetCooldownFromDurationObject(o,c)
    assert(o and type(o)=="table","bad duration object")
    self.durationObject=o;self.clear=false;return true
end
function m:SetCooldown(start,duration,rate)
    assert(type(start)=="number" and type(duration)=="number" and type(rate)=="number" and not issecretvalue(start) and not issecretvalue(duration))
    self.numeric={start,duration,rate};self.clear=false;return true
end
function m:Clear()self.durationObject=nil;self.numeric=nil;self.clear=true end
function CreateFrame(kind,name,parent)
 assert(not combat,"new frame in combat")
 fcount=fcount+1
 local t=setmetatable({kind=kind,parent=parent,scripts={},events={}}, {__index=m})
 if kind=="Cooldown" then t.font=CreateFrame("FontString",nil,t) end
 frames[#frames+1]=t
 return t
end
function m:CreateTexture()return CreateFrame("Texture",nil,self) end
function m:CreateFontString()return CreateFrame("FontString",nil,self) end
UIParent=CreateFrame("Frame")
Enum={CooldownViewerCategory={Essential=0,Utility=1,TrackedBuff=2,HiddenActive=3,HiddenPassive=4}}
C_EventUtils={IsEventValid=function()return true end}
C_CooldownViewer={GetCooldownViewerCategorySet=function()error("default set not actual layout")end}
local data={orderedCooldownIDs={2,1,3,4,5,6,7,8},cooldownInfoByID={
 [1]={spellID=1766,isKnown=true,isInvisible=false,category=0,linkedSpellIDs={1769}},
 [2]={spellID=2094,isKnown=true,isInvisible=false,category=0},
 [3]={spellID=2983,isKnown=true,isInvisible=false,category=1},
 [4]={spellID=9999,isKnown=true,isInvisible=false,category=1},
 [5]={spellID=7777,isKnown=false,isInvisible=false,category=0},
 [6]={spellID=8888,isKnown=true,isInvisible=true,category=0},
 [7]={spellID=1234,isKnown=true,isInvisible=false,category=3},
 [8]={spellID=5171,isKnown=true,isInvisible=false,category=2}
}}
local dirty=false
CooldownViewerDataProvider={
 IsDirty=function()return dirty end,
 GetDisplayData=function()return data end,
 GetOrderedCooldownIDsForCategory=function()error("mutation-capable provider")end,
 GetOrderedCooldownIDs=function()error("mutation-capable provider")end,
 WriteCooldownOrderToActiveLayout=function()error("mutated")end
}
local cooldowns={}
local function object(seconds)
 return {GetRemainingDuration=function()return secretState and secret or seconds end,
  IsZero=function()return secretState and secret or seconds==0 end,
  HasSecretValues=function()return secretState end}
end
function cooldowns.get(id)
 local sec=id==2094 and 20 or id==9999 and 12 or 0
 return {isEnabled=true,isActive=sec>0,isOnGCD=false,startTime=secretState and secret or (sec>0 and 90 or 0),
 duration=secretState and secret or (sec+10),modRate=secretState and secret or 1}
end
C_Spell={GetSpellInfo=function(id)return {iconID=id+50000} end,
 GetSpellCooldown=cooldowns.get,
 GetSpellCooldownDuration=function(id,ignoreGCD)assert(ignoreGCD==true);return object(id==2094 and 20 or id==9999 and 12 or 0)end}
C_Secrets={ShouldSpellAuraBeSecret=function()return secretState end}
C_UnitAuras={GetPlayerAuraBySpellID=function(id)
 assert(not secretState,"query of secret aura")
 return id==5171 and {auraInstanceID=42,duration=16,expirationTime=108} or nil
end,GetAuraDuration=function(_,instance)assert(instance==42);return object(8)end}
local rows={
 {key="kick",ready=true,compact=true,ids={1769,1766}},
 {key="blind",ready=true,compact=true,ids={2094}},
 {key="sprint",ready=true,compact=true,ids={2983}},
 {key="snd",aura={5171,6774},core=5171,glyph="snd"}
}
local byKey={};for _,r in ipairs(rows) do byKey[r.key]=r end
local S={rows=rows,byKey=byKey,ids={kick=1769,blind=2094,sprint=2983},native={},
 skinByID={glyph_kick=true,glyph_blind=true,glyph_sprint=true,glyph_snd=true},
 db={kick={on=true,art="glyph",cooldown=true,combatOnly=false},blind={on=false,art="glyph"},sprint={on=false,art="glyph"},snd={on=true,art="signature"}}}
function S.plain(v)return not issecretvalue(v) end
function S.number(v)return S.plain(v) and type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
function S:ArtKey(r)return r.glyph or r.key end
function S:UsesSignature(r,o)return o.art=="signature" end
function S:L(t)return t end
function S:LocalizeFont()end -- isolated CDM harness; actual locale font covered by integration suite
function S:TimerText(n)return tostring(math.ceil(n)).."s" end
function S:CheckActions()self.rechecks=(self.rechecks or 0)+1 end
local Core={Signals=S,db={alert={enabled=true,opacity=1}},started=true}
function Core.locked()return combat end
function Core:Read(fn,...)
 if not fn then return end
 local ok,v=pcall(fn,...)
 if ok and S.plain(v) then return v end
end
assert(loadfile("FifthPoint/CDM.lua"))("FifthPoint",Core)
local function mode(name)
 S.db.cdm=S:CDMSettings({mode=name})
 S:RefreshCDM()
end
mode("Manual")
assert(not S.cdmFrame and not S:CDMSuppresses("kick"),"manual changed existing indicators")
mode("CDM")
assert(S.cdmFrame.shown and S:CDMSuppresses("kick"),"CDM operational suppression")
assert(not S:CDMSuppresses("snd"),"do not hide native or signature auras")
local status,n=S:CDMStatus()
assert(status=="Ready" and n==4,"actual selected spell filter")
assert(S.cdmIcons[1].e.id==2094 and S.cdmIcons[2].e.id==1769 and S.cdmIcons[3].e.id==2983,"layout order and rank")
assert(S.cdmIcons[1].cd.durationObject and S.cdmIcons[1].tex.desat,"real cooldown timer")
assert(S.cdmIcons[2].tex.texture:match("glyph_kick%.tga") and S.cdmIcons[2].glow.shown,"existing ready glyph")
assert(type(S.cdmIcons[4].tex.texture)=="number","client icon fallback for unlisted glyph")
mode("Hybrid")
status,n=S:CDMStatus()
assert(n==3 and not S:CDMSuppresses("kick"),"equivalent manual duplicate excluded in Hybrid")
S.db.kick.cooldown=false;S:RefreshCDM()
status,n=S:CDMStatus()
assert(n==4 and S:CDMSuppresses("kick"),"conditional manual cue yields only to operational mirror in Hybrid")
S.db.kick.art="signature";S:RefreshCDM()
assert(not S:CDMSuppresses("kick"),"signature never suppressed")
S.db.kick.art="glyph";S.db.kick.cooldown=true
mode("CDM")
S.db.cdm.buffs=true;S:RefreshCDM()
status,n=S:CDMStatus()
assert(n==5 and S.cdmIcons[5].e.buff and S.cdmIcons[5].cd.durationObject,"tracked readable buff duration")
-- A restriction must not cause comparison/arithmetic on the secret token,
-- alter third-party frames or attempt frame creation in combat.
combat=true;S.inCombat=true;secretState=true
local before=fcount
S:UpdateCDM(true);S:UpdateCDM()
assert(fcount==before and S.cdmIcons[1].cd.durationObject,"native opaque duration rendered")
assert(S.cdmIcons[5].tex.desat and S.cdmIcons[5].cd.clear,"unknown restricted buff clears timer")
assert(not S:CDMSuppresses("blind"),"unknown restricted cooldown cannot suppress")
combat=false;S.inCombat=false;secretState=false
dirty=true;S:RefreshCDM()
assert(not S.cdmFrame.shown and not S:CDMSuppresses("kick") and S:CDMStatus()=="Waiting for Blizzard CDM","dirty layout does not mask manual")
-- Reproduce the live failure: the cache is dirty, but the client owns a
-- valid current active layout. Native data is immutable and includes hidden
-- defaults, overrides, and a tracked bar moved to the tracked icon category.
local actualOrder={2,1,7,3,6,999}
local actualOverrides={[1]={category=3},[4]={category=0},[7]={category=1},[6]={category=0}}
local liveLayout={tag=43,order=actualOrder,overrides=actualOverrides}
local layoutQueue=false
Enum.CDMLayoutMode={AccessOnly=false,AllowCreate=true}
Enum.CooldownSetSpellFlags={HideByDefault=1}
Enum.CooldownViewerCategory.TrackedBar=5
CooldownViewerUtil={GetCurrentClassAndSpecTag=function()return 43 end}
function CooldownManagerLayout_GetClassAndSpecTag(layout)return layout.tag end
function CooldownManagerLayout_GetOrderedCooldownIDs(layout)return layout.order end
function CooldownManagerLayout_GetCooldownInfo(layout,allowCreate)assert(allowCreate==false);return layout.overrides end
FlagsUtil={IsSet=function(flags,flag)assert(flag==1);return flags==1 end}
local manager={IsLoaded=function()return true end,
 GetActiveLayout=function(_,mode)assert(mode==Enum.CDMLayoutMode.AccessOnly);return liveLayout end,
 GetActiveLayoutID=function()return liveLayout and 987 or nil end,
 WriteCooldownOrderToActiveLayout=function()error("write forbidden")end}
CooldownViewerDataProvider.GetLayoutManager=function()return manager end
CooldownViewerDataProvider.IsLayoutUpdateQueued=function()return layoutQueue end
local apiRecords={
 [1]={spellID=1766,isKnown=true,isInvisible=false,category=0,linkedSpellIDs={1769},flags=0},
 [2]={spellID=2094,isKnown=true,isInvisible=false,category=0,flags=0},
 [3]={spellID=2983,isKnown=true,isInvisible=false,category=1,flags=0},
 [4]={spellID=9999,isKnown=true,isInvisible=false,category=1,flags=0},
 [5]={spellID=7777,isKnown=false,isInvisible=false,category=0,flags=0},
 [6]={spellID=8888,isKnown=true,isInvisible=true,category=0,flags=0},
 [7]={spellID=1234,isKnown=true,isInvisible=false,category=0,flags=1},
 [8]={spellID=5171,isKnown=true,isInvisible=false,category=2,flags=0},
 [9]={spellID=9876,isKnown=true,isInvisible=false,category=0,flags=1},
}
local nativeSets={[0]={1,2,5,6,7,9},[1]={3,4},[2]={8},[5]={}}
C_CooldownViewer.GetCooldownViewerCategorySet=function(category,unlearned)assert(unlearned==true);return nativeSets[category] or {} end
C_CooldownViewer.GetCooldownViewerCooldownInfo=function(id)return apiRecords[id] end
S:RefreshCDM()
local state,count,origin=S:CDMStatus()
assert(state=="Ready" and count==5 and origin=="Active layout","dirty cache read-only active layout fallback")
assert(S.cdmIcons[1].e.id==2094 and S.cdmIcons[2].e.id==9999 and S.cdmIcons[3].e.id==1234 and S.cdmIcons[4].e.id==2983 and S.cdmIcons[5].e.id==5171)
assert(not S:CDMSuppresses("kick"),"user moved Kick to hidden")
assert(#actualOrder==6 and actualOrder[6]==999 and actualOverrides[1].category==3 and apiRecords[1].category==0,"never mutate order or records")
-- A static item hidden by default has not been selected and must stay hidden.
for _,item in ipairs(S.cdmIcons) do if item.e then assert(item.e.id~=9876) end end
layoutQueue=true;S:RefreshCDM();assert(S:CDMStatus()=="Waiting for Blizzard CDM" and not S.cdmFrame.shown)
layoutQueue=false;liveLayout.tag=44;S:RefreshCDM();assert(not S.cdmFrame.shown,"wrong spec rejected")
liveLayout.tag=43
-- Without an active custom layout, native defaults are the real selection.
local selected=liveLayout;liveLayout=nil;S:RefreshCDM()
state,count,origin=S:CDMStatus();assert(state=="Ready" and count==5 and origin=="Default layout")
assert(S:CDMSuppresses("kick"))
liveLayout=selected
-- Reject restricted layout data and restore manual fallbacks.
liveLayout.overrides=secret;S:RefreshCDM();assert(not S.cdmFrame.shown and not S:CDMSuppresses("kick"))
liveLayout.overrides=actualOverrides
-- Cached provider data resumes taking precedence as soon as it is clean.
dirty=false;S:RefreshCDM();state,count,origin=S:CDMStatus()
assert(state=="Ready" and count==5 and origin=="Blizzard cache" and S:CDMSuppresses("kick"))
-- Build 71619's real settings object initializes a separate provider. A
-- legacy global may be present but permanently dirty even if the real cache
-- is ready. Ensure we never choose it over the owner's initialized source.
local ownerProvider=CooldownViewerDataProvider
CooldownViewerSettings={GetDataProvider=function()return ownerProvider end,GetLayoutManager=function()return manager end}
CooldownViewerDataProvider={IsDirty=function()return true end,GetDisplayData=function()error("wrong provider")end}
S:RefreshCDM();state,count,origin=S:CDMStatus()
assert(state=="Ready" and count==5 and origin=="Blizzard cache")
dirty=true;S:RefreshCDM();state,count,origin=S:CDMStatus()
assert(state=="Ready" and count==5 and origin=="Active layout")
dirty=false;CooldownViewerDataProvider=ownerProvider;CooldownViewerSettings=nil
S:RefreshCDM()
CDM_HIDE_INVISIBLE_ITEMS=false;S:RefreshCDM();state,count,origin=S:CDMStatus();assert(count==6)
CDM_HIDE_INVISIBLE_ITEMS=nil;S:RefreshCDM()

dirty=false;S:RefreshCDM()
S.db.cdm.combatOnly=true;S:RefreshCDM()
assert(not S.cdmFrame.shown and not S:CDMSuppresses("kick"),"combat-only hides without suppressing")
S.demo="enabled";S:UpdateCDM()
assert(S.cdmFrame.shown and S.cdmFrame.caption.shown and S.cdmIcons[3].label.text=="12s","explicit preview with label")
S.db.cdm.locked=false
local oldX,oldY=S.db.cdm.x,S.db.cdm.y
S.cdmFrame.scripts.OnDragStart(S.cdmFrame)
assert(S.cdmFrame.moving,"drag starts in unlocked preview")
combat=true;S.inCombat=true;S:UpdateCDM()
assert(not S.cdmFrame.moving and not S.cdmFrame.shown and S.db.cdm.x==oldX and S.db.cdm.y==oldY,
 "combat interrupts preview dragging without persisting position")
combat=false;S.inCombat=false;S.demo=nil;S.db.cdm.combatOnly=false;S:RefreshCDM()
assert(S.cdmFrame.shown and S:CDMSuppresses("kick"),"row safely restores after interrupted drag")
dead=true;S:UpdateCDM()
assert(not S.cdmFrame.shown and not S:CDMSuppresses("kick"),"death hides")
dead=false;S.db.cdm.mode="Manual";S:RefreshCDM()
assert(not S.cdmFrame.shown and not S:CDMSuppresses("kick"),"return to manual")
print("CDM independent simulation: PASS")
