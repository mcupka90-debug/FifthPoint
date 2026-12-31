local _,Core=...
local S=Core.Signals
if not S then return end

-- Independent 2D screen-space resource display. No world anchor, no
-- protected frame or CVar mutations, and no inferred energy values.
S.haloThicknesses={"Thin","Regular","Bold"}
local art={Thin="thin",Regular="regular",Bold="bold"}
S.haloStyles={"Low Profile","Blade Crescent","Ground Sweep","Double Trace"}
local styles={["Low Profile"]="low",["Blade Crescent"]="blade",["Ground Sweep"]="ground",["Double Trace"]="double"}
local defaultStyle="Blade Crescent"
local function artKey(style,thickness) return (styles[style] or styles[defaultStyle]).."_"..(art[thickness] or art.Regular) end
local function valid(n,d,lo,hi)
    if type(n)~="number" or n~=n or n==math.huge or n==-math.huge then return d end
    return math.max(lo,math.min(hi,math.floor(n+.5)))
end
local function flag(old,key,default)
    if type(old[key])=="boolean" then return old[key] end
    return default
end
function S:HaloSettings(old)
    if type(old)~="table" then old={} end
    local thickness=art[old.thickness] and old.thickness or "Regular"
    local style=styles[old.style] and old.style or defaultStyle
    return {on=flag(old,"on",false),stealth=flag(old,"stealth",false),showNumber=flag(old,"showNumber",true),
        locked=flag(old,"locked",true),x=valid(old.x,0,-8192,8192),y=valid(old.y,-80,-8192,8192),
        width=valid(old.width,236,80,600),height=valid(old.height,100,30,260),thickness=thickness,style=style}
end

local f=CreateFrame("Frame",nil,UIParent)
f:Hide()
f:SetMovable(true)
f:SetClampedToScreen(true)
f:SetFrameStrata("MEDIUM")
f:EnableMouse(false)
f:RegisterForDrag("LeftButton")
local ring=f:CreateTexture(nil,"ARTWORK")
ring:SetBlendMode("BLEND")
ring:SetAllPoints(f)
local value=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
value:Hide()
local caption=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    S:LocalizeFont(caption)
caption:SetPoint("TOP",f,"BOTTOM",0,-6)
caption:Hide()
S.haloFrame,S.haloTexture,S.haloNumber,S.haloCaption=f,ring,value,caption

-- Compact two-cell sheet: empty track and full thumbnail. Both gameplay
-- renderers share the same 32 antialiased gold slices, saving ~190 MB of
-- extracted media compared with separate percentage atlases for every style.
function S:HaloArt(percent,thickness,style)
    local slot=percent==100 and 1 or 0
    local l,t=(slot*256+10)/512,14/128
    return "Interface\\AddOns\\FifthPoint\\textures\\halo\\halo_"..artKey(style,thickness).."_base.tga",
        l,l+236/512,t,t+100/128
end
local function group(self)
    return self.demo=="enabled" or self.demo=="all"
end
local function editable(self)
    return self.db and self.db.halo.on and not self.db.halo.locked and group(self) and
        not self.inCombat and not Core.locked()
end
local function dimensions(o)
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
    local w,h=math.min(o.width,sw),math.min(o.height,sh)
    return w,h,math.max(0,(sw-w)/2),math.max(0,(sh-h)/2)
end
local function clampPosition(o,x,y)
    local _,_,mx,my=dimensions(o)
    o.x=math.floor(math.max(-mx,math.min(mx,x))+.5)
    o.y=math.floor(math.max(-my,math.min(my,y))+.5)
end
function S:FinishEnergyHaloDrag()
    if not self.haloDragging then return end
    self.haloDragging=nil
    self.haloLayoutKey=nil
    f:StopMovingOrSizing()
    local x,y=f:GetCenter()
    local cx,cy=UIParent:GetCenter()
    if self.number(x) and self.number(y) and self.number(cx) and self.number(cy) then
        local px,py=self:CanvasSnap(x-cx,y-cy)
        clampPosition(self.db.halo,px,py)
    end
end
function S:CanvasPlaceEnergyHalo(side)
    if not self.canvasActive or not editable(self) then return end
    self:FinishDrag()
    local x,y=self:CanvasPoint(side)
    clampPosition(self.db.halo,x,y)
    self.haloLayoutKey=nil
    self:Apply()
end
f:SetScript("OnDragStart",function()
    if not editable(S) or S.haloDragging or S.comboDragging or S.poisonDragging or S.dragging then return end
    S.haloDragging=true
    f:StartMoving()
end)
f:SetScript("OnDragStop",function()
    S:FinishEnergyHaloDrag()
    S:Apply()
end)
-- Native 32-slice renderer for restricted power. Curves are evaluated by
-- UnitPowerPercent, and their returned (possibly secret) opacity is passed
-- directly to the documented SetAlpha UI sink. Never inspect a secret alpha,
-- read it back, derive a number, or select a texture based on a secret.
local SLICE_COUNT=32
local nativeSlices,nativeCurves={},nil
S.haloNativeSlices=nativeSlices
local function hideNative()
    for _,slice in ipairs(nativeSlices) do slice:Hide() end
end
local function initializeSlices()
    for i=1,SLICE_COUNT do
        if not nativeSlices[i] then
            local slice=f:CreateTexture(nil,"OVERLAY")
            slice:SetBlendMode("BLEND")
            slice:SetAllPoints(f)
            slice:Hide()
            nativeSlices[i]=slice
        end
    end
end
local function initializeNative()
    if nativeCurves then return true end
    if type(UnitPowerPercent)~="function" or not C_CurveUtil or type(C_CurveUtil.CreateCurve)~="function" then return false end
    local ok,curves=pcall(function()
        local result={}
        for i=1,SLICE_COUNT do
            local c=C_CurveUtil.CreateCurve()
            local lo,hi=(i-1)/SLICE_COUNT,i/SLICE_COUNT
            -- Default numeric curve is linear and clamps outside its points.
            -- One fractional slice fades in, while complete slices are gold.
            if lo>0 then c:AddPoint(0,0) end
            c:AddPoint(lo,0);c:AddPoint(hi,1)
            if hi<1 then c:AddPoint(1,1) end
            result[i]=c
        end
        return result
    end)
    if not ok then return false end
    nativeCurves=curves
    return true
end
local function nativeArt(self,thickness,style)
    local key=artKey(style,thickness)
    if self.haloNativeArt==key then return end
    local path="Interface\\AddOns\\FifthPoint\\textures\\halo\\halo_"..key.."_native.tga"
    for i,slice in ipairs(nativeSlices) do
        local slot=i-1
        local l,t=(slot%8*256+10)/2048,(math.floor(slot/8)*128+14)/512
        slice:SetTexture(path);slice:SetTexCoord(l,l+236/2048,t,t+100/512)
    end
    self.haloNativeArt=key
end
local function nativeFill(self,thickness,style)
    if not initializeNative() then return false end
    initializeSlices()
    nativeArt(self,thickness,style)
    for i,slice in ipairs(nativeSlices) do
        local ok,alpha=pcall(UnitPowerPercent,"player",3,false,nativeCurves[i])
        if not ok then hideNative();return false end
        -- Only public results can be checked numerically. Secret results
        -- flow to the UI opacity sink without comparison or conversion.
        if not issecretvalue(alpha) and (not self.number(alpha) or alpha<0 or alpha>1) then hideNative();return false end
        if not pcall(slice.SetAlpha,slice,alpha) then hideNative();return false end
        slice:Show()
    end
    return true
end
-- Readable energy uses the same art, with a precise public fraction and
-- one fading boundary slice. There is no dependency on native curve APIs
-- in readable or preview mode, and no secret value is passed here.
local function readableFill(self,fraction,thickness,style)
    initializeSlices()
    nativeArt(self,thickness,style)
    local key=tostring(fraction)..":"..artKey(style,thickness)
    if self.haloRenderKey==key and self.haloMode~="Native curves" then return end
    for i,slice in ipairs(nativeSlices) do
        local alpha=math.max(0,math.min(1,fraction*SLICE_COUNT-(i-1)))
        slice:SetAlpha(alpha)
        slice:SetShown(alpha>0)
    end
    self.haloRenderKey=key
end
local function hidden(self,reason)
    self.haloValue,self.haloMax,self.haloPercent=nil,nil,nil
    self.haloRenderKey=nil
    self.haloMode=reason or "Hidden"
    self.haloNativeAt=nil
    if f:IsShown() then f:EnableMouse(false);f:Hide();value:Hide();caption:Hide();hideNative() end
end
-- Raw results stay local to this function/renderer only. A secret may
-- be forwarded to the engine for display; not stored in addon state.
local function readEnergy(self)
    local pok,n=pcall(UnitPower,"player",3)
    local mok,maximum=pcall(UnitPowerMax,"player",3)
    if not pok or not mok then return nil,nil,nil,"Unavailable" end
    local nReadable,mReadable=self.number(n),self.number(maximum)
    if nReadable and mReadable then
        if maximum>0 and n>=0 and n<=maximum then return n,maximum,n,"Readable" end
        return nil,nil,nil,"Invalid"
    end
    -- Suppress malformed publicly readable values, but allow direct native
    -- UI rendering if the game actually marked power/max as secret.
    local ns,ms=issecretvalue(n),issecretvalue(maximum)
    if (ns or ms) and (ns or nReadable and n>=0) and (ms or mReadable and maximum>0) then
        return nil,nil,n,"Restricted"
    end
    return nil,nil,nil,"Unavailable"
end
local function stealthed()
    return Core:Read(IsStealthed)==true
end
local function setTrack(self,percent,thickness,style)
    local key=tostring(percent)..":"..artKey(style,thickness)
    if self.haloArtKey~=key then
        local path,l,r,t,b=self:HaloArt(percent,thickness,style)
        ring:SetTexture(path);ring:SetTexCoord(l,r,t,b)
        self.haloArtKey=key
    end
end
local function setupLayout(self,o)
    local w,h=dimensions(o)
    local layoutKey=table.concat({o.x,o.y,w,h},":")
    if self.haloLayoutKey==layoutKey then return end
    clampPosition(o,o.x,o.y)
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER",o.x,o.y)
    f:SetSize(w,h)
    value:ClearAllPoints()
    value:SetPoint("CENTER",f,"CENTER",0,-.46*h)
    local fontSize=math.max(10,math.min(36,math.floor(h*.16+.5)))
    value:SetFont("Fonts\\FRIZQT__.TTF",fontSize,"OUTLINE")
    value:SetTextColor(1,.90,.70)
    self.haloLayoutKey=table.concat({o.x,o.y,w,h},":")
end
local function showFrame(self,o,testing)
    caption:SetText(self:L("Energy Halo preview"))
    caption:SetShown(testing)
    f:SetAlpha(Core.db.alert.opacity)
    f:EnableMouse(editable(self))
    f:Show()
end
function S:UpdateEnergyHalo()
    if not self.db or not Core.db or not self.db.halo or self.haloDragging then return end
    local o=self.db.halo
    local testing=group(self)
    if not o.on then hidden(self,"Disabled");return end
    local n,maximum,raw,mode
    if testing then
        n,maximum=valid(self.haloSample,65,0,100),100
        raw,mode=n,"Preview"
    elseif self.demo then hidden(self,"Other preview");return
    elseif not Core.db.alert.enabled then hidden(self,"Global disabled");return
    elseif Core:Read(UnitIsDeadOrGhost,"player")~=false then hidden(self,"Not alive");return
    elseif self.inCombat or Core:Read(UnitAffectingCombat,"player")==true or (o.stealth and stealthed()) then
        n,maximum,raw,mode=readEnergy(self)
    else hidden(self,"Outside combat");return end
    local percent,fraction
    if n~=nil and maximum~=nil then
        self.haloValue,self.haloMax=n,maximum
        fraction=n/maximum
        percent=math.max(0,math.min(100,math.floor(fraction*100+.5)))
    elseif mode=="Restricted" or mode=="Unavailable" then
        self.haloValue,self.haloMax=nil,nil
        -- On builds where the percentage is public, use readable fill art.
        -- On restricted builds the native curve path handles it visually.
        local p=Core:Read(UnitPowerPercent,"player",3,false)
        if self.number(p) and p>=0 and p<=1 then
            fraction=p
            percent=math.floor(p*100+.5)
            mode="Native percent"
        end
    else hidden(self,mode);return end
    self.haloPercent=percent -- never a secret
    setupLayout(self,o)
    local native=percent==nil
    if native then
        -- Limit native rendering work for repeated game events, but refresh
        -- at least every heartbeat while enabled independently of other auras.
        local now=GetTime()
        if self.haloMode=="Native curves" and self.haloNativeAt and self.haloNativeArt==artKey(o.style,o.thickness) and
           now-self.haloNativeAt<.035 and f:IsShown() then return end
        if not nativeFill(self,o.thickness,o.style) then hidden(self,"Native unavailable");return end
        setTrack(self,0,o.thickness,o.style)
        self.haloNativeAt=now
        self.haloMode="Native curves"
        self.haloRenderKey=nil
    else
        self.haloNativeAt=nil
        setTrack(self,0,o.thickness,o.style)
        readableFill(self,fraction,o.thickness,o.style)
        self.haloMode=mode
    end
    if self.number(raw) then
        value:SetText(tostring(math.floor(raw)))
        value:SetShown(o.showNumber)
    elseif o.showNumber and issecretvalue(raw) and type(value.SetFormattedText)=="function" then
        -- Native formatting is an allowed secret-text display sink.
        local ok=pcall(value.SetFormattedText,value,"%d",raw)
        value:SetShown(ok)
    else value:Hide() end
    showFrame(self,o,testing)
end
-- An independent low-rate heartbeat keeps the optional Halo responsive even
-- if another addon's UI changes or an unrelated proc update aborts the common
-- path. It reads only the player's live native APIs; never touches other UI.
local ticker=CreateFrame("Frame",nil,UIParent)
local elapsed=0
ticker:SetScript("OnUpdate",function(_,dt)
    if not Core.started or not S.db or not S.db.halo or not S.db.halo.on or S.demo or S.haloDragging then return end
    elapsed=elapsed+dt
    if elapsed<.09 then return end
    elapsed=0
    S:UpdateEnergyHalo()
end)
