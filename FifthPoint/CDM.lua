-- Optional mirror of Blizzard's selected Cooldown Manager layout for Forever.
-- No calls to Blizzard/EUI layout writers, rebuilders or viewer frame setters.
-- An independent passive row owns every texture, countdown and drag handle.
local _, Core=...
local S=Core.Signals
if not S then return end
local IS_MODE={Manual=true,CDM=true,Hybrid=true}
local MAX_ICONS=48
local function flag(v,d) if type(v)=="boolean" then return v end return d end
local function num(v,d,lo,hi)
    if type(v)~="number" or v~=v or v==math.huge or v==-math.huge then return d end
    return math.max(lo,math.min(hi,v))
end
function S:CDMSettings(old)
    old=type(old)=="table" and old or {}
    return {mode=IS_MODE[old.mode] and old.mode or "Manual",
        essential=flag(old.essential,true), utility=flag(old.utility,true), buffs=flag(old.buffs,false),
        combatOnly=flag(old.combatOnly,false), timer=flag(old.timer,true), readyGlow=flag(old.readyGlow,true),
        size=math.floor(num(old.size,34,16,96)+.5),spacing=math.floor(num(old.spacing,12,2,40)+.5),
        columns=math.floor(num(old.columns,8,1,16)+.5),x=num(old.x,0,-8192,8192),
        y=num(old.y,-300,-8192,8192),locked=flag(old.locked,true)}
end
local function read(fn,...)
    if type(fn)~="function" then return nil end
    return Core:Read(fn,...)
end
local function safeTable(v)
    return S.plain(v) and type(v)=="table"
end
local function safeObject(v)
    return S.plain(v) and (type(v)=="table" or type(v)=="userdata")
end
local function id(v) return S.number(v) and v>0 and v==math.floor(v) end
local function field(t,k)
    if not safeTable(t) then return nil end
    local v=t[k]
    if S.plain(v) then return v end
end
local function cfg() return S.db and S.db.cdm end
local function enabled()
    return cfg() and cfg().mode~="Manual" and Core.db and Core.db.alert and Core.db.alert.enabled
end
local function canShow()
    local o=cfg()
    if not enabled() then return false end
    if S.demo then return not Core.locked() and not S.inCombat end
    return (not o.combatOnly or S.inCombat or Core.locked()) and read(UnitIsDeadOrGhost,"player")==false
end
local rowFrame,pool,layout
local dragging,positionDirty=false,false
local entries,shownByID={},{}
local status,source="Manual","Manual"
local lastUIStatus,lastUICount,lastUISource
local updating,refreshing=false,false
local signature=nil
local function keepOnlyIDs(a,b)
    for k in pairs(a) do if not b[k] then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end
local function setShownByID(nextSet,notify)
    local changed=not keepOnlyIDs(shownByID,nextSet)
    shownByID=nextSet
    -- Refresh manual indicators immediately when a replacement appears/disappears.
    -- The guard keeps this safe even if Apply/CheckActions calls back into CDM.
    if changed and notify and Core.started and not S.demo and not updating and not refreshing then
        S:CheckActions()
    end
    return changed
end
function S:CDMStatus()
    return status,#entries,source
end
local function statusUI()
    local count=#entries
    if status==lastUIStatus and count==lastUICount and source==lastUISource then return end
    lastUIStatus,lastUICount,lastUISource=status,count,source
    if not Core.locked() and not S.inCombat and S.panel and read(S.panel.IsShown,S.panel)==true
        and type(S.Refresh)=="function" then S:Refresh() end
end
local function stopDrag(save)
    if not dragging or not rowFrame then return end
    dragging=false
    pcall(rowFrame.StopMovingOrSizing,rowFrame)
    if save and cfg() and not Core.locked() and S.demo and not cfg().locked then
        local x,y=rowFrame:GetCenter()
        local ux,uy=UIParent:GetCenter()
        if S.number(x) and S.number(y) and S.number(ux) and S.number(uy) then
            cfg().x,cfg().y=x-ux,y-uy
        end
    end
    -- Re-anchor in a safe edit step, never save an interrupted drag.
    positionDirty=true
end
local function hide(notify)
    if rowFrame then
        stopDrag(false)
        rowFrame:Hide()
        if rowFrame.EnableMouse then rowFrame:EnableMouse(false) end
    end
    return setShownByID({},notify)
end
function S:HideCDM() hide(false) end
-- Only query ordinary public data. A successful nil is distinct from a
-- failed/restricted getter, which must not be interpreted as default layout.
local function probe(fn,...)
    if type(fn)~="function" then return false end
    local ok,v=pcall(fn,...)
    if ok and S.plain(v) then return true,v end
    return false
end
local function observed(t,k)
    if not safeTable(t) then return false end
    local v=t[k]
    if S.plain(v) then return true,v end
    return false
end
local function managerFor(p)
    local m=safeTable(p) and read(p.GetLayoutManager,p)
    if not safeTable(m) and safeObject(CooldownViewerSettings) then
        m=read(CooldownViewerSettings.GetLayoutManager,CooldownViewerSettings)
    end
    if safeTable(m) and read(m.IsLoaded,m)==true then return m end
end
-- Blizzard's provider rebuild can write a reconciled cooldown order back into
-- active layout. When its display cache is dirty (e.g. another UI has hidden
-- Blizzard's renderers), reconstruct only our own snapshot from the exact
-- selected active layout plus public static cooldown metadata.
-- Never create, modify, deserialize into, or rebuild Blizzard's layout.
local function directLayout(p,C)
    local m=managerFor(p)
    local A=Enum and Enum.CDMLayoutMode
    -- Forever defines AccessOnly as boolean false, not a numeric enum.
    if not m or not A or not S.plain(A.AccessOnly) or (A.AccessOnly~=false and not S.number(A.AccessOnly)) then
        return nil,nil,"Layout not loaded"
    end
    if safeTable(p) and read(p.IsLayoutUpdateQueued,p)==true then return nil,nil,"Layout switching" end
    local got,active=probe(m.GetActiveLayout,m,A.AccessOnly)
    if not got or (active~=nil and not safeTable(active)) then return nil,nil,"Layout unreadable" end
    local order,overrides
    if active then
        local tag=read(CooldownViewerUtil and CooldownViewerUtil.GetCurrentClassAndSpecTag)
        if not id(tag) or read(CooldownManagerLayout_GetClassAndSpecTag,active)~=tag then
            return nil,nil,"Layout switching"
        end
        local ok
        ok,order=probe(CooldownManagerLayout_GetOrderedCooldownIDs,active)
        if not ok or (order~=nil and not safeTable(order)) then return nil,nil,"Layout unreadable" end
        ok,overrides=probe(CooldownManagerLayout_GetCooldownInfo,active,false)
        if not ok or (overrides~=nil and not safeTable(overrides)) then return nil,nil,"Layout unreadable" end
    else
        -- A loaded manager in default state is legitimate. Avoid treating
        -- failure or a temporarily missing active custom layout as default.
        local ok,activeID=probe(m.GetActiveLayoutID,m)
        if not ok or activeID~=nil then return nil,nil,"Layout switching" end
    end
    local catNames={"Essential","Utility","TrackedBuff","TrackedBar","EquipSlotEssential",
        "EquipSlotTracked","SpecAgnosticEssential","SpecAgnosticTracked"}
    local hiddenFor={}
    for _,key in ipairs({"Essential","Utility"}) do if S.number(C[key]) then hiddenFor[C[key]]=C.HiddenActive end end
    for _,key in ipairs({"TrackedBuff","TrackedBar"}) do if S.number(C[key]) then hiddenFor[C[key]]=C.HiddenPassive end end
    local flag=Enum and Enum.CooldownSetSpellFlags and Enum.CooldownSetSpellFlags.HideByDefault
    if not S.number(flag) then return nil,nil,"Static API unavailable" end
    local byID,defaultOrder,seen={}, {}, {}
    for _,key in ipairs(catNames) do
        if S.number(C[key]) then
            local ids=read(C_CooldownViewer.GetCooldownViewerCategorySet,C[key],true)
            if not safeTable(ids) or #ids>4096 then return nil,nil,"Static API unavailable" end
            for _,cid in ipairs(ids) do
                if id(cid) and not seen[cid] then
                    seen[cid]=true
                    if #defaultOrder>=4096 then return nil,nil,"Static API unavailable" end
                    local info=read(C_CooldownViewer.GetCooldownViewerCooldownInfo,cid)
                    if safeTable(info) then
                        local category,flags=field(info,"category"),field(info,"flags")
                        local hidden=read(FlagsUtil and FlagsUtil.IsSet,flags,flag)
                        if not S.number(category) or type(hidden)~="boolean" then return nil,nil,"Static API unavailable" end
                        if hidden and S.number(hiddenFor[category]) then category=hiddenFor[category] end
                        if overrides then
                            local ok,block=observed(overrides,cid)
                            if not ok or (block~=nil and not safeTable(block)) then return nil,nil,"Layout unreadable" end
                            if block then
                                local catOK,cat=observed(block,"category")
                                if not catOK or (cat~=nil and not S.number(cat)) then return nil,nil,"Layout unreadable" end
                                if cat~=nil then category=cat end
                            end
                        end
                        -- Copy only public fields used by our renderer; do not
                        -- mutate the native record or the active layout.
                        byID[cid]={category=category,spellID=field(info,"spellID"),
                            overrideSpellID=field(info,"overrideSpellID"),linkedSpellIDs=field(info,"linkedSpellIDs"),
                            isKnown=field(info,"isKnown"),isInvisible=field(info,"isInvisible"),charges=field(info,"charges")}
                        defaultOrder[#defaultOrder+1]=cid
                    end
                end
            end
        end
    end
    if #defaultOrder==0 then return nil,nil,"Static API unavailable" end
    local ordered,used={},{}
    if order then
        if #order>4096 then return nil,nil,"Layout unreadable" end
        for _,cid in ipairs(order) do
            if not id(cid) then return nil,nil,"Layout unreadable" end
            -- Skip stale spell IDs without changing Blizzard's saved list.
            if byID[cid] and not used[cid] then ordered[#ordered+1]=cid;used[cid]=true end
        end
    end
    for _,cid in ipairs(defaultOrder) do
        if not used[cid] then ordered[#ordered+1]=cid;used[cid]=true end
    end
    return ordered,byID,active and "Active layout" or "Default layout"
end
local function selectedLayout(o)
    local C=Enum and Enum.CooldownViewerCategory
    if not C or not C_CooldownViewer then return nil,"No CDM API","Unavailable" end
    local cat={}
    if o.essential and S.number(C.Essential) then cat[#cat+1]={C.Essential,false} end
    if o.utility and S.number(C.Utility) then cat[#cat+1]={C.Utility,false} end
    if o.buffs and S.number(C.TrackedBuff) then cat[#cat+1]={C.TrackedBuff,true} end
    if #cat==0 then return {},"No selected spells","No categories" end
    -- Forever's settings frame creates and initializes its own provider.
    -- The similarly named global is merely a separate mixin instance in
    -- this client and can remain dirty indefinitely. Prefer the actual owner.
    local p=safeObject(CooldownViewerSettings) and read(CooldownViewerSettings.GetDataProvider,CooldownViewerSettings)
    if not safeTable(p) then p=CooldownViewerDataProvider end
    local ordered,byID,origin
    if safeTable(p) and read(p.IsDirty,p)==false and read(p.IsLayoutUpdateQueued,p)~=true then
        local d=read(p.GetDisplayData,p)
        ordered,byID=field(d,"orderedCooldownIDs"),field(d,"cooldownInfoByID")
        if safeTable(ordered) and safeTable(byID) and #ordered>0 then origin="Blizzard cache" end
    end
    if not origin then
        ordered,byID,origin=directLayout(p,C)
        if not ordered then return nil,"Waiting for Blizzard CDM",origin end
    end
    if not safeTable(ordered) or not safeTable(byID) or #ordered>4096 then return nil,"Unavailable","Layout unreadable" end
    local result={}
    for _,c in ipairs(cat) do
        for _,cid in ipairs(ordered) do
            if id(cid) then
                local info=byID[cid]
                local invisible=field(info,"isInvisible")
                local visible=invisible==false or (invisible==true and S.plain(CDM_HIDE_INVISIBLE_ITEMS) and CDM_HIDE_INVISIBLE_ITEMS==false)
                if field(info,"category")==c[1] and field(info,"isKnown")==true and visible then
                    local base,override=field(info,"spellID"),field(info,"overrideSpellID")
                    local chosen=id(override) and override or id(base) and base
                    if chosen then
                        local aliases={}
                        if id(base) then aliases[base]=true end
                        if id(override) then aliases[override]=true end
                        local linked=field(info,"linkedSpellIDs")
                        if safeTable(linked) and #linked<=64 then
                            for _,a in ipairs(linked) do if id(a) then aliases[a]=true end end
                        end
                        result[#result+1]={id=chosen,base=base,override=id(override) and override or nil,
                            aliases=aliases,buff=c[2],charges=field(info,"charges")==true}
                    end
                end
            end
        end
    end
    return result,"Ready",origin
end
local function matches(a,b)
    for spell in pairs(a) do if b[spell] then return true end end
    return false
end
local function rowAliases(r,buff)
    local a={}
    if buff then
        for _,spell in ipairs(r.aura or {}) do a[spell]=true end
        if id(r.core) and r.aura then a[r.core]=true end
    elseif r.ready or r.key=="riposte" then
        for _,spell in ipairs(r.ids or {}) do a[spell]=true end
        if id(S.ids[r.key]) then a[S.ids[r.key]]=true end
    end
    return a
end
local function getGlyph(e)
    local found,preferred
    for _,r in ipairs(S.rows) do
        if matches(e.aliases,rowAliases(r,e.buff)) then
            local key=S:ArtKey(r)
            -- Existing original catalog names also identify valid artwork;
            -- verify against the artwork table rather than guessing file paths.
            if S.skinByID["glyph_"..key] then
                found=key
                if not e.buff and not e.override and id(S.ids[r.key]) then preferred=S.ids[r.key] end
                break
            end
        end
    end
    if preferred then e.id=preferred;e.aliases[preferred]=true end
    if found then
        local path="Interface\\AddOns\\FifthPoint\\textures\\identity\\glyph_"..found..".tga"
        return path,path:gsub("%.tga$","_glow.tga"),found
    end
    if e.id==14183 or e.aliases[14183] then
        local path="Interface\\AddOns\\FifthPoint\\textures\\identity\\glyph_premeditation.tga"
        return path,path:gsub("%.tga$","_glow.tga"),"premeditation"
    end
    local info=read(C_Spell and C_Spell.GetSpellInfo,e.id)
    local ico=field(info,"iconID")
    if not id(ico) then ico=read(C_Spell and C_Spell.GetSpellTexture,e.id) end
    if id(ico) or (S.plain(ico) and type(ico)=="string" and ico~="") then return ico end
end
local function hybridDuplicate(e)
    if e.buff then return false end
    for _,r in ipairs(S.rows) do
        local o=S.db[r.key]
        -- Preserve separate signature/native/target/finisher mechanics. A
        -- compact glyph whose own cooldown option is enabled and at least
        -- as permissive as this CDM row may remain in its manual position.
        -- Otherwise let CDM own the duplicate and fall back at runtime.
        if o and o.on and o.cooldown and r.compact and r.ready and not r.aura
            and not r.target and not r.finisher and not S.native[r.key]
            and not S:UsesSignature(r,o) and (not o.combatOnly or cfg().combatOnly)
            and matches(e.aliases,rowAliases(r,false)) then return true end
    end
    return false
end
function S:CDMSuppresses(key)
    local r=self.byKey[key]
    local o=self.db and self.db[key]
    if not cfg() or cfg().mode=="Manual" or self.demo or not canShow()
        or not r or not o or not r.compact or not r.ready or r.aura or self.native[key]
        or self:UsesSignature(r,o) then return false end
    for spell in pairs(rowAliases(r,false)) do if shownByID[spell] then return true end end
    return false
end
local function filtered(raw,o)
    local result,seen={},{}
    for _,e in ipairs(raw) do
        local icon,glow,key=getGlyph(e)
        if icon and not matches(e.aliases,seen) and (o.mode~="Hybrid" or not hybridDuplicate(e)) then
            e.icon,e.glow,e.key=icon,glow,key
            result[#result+1]=e
            for k in pairs(e.aliases) do seen[k]=true end
            if #result>=MAX_ICONS then break end
        end
    end
    return result
end
local function clearTimer(cd)
    if not cd then return end
    if type(cd.Clear)=="function" then pcall(cd.Clear,cd)
    elseif type(cd.SetCooldown)=="function" then pcall(cd.SetCooldown,cd,0,0) end
end
local function widget(fn,...)
    if type(fn)~="function" then return false end
    local ok,res=pcall(fn,...)
    return ok and S.plain(res) and res~=false
end
local function createRow()
    if rowFrame then return true end
    if Core.locked() then return false end
    local f=CreateFrame("Frame",nil,UIParent)
    f:SetFrameStrata("HIGH"); f:SetMovable(true);f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton");f:EnableMouse(false);f:Hide()
    local caption=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    S:LocalizeFont(caption)
    caption:SetPoint("TOP",f,"BOTTOM",0,-3);caption:Hide();f.caption=caption
    f:SetScript("OnDragStart",function(self)
        if not dragging and S.demo and cfg() and not cfg().locked and not Core.locked() then
            local ok=pcall(self.StartMoving,self)
            dragging=ok
        end
    end)
    f:SetScript("OnDragStop",function()
        stopDrag(true)
        S:RefreshCDM()
    end)
    rowFrame,pool=f,{}
    S.cdmFrame=f
    S.cdmIcons=pool
    return true
end
local function makeIcon(index)
    if pool[index] then return pool[index] end
    if Core.locked() then return end
    local f=CreateFrame("Frame",nil,rowFrame)
    f:EnableMouse(false)
    local tex=f:CreateTexture(nil,"ARTWORK")
    tex:SetAllPoints(f);tex:SetBlendMode("BLEND")
    local glow=f:CreateTexture(nil,"OVERLAY")
    glow:SetAllPoints(f);glow:SetBlendMode("ADD");glow:Hide()
    local dot=f:CreateTexture(nil,"OVERLAY")
    dot:SetSize(5,2);dot:SetPoint("TOP",f,"BOTTOM",0,-1);dot:SetColorTexture(1,.79,.34,1);dot:Hide()
    local label=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    label:SetPoint("TOP",f,"BOTTOM",0,-2);label:Hide()
    local ok,cd=pcall(CreateFrame,"Cooldown",nil,f,"CooldownFrameTemplate")
    if not ok then ok,cd=pcall(CreateFrame,"Cooldown",nil,f) end
    if ok and cd then
        cd:SetAllPoints(f)
        widget(cd.SetDrawSwipe,cd,false);widget(cd.SetDrawEdge,cd,false);widget(cd.SetDrawBling,cd,false)
        widget(cd.SetHideCountdownNumbers,cd,false)
    else cd=nil end
    local item={frame=f,tex=tex,glow=glow,dot=dot,label=label,cd=cd}
    pool[index]=item
    return item
end
layout=function()
    if not rowFrame or Core.locked() then return false end
    local o=cfg()
    local count=#entries
    if count==0 then return false end
    local cols=math.min(o.columns,count)
    local size,spacing,pad=o.size,o.spacing,o.timer and 12 or 0
    local rows=math.ceil(count/cols)
    local width=cols*size+(cols-1)*spacing
    local height=(rows-1)*(size+spacing+pad)+size+pad
    local fit=math.min(1,math.max(1,UIParent:GetWidth()-20)/width,math.max(1,UIParent:GetHeight()-20)/height)
    -- Keep even unusual 48x1 configurations on-screen without changing
    -- saved preferences or moving third-party/Blizzard frames.
    size,spacing,pad=size*fit,spacing*fit,pad*fit
    local w=cols*size+(cols-1)*spacing
    local pitch=size+spacing+pad
    local h=(rows-1)*pitch+size+pad
    local x=math.max(-(UIParent:GetWidth()-w)/2,math.min((UIParent:GetWidth()-w)/2,o.x))
    local y=math.max(-(UIParent:GetHeight()-h)/2,math.min((UIParent:GetHeight()-h)/2,o.y))
    rowFrame:ClearAllPoints();rowFrame:SetSize(w,h)
    rowFrame:SetPoint("CENTER",UIParent,"CENTER",x,y)
    for i,e in ipairs(entries) do
        local item=makeIcon(i)
        if not item then return false end
        item.e=e
        item.frame:ClearAllPoints()
        item.frame:SetSize(size,size)
        local r=math.floor((i-1)/cols)
        local inRow=math.min(cols,count-r*cols)
        local column=(i-1)%cols
        item.frame:SetPoint("TOP",rowFrame,"TOP",(column-(inRow-1)/2)*(size+spacing),-r*pitch)
        item.tex:SetTexture(e.icon)
        if e.glow then item.glow:SetTexture(e.glow);item.glow:SetVertexColor(.95,.62,.18,1) end
        if item.cd then
            widget(item.cd.SetHideCountdownNumbers,item.cd,not o.timer)
            local fs=read(item.cd.GetCountdownFontString,item.cd)
            if fs then
                widget(fs.ClearAllPoints,fs);widget(fs.SetPoint,fs,"TOP",item.frame,"BOTTOM",0,-2)
                widget(fs.SetFont,fs,STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",math.max(10,math.min(20,size*.36)),"OUTLINE")
                widget(fs.SetTextColor,fs,1,.95,.8,1)
            end
        end
        item.frame:Show()
    end
    for i=count+1,#pool do
        local item=pool[i];item.e=nil;clearTimer(item.cd);item.frame:Hide()
    end
    return true
end
local function durationRemaining(obj)
    if not obj then return nil end
    local remaining=read(obj.GetRemainingDuration,obj)
    if S.number(remaining) then return math.max(0,remaining) end
end
local function cooldownData(e,gcdEvent)
    local api=C_Spell
    if not api then return "unknown" end
    local info=read(api.GetSpellCooldown,e.id)
    local charge=e.charges and read(api.GetSpellCharges,e.id) or nil
    local cur,max=field(charge,"currentCharges"),field(charge,"maxCharges")
    if S.number(max) and max>1 and S.number(cur) and cur>0 then
        -- A charge is available; don't dim the icon merely for recharging.
        if field(info,"isEnabled")==true then return "ready" end
    end
    local isCharge=S.number(max) and max>1
    local obj
    if isCharge and field(charge,"isActive")==true then obj=read(api.GetSpellChargeDuration,e.id)
    else obj=read(api.GetSpellCooldownDuration,e.id,true) end
    local enabledState=field(info,"isEnabled")
    if enabledState==false then return "unknown" end
    if enabledState~=true then return "unknown",obj end
    local rem=durationRemaining(obj)
    if rem~=nil then
        if rem==0 then return "ready" end
        if isCharge and not S.number(cur) then return "unknown",obj end
        return "cooldown",obj
    end
    if obj and read(obj.IsZero,obj)==true then return "ready" end
    if field(info,"isActive")==false and not isCharge then e.confirmed=nil;return "ready" end
    local start,duration,rate
    if isCharge then
        start,duration,rate=field(charge,"cooldownStartTime"),field(charge,"cooldownDuration"),field(charge,"chargeModRate")
    else
        start,duration,rate=field(info,"startTime"),field(info,"duration"),field(info,"modRate")
    end
    local knownState
    if not isCharge and gcdEvent then
        local onGCD=field(info,"isOnGCD")
        if onGCD==true then knownState="ready"
        elseif onGCD==false and field(info,"isActive")==true then knownState="cooldown" end
    elseif isCharge and S.number(cur) and cur==0 then knownState="cooldown" end
    if S.number(start) and S.number(duration) and duration>0 and start>0 then
        local mod=S.number(rate) and rate>0 and rate or 1
        if (start+duration/mod)<=GetTime() then e.confirmed=nil;return "ready" end
        -- The GCD flag is reliable only in SPELL_UPDATE_COOLDOWN. Reuse an
        -- event's classification solely while the actual readable timing
        -- parameters remain identical. No estimated or cast-based timers.
        if knownState then e.confirmed={start=start,duration=duration,rate=mod,state=knownState} end
        local old=e.confirmed
        if not knownState and old and old.start==start and old.duration==duration and old.rate==mod then
            knownState=old.state
        end
        if knownState=="ready" then return "ready" end
        if knownState=="cooldown" or (obj and read(obj.IsZero,obj)==false) then
            return "cooldown",obj,start,duration,mod
        end
    end
    if knownState=="ready" then return "ready" end
    if knownState=="cooldown" and obj then return "cooldown",obj end
    if obj then return "unknown",obj end
    return "unknown"
end
local function buffData(e)
    local api=C_UnitAuras
    if not api or type(api.GetPlayerAuraBySpellID)~="function" then return "unknown" end
    local allReadable=true
    for spell in pairs(e.aliases) do
        local secret=read(C_Secrets and C_Secrets.ShouldSpellAuraBeSecret,spell)
        local globallyReadable=read(C_Secrets and C_Secrets.ShouldAurasBeSecret)==false
        if secret==true then
            allReadable=false
        else
            -- Missing unverified predicates must not be interpreted as a
            -- missing aura (including instance restrictions out of combat).
            if secret~=false and not globallyReadable then allReadable=false end
            local ok,a=pcall(api.GetPlayerAuraBySpellID,spell)
            if not ok or not S.plain(a) then allReadable=false
            elseif safeTable(a) then
                local instance=field(a,"auraInstanceID")
                local obj=id(instance) and read(api.GetAuraDuration,"player",instance) or nil
                if obj then return "active",obj end
                local expiration,duration=field(a,"expirationTime"),field(a,"duration")
                if S.number(expiration) and S.number(duration) and duration>0 and expiration>GetTime() then
                    return "active",nil,expiration-duration,duration,1
                end
                return "active"
            end
        end
    end
    return allReadable and "inactive" or "unknown"
end
local function applyTimer(item,obj,start,duration,rate)
    if not item.cd or not cfg().timer then clearTimer(item.cd);return false end
    if obj and widget(item.cd.SetCooldownFromDurationObject,item.cd,obj,true) then return true end
    if S.number(start) and S.number(duration) and duration>0 and S.number(rate) then
        if widget(item.cd.SetCooldown,item.cd,start,duration,rate) then return true end
    end
    -- Never leave an old timer running after a restricted read failed.
    clearTimer(item.cd)
    return false
end
function S:UpdateCDM(gcdEvent)
    if updating or refreshing then return end
    if not canShow() or not rowFrame or #entries==0 or not pool then hide(true);return end
    local o=cfg()
    if dragging and (not self.demo or o.locked or Core.locked()) then stopDrag(false) end
    if positionDirty then
        -- An interrupted preview drag may have temporarily displaced the row.
        -- Wait until out of combat to re-anchor; manual cues stay available.
        if Core.locked() or not layout() then hide(true);return end
        positionDirty=false
    end
    updating=true
    local displayed={}
    local preview=self.demo~=nil
    rowFrame:SetAlpha(Core.db.alert.opacity or 1)
    rowFrame:EnableMouse(preview and not o.locked)
    rowFrame.caption:SetShown(preview)
    if preview then rowFrame.caption:SetText(self:L("Cooldowns preview")) end
    rowFrame:Show()
    for i,e in ipairs(entries) do
        local item=pool[i]
        if item and item.e==e then
            local state,obj,start,duration,rate
            if preview then state=i%3==0 and "cooldown" or "ready"
            elseif e.buff then state,obj,start,duration,rate=buffData(e)
            else state,obj,start,duration,rate=cooldownData(e,gcdEvent) end
            local lit=state=="ready" or state=="active"
            local dim=state=="cooldown" or state=="inactive" or state=="unknown"
            item.tex:SetDesaturated(dim)
            item.tex:SetVertexColor(1,1,1,lit and 1 or (state=="unknown" and .55 or .48))
            item.glow:SetShown(o.readyGlow and lit and e.glow~=nil)
            item.glow:SetAlpha(o.readyGlow and lit and .45 or 0)
            item.dot:SetShown(o.readyGlow and lit and e.glow==nil)
            local timerOK=false
            item.label:Hide()
            if preview then
                clearTimer(item.cd)
                if state=="cooldown" and o.timer then item.label:SetText("12s");item.label:Show() end
            elseif state~="ready" and state~="inactive" then
                timerOK=applyTimer(item,obj,start,duration,rate)
                -- If native rendering is unavailable, plain seconds alone
                -- are a valid fallback; do not manufacture a countdown.
                if not timerOK and o.timer then
                    local seconds=durationRemaining(obj)
                    if seconds==nil and S.number(start) and S.number(duration) and S.number(rate) then
                        seconds=math.max(0,start+duration/rate-GetTime())
                    end
                    if S.number(seconds) and seconds>0 then
                        item.label:SetText(self:TimerText(seconds));item.label:Show();timerOK=true
                    end
                end
            else clearTimer(item.cd) end
            -- Suppression is only for an actual operational readiness row;
            -- unknown / restricted state or failed timing never hides manual.
            if not preview and not e.buff and (state=="ready" or (state=="cooldown" and (not o.timer or timerOK))) then
                for k in pairs(e.aliases) do displayed[k]=true end
            end
        end
    end
    updating=false
    setShownByID(displayed,true)
end
local function listSignature(list,o)
    local t={o.mode,tostring(o.essential),tostring(o.utility),tostring(o.buffs),
        tostring(o.size),tostring(o.spacing),tostring(o.columns),tostring(o.x),tostring(o.y),tostring(o.timer)}
    for _,e in ipairs(list) do
        t[#t+1]=tostring(e.id);t[#t+1]=e.buff and "b" or "c";t[#t+1]=tostring(e.icon);t[#t+1]=tostring(e.charges)
        local ids={}
        for k in pairs(e.aliases) do ids[#ids+1]=k end
        table.sort(ids);t[#t+1]=table.concat(ids,",")
    end
    return table.concat(t,":")
end
function S:RefreshCDM()
    if updating or refreshing then return end
    local o=cfg()
    if not o or o.mode=="Manual" then
        entries={};status="Manual";source="Manual";signature=nil;hide(true);statusUI();return
    end
    if Core.locked() then self:UpdateCDM();return end
    refreshing=true
    local raw,reason,origin=selectedLayout(o)
    source=origin or "Unavailable"
    if not raw then
        entries={};status=reason;signature=nil;refreshing=false;hide(true);statusUI();return
    end
    local list=filtered(raw,o)
    local nextKey=listSignature(list,o)
    if #list==0 then
        entries={};status="No selected spells";signature=nil;refreshing=false;hide(true);statusUI();return
    end
    if not createRow() then
        status="Unavailable";entries={};signature=nil;refreshing=false;hide(true);statusUI();return
    end
    if dragging and (not self.demo or o.locked) then stopDrag(false) end
    if signature~=nextKey or positionDirty then
        if dragging then stopDrag(false) end
        entries=list
        if not layout() then
            status="Unavailable";entries={};signature=nil;refreshing=false;hide(true);statusUI();return
        end
        signature=nextKey;positionDirty=false
    end
    status="Ready";refreshing=false
    self:UpdateCDM()
    statusUI()
end
-- Self-contained lifecycle; nothing is hooked or written on Blizzard/EUI.
-- The modest out-of-combat poll catches saved layout edits without calling
-- internal layout rebuild functions or relying on undocumented event names.
local event=CreateFrame("Frame")
local function register(name)
    if C_EventUtils and read(C_EventUtils.IsEventValid,name)==true then pcall(event.RegisterEvent,event,name) end
end
for _,name in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
    "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","SPELLS_CHANGED","PLAYER_TALENT_UPDATE",
    "COOLDOWN_VIEWER_DATA_LOADED","COOLDOWN_VIEWER_TABLE_HOTFIXED","COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED",
    "SPELL_UPDATE_COOLDOWN","SPELL_UPDATE_CHARGES","SPELL_UPDATE_USABLE","UNIT_AURA"}) do register(name) end
event:SetScript("OnEvent",function(_,name,unit)
    if not cfg() or cfg().mode=="Manual" then return end
    if name=="PLAYER_DEAD" then hide(false)
    elseif name=="SPELL_UPDATE_COOLDOWN" then S:UpdateCDM(true)
    elseif name=="SPELL_UPDATE_CHARGES" or name=="SPELL_UPDATE_USABLE" then S:UpdateCDM()
    elseif name=="UNIT_AURA" then
        if S.plain(unit) and unit=="player" and cfg().buffs then S:UpdateCDM() end
    elseif name=="PLAYER_REGEN_DISABLED" then S:UpdateCDM()
    else S:RefreshCDM() end
end)
local elapsed=0
event:SetScript("OnUpdate",function(_,dt)
    if not cfg() or cfg().mode=="Manual" or not S.number(dt) then elapsed=0;return end
    elapsed=elapsed+dt
    local interval=Core.locked() and .5 or ((source=="Active layout" or source=="Default layout") and 2 or 1)
    if elapsed<interval then return end
    elapsed=0
    if Core.locked() then S:UpdateCDM() else S:RefreshCDM() end
end)
