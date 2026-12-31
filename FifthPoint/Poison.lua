local _,Core=...
local S=Core.Signals
if not S then return end
local function flag(v,d) if type(v)=="boolean" then return v end return d end
local function clamp(v,d,lo,hi)
    if type(v)~="number" or v~=v or v==math.huge or v==-math.huge then return d end
    return math.max(lo,math.min(hi,math.floor(v+.5)))
end
function S:PoisonSettings(old)
    old=type(old)=="table" and old or {}
    return {on=flag(old.on,false),combatOnly=flag(old.combatOnly,false),labels=flag(old.labels,true),pulse=flag(old.pulse,true),
        locked=flag(old.locked,true),size=clamp(old.size,40,16,96),alpha=clamp(old.alpha,100,5,100),
        x=clamp(old.x,230,-8192,8192),y=clamp(old.y,-185,-8192,8192)}
end
-- Forever 1.60.1 SpellItemEnchantment IDs, not localized tooltip names.
-- Known Rogue poison families; unknown active imbues are not treated as missing.
local poisons={}
for _,id in ipairs({323,324,325,623,624,625,7,8,626,627,2630,703,704,705,706,35,23,643,22,603}) do poisons[id]=true end
-- Known nonpoison weapon enhancements: sharpening/weight stones and oils.
-- Do not infer identity from Temporary vs Imbue; native type mapping of the
-- individual poisons is not confirmed on 71619, so unknown IDs stay unknown.
local nonpoisons={}
for _,id in ipairs({13,14,19,20,21,25,26,39,40,483,1643,2629,2684,2685}) do nonpoisons[id]=true end
local function readable(t)
    return S.plain(t) and type(t)=="table" and
        (type(canaccesstable)~="function" or Core:Read(canaccesstable,t)==true)
end
local function missing(inventorySlot,weaponSlot)
    local item=Core:Read(GetInventoryItemID,"player",inventorySlot)
    if not S.number(item) or item<=0 then return false end
    if not C_Item or type(C_Item.GetItemInfoInstant)~="function" or type(C_Item.GetWeaponEnchantInfo)~="function" then return false end
    local ok,_,_,_,loc,_,class=pcall(C_Item.GetItemInfoInstant,item)
    if not ok or not S.plain(loc) or not S.number(class) or class~=2 then return false end
    if loc~="INVTYPE_WEAPON" and loc~="INVTYPE_WEAPONMAINHAND" and loc~="INVTYPE_WEAPONOFFHAND" then return false end
    local records=Core:Read(C_Item.GetWeaponEnchantInfo,weaponSlot)
    if not readable(records) then return false end
    local unknown=false
    local count=0
    for _,record in pairs(records) do
        count=count+1
        if count>16 then return false end
        if not readable(record) or not S.plain(record.hasEnchant) or type(record.hasEnchant)~="boolean" then unknown=true
        elseif record.hasEnchant then
            local kind,id,time=record.enchantType,record.enchantID,record.timeLeft
            if not S.number(kind) then unknown=true
            elseif kind~=Enum.ItemEnchantType.Permanent then
                if not S.number(time) then unknown=true
                elseif time>0 then
                    if S.number(id) and poisons[id] then return false end
                    if not S.number(id) or not nonpoisons[id] then unknown=true end
                end
            end
        end
    end
    return not unknown
end
local f=CreateFrame("Frame",nil,UIParent)
f:Hide()
f:SetFrameStrata("HIGH")
f:SetMovable(true)
f:SetClampedToScreen(true)
f:RegisterForDrag("LeftButton")
local tex=f:CreateTexture(nil,"ARTWORK")
tex:SetAllPoints()
tex:SetTexture("Interface/AddOns/FifthPoint/textures/poison/ampoule_3c.tga")
local mhTag=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
local ohTag=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
for _,tag in ipairs({mhTag,ohTag}) do
    S:LocalizeFont(tag,true)
    tag:SetTextColor(1,.90,.70)
    tag:SetText("")
end
-- Keep the two weapon labels in fixed, corresponding screen positions.
mhTag:SetPoint("RIGHT",f,"LEFT",-3,0)
ohTag:SetPoint("LEFT",f,"RIGHT",3,0)
S.poisonFrame=f
S.poisonTexture=tex
S.poisonMHText,S.poisonOHText=mhTag,ohTag
local function cfg()return S.db and S.db.poison end
local function preview()
    return S.demo and (S.poisonPreview or S.demo=="all" or (S.demo=="enabled" and cfg().on))
end
local function editable()
    return preview() and not cfg().locked and not S.inCombat and not Core.locked()
end
local function bound(x,y)
    local o=cfg()
    -- Reserve room for both side labels at either screen edge, even if
    -- only one weapon is currently missing its coating.
    local mx=math.max(0,UIParent:GetWidth()/2-o.size/2-(o.labels and 28 or 0))
    local my=math.max(0,UIParent:GetHeight()/2-o.size/2)
    return clamp(x,0,-mx,mx),clamp(y,0,-my,my)
end
function S:FinishPoisonDrag()
    if not self.poisonDragging then return end
    self.poisonDragging=nil
    f:StopMovingOrSizing()
    local x,y=f:GetCenter()
    local cx,cy=UIParent:GetCenter()
    if S.number(x) and S.number(y) and S.number(cx) and S.number(cy) then
        x,y=self:CanvasSnap(x-cx,y-cy)
        cfg().x,cfg().y=bound(x,y)
    end
end
function S:CanvasPlacePoison(side)
    if not self.canvasActive or not editable() or side=="Pair" then return end
    self:FinishDrag()
    cfg().x,cfg().y=bound(self:CanvasPoint(side))
    self:Apply()
end
f:SetScript("OnDragStart",function()
    if not editable() or S.poisonDragging or S.dragging or S.comboDragging or S.haloDragging then return end
    S.poisonDragging=true
    f:StartMoving()
end)
f:SetScript("OnDragStop",function() S:FinishPoisonDrag();S:Apply() end)
function S:UpdatePoison()
    local o=cfg()
    if not o then return end
    local showPreview=preview() and not self.inCombat and not Core.locked()
    local mh,oh=false,false
    if showPreview then mh,oh=true,true
    elseif not self.demo and o.on and Core.db.alert.enabled and (not o.combatOnly or self.inCombat)
        and Core:Read(UnitIsDeadOrGhost,"player")==false and not self:ResourcePanelOpen() then
        -- Classic Forever poisons are consumables from level 20; stock is
        -- not an eligibility requirement (empty bags still need a reminder).
        local level=Core:Read(UnitLevel,"player")
        if S.number(level) and level>=20 and Enum and Enum.WeaponSlot and Enum.ItemEnchantType then
            mh=missing(16,Enum.WeaponSlot.MainHand)
            oh=missing(17,Enum.WeaponSlot.OffHand)
        end
    end
    self.poisonMissingMH,self.poisonMissingOH=mh,oh
    if not self.poisonDragging then
        f:ClearAllPoints()
        f:SetPoint("CENTER",UIParent,"CENTER",bound(o.x,o.y))
        f:SetSize(o.size,o.size)
    end
    mhTag:SetText(o.labels and mh and "MH" or "")
    ohTag:SetText(o.labels and oh and "OH" or "")
    if not (mh or oh) then f:Hide();f:EnableMouse(false);return end
    f:SetAlpha(o.alpha/100*Core.db.alert.opacity)
    f:EnableMouse(not not editable())
    f:Show()
end
local ticker=CreateFrame("Frame")
local scan,pulse=0,0
ticker:SetScript("OnUpdate",function(_,dt)
    if not Core.started or not cfg() or (not cfg().on and not S.poisonPreview and S.demo~="all") then return end
    scan=scan+dt
    if scan>=1 then scan=0;S:UpdatePoison() end
    pulse=pulse+dt
    if pulse>=.08 then
        pulse=0
        if f:IsShown() then
            local o=cfg()
            f:SetAlpha(o.alpha/100*Core.db.alert.opacity*(o.pulse and (.84+.16*math.cos(GetTime()*3)) or 1))
        end
    end
end)
