-- Runs with full addon entrypoint simulation (test.lua).
return function(s,c,fire,step,setPoints,setTarget,secret)
    local p=s.db.combo
    local proc,stealth=false,false
    C_UnitAuras.GetAuraDataByIndex=function(unit,i,filter)
        if proc and unit=="player" and i==1 and filter=="HELPFUL" then
            return {spellId=1329285,name="Boot Knife"}
        end
    end
    IsStealthed=function()return stealth end
    local function cast(id) fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",id) end
    local function aura(v) proc=v;fire("UNIT_AURA","player") end
    local function clear()
        setTarget(false);setTarget(true);setPoints(0);aura(false);step(1)
    end
    local function tag(i)assert(s.comboRed[i],"missing red point "..i)end
    p.bootKnifeGained=true;p.emptyOutOfCombat=false;p.combatOnly=false;p.premed=true;p.premedGained=true
    clear();assert(not s.comboFrame:IsShown())
    stealth=true;fire("UPDATE_STEALTH");assert(s.comboFrame:IsShown() and s.comboCount==0)
    stealth=false;fire("UPDATE_STEALTH");assert(not s.comboFrame:IsShown())
    -- Cast before power and aura, Shank's actual gain waits for evidence.
    cast(1329283);setPoints(2);assert(not s.comboRed[1])
    aura(true);tag(1);tag(2);assert(not s.comboRed[3] and s.comboFrame:IsShown())
    -- All artwork styles, regardless of tint of optional glow.
    for _,shape in ipairs(s.comboStyles) do
        p.shape=shape;s:Apply();assert(s.comboTextures[1].source:match("red%.tga$"));tag(2)
    end
    setPoints(3);assert(not s.comboRed[3])
    setPoints(1);assert(s.comboRed[1] and not s.comboRed[2])
    setPoints(0);assert(not s.comboFrame:IsShown())
    -- Compare prior/power-first ordering, second known Shank ID and cap.
    clear();setPoints(4);step(1);aura(true);setPoints(5);cast(1329549)
    tag(5);assert(not s.comboRed[4])
    clear();setPoints(2);cast(1329549);assert(not s.comboRed[1]);aura(true);tag(1);tag(2)
    -- Concurrent cast or restricted count clears evidence and cannot fake gain.
    clear();cast(1329283);cast(1752);aura(true);setPoints(2);assert(not s.comboRed[1])
    clear();cast(1329283);aura(true);setPoints(secret);setPoints(2);assert(not s.comboRed[1])
    clear();cast(14183);setPoints(2);assert(s.comboPurple[1] and s.comboPurple[2])
    step(1);aura(true);cast(1329283);setPoints(4)
    assert(s.comboPurple[1] and s.comboPurple[2]);tag(3);tag(4)
    -- Option changes recolor but never change point totals/positions.
    local x,y=p.x,p.y
    p.bootKnifeGained=false;s:Apply();assert(not s.comboRed[3] and s.comboCount==4)
    p.bootKnifeGained=true;s:Apply();tag(3)
    -- No stock panel mutation; suppression follows panel open/close.
    Enum.WeaponSlot={MainHand=0,OffHand=1}
    Enum.ItemEnchantType={Permanent=1,Temporary=2,Imbue=3}
    C_Item={GetWeaponEnchantInfo=function()return {}end,GetItemInfoInstant=function(id)
        return id,nil,nil,"INVTYPE_WEAPON",nil,2,15
    end}
    local poison=s.db.poison;poison.on=true;poison.combatOnly=false
    local px,py=poison.x,poison.y
    AuctionHouseFrame=CreateFrame("Frame",nil,UIParent)
    AuctionHouseFrame:Hide();s:UpdatePoison();step(.2)
    assert(s.comboFrame:IsShown() and s.poisonFrame:IsShown())
    AuctionHouseFrame:Show();step(.2);assert(not s.comboFrame:IsShown() and not s.poisonFrame:IsShown())
    c("test enabled");assert(s.comboFrame:IsShown() and s.poisonFrame:IsShown())
    c("stop");assert(not s.comboFrame:IsShown() and not s.poisonFrame:IsShown())
    AuctionHouseFrame:Hide();step(.2);assert(s.comboFrame:IsShown() and s.poisonFrame:IsShown())
    assert(p.x==x and p.y==y and poison.x==px and poison.y==py)
    p.emptyOutOfCombat=true;setPoints(0);assert(s.comboFrame:IsShown())
    p.emptyOutOfCombat=false;s:Apply();assert(not s.comboFrame:IsShown())
    print("Boot Knife red credits, actual count/cap, cast/power/aura ordering, competing cast, secret, purple coexistence, styles, visibility and stock panel suppression OK")
end
