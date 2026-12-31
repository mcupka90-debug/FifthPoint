local _,Core=...
local S=Core.Signals
if not S then return end
-- Independent indicators on UIParent. Never hook, reparent, anchor to or
-- write into an action button. Only ordinary visible bar slots are eligible.
local slots={}
local alias={}
for _,key in ipairs({"ambush","garrote","shank","riposte"}) do
    for _,id in ipairs(S.byKey[key].ids) do alias[id]=key end
end
for id=462718,462723 do alias[id]="ambush" end
for id=462724,462730 do alias[id]="garrote" end
alias[24337]="ambush"
local function border()
    local f=CreateFrame("Frame",nil,UIParent)
    f:Hide()
    f:EnableMouse(false)
    f:SetFrameStrata("HIGH")
    for _,edge in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local t=f:CreateTexture(nil,"OVERLAY")
        t:SetColorTexture(1,.73,.12,.95)
        if edge=="TOP" or edge=="BOTTOM" then
            t:SetPoint(edge.."LEFT",0,0)
            t:SetPoint(edge.."RIGHT",0,0)
            t:SetHeight(2)
        else
            t:SetPoint("TOP"..edge,0,0)
            t:SetPoint("BOTTOM"..edge,0,0)
            t:SetWidth(2)
        end
    end
    return f
end
function S:FindBars()
    if Core.locked() then self.dirty=true;return end
    for _,item in ipairs(slots) do item.frame:Hide() end
    if not C_ActionBar or not C_ActionBar.GetSpell then return end
    local index=0
    for _,prefix in ipairs({"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton",
             "MultiBarRightButton","MultiBarLeftButton","MultiBar5Button","MultiBar6Button","MultiBar7Button"}) do
        for i=1,12 do
            local b=_G[prefix..i]
            if b and Core:Read(b.IsForbidden,b)==false then
                index=index+1
                local item=slots[index] or {frame=border()}
                item.button=b
                slots[index]=item
            end
        end
    end
    for i=#slots,index+1,-1 do slots[i]=nil end
end
local function place(item,show)
    local b=item.button
    if Core:Read(b.IsForbidden,b)~=false then return false end
    local action=b.action
    if not S.number(action) or action<=0 then return false end
    local spell=C_ActionBar.GetSpell(action)
    if not S.number(spell) or not show[alias[spell]] then return false end
    if Core:Read(b.IsVisible,b)~=true then return false end
    local x,y=b:GetCenter()
    local w,h=b:GetWidth(),b:GetHeight()
    local scale,base=b:GetEffectiveScale(),UIParent:GetEffectiveScale()
    if not (S.number(x) and S.number(y) and S.number(w) and S.number(h) and
        S.number(scale) and S.number(base) and base>0 and w>0 and h>0 and scale>0) then return false end
    local k=scale/base
    local f=item.frame
    f:ClearAllPoints()
    f:SetSize(w*k+4,h*k+4)
    f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x*k,y*k)
    return true
end
local last={}
function S:DrawGlows(rip,valid,refresh,shank)
    local g=Core.db.classes.ROGUE.glow
    local on=Core.db.glow.enabled and valid and not self.demo
    local ghost=on and self.ghostUntil and self.ghostUntil>GetTime()
    local show={
        riposte=not not (on and rip and g[14251][14251]),
        shank=not not (on and g[1329283][1329283] and shank),
        ambush=not not (ghost and self:Gate("ambush") and g[14278][8676] and self.ids.ambush),
        garrote=not not (ghost and self:Gate("garrote") and g[14278][703] and self.ids.garrote)
    }
    for k,v in pairs(show) do if last[k]~=v then refresh=true end end
    if not refresh and not self.barDirty then return end
    self.barDirty=false
    last=show
    for _,item in ipairs(slots) do
        local ok,lit=pcall(place,item,show)
        item.frame:SetShown(ok and lit or false)
    end
end
function S:GlowCast(id)
    if id==14278 then
        local untilTime=GetTime()+7
        self.ghostUntil=untilTime
        C_Timer.After(7,function()
            if S.ghostUntil==untilTime then S.ghostUntil=nil;S:CheckActions() end
        end)
    elseif alias[id]=="ambush" or alias[id]=="garrote" then self.ghostUntil=nil
    else return end
    self:CheckActions()
end
