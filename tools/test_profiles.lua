-- Isolated simulation of the actual profile API using the shipped Catalog
-- settings sanitizer. Run from FifthPoint/ with texlua ../tools/test_profiles.lua.
local combat=false
local Core={enabled=true,schema=5,version="0.11.1-beta",locked=function() return combat end}
Core.db={
    alert={enabled=true,opacity=1,scale=1,offset=0,sound=1,center={x=0,y=0},countdown={text=0}},
    glow={enabled=true},
    classes={ROGUE={alert={},glow={[14251]={[14251]=true},[1329283]={[1329283]=false},[14278]={[8676]=true,[703]=true}}}},
}
local function loadLua(file) assert(loadfile(file))("FifthPoint",Core) end
loadLua("textures/texname.lua")
loadLua("Catalog.lua")
local S=Core.Signals
for _,r in ipairs(S.rows) do if r.core then Core.db.classes.ROGUE.alert[r.core]={[0]=r.default~=false} end end
function S:CDMSettings() return {mode="Manual",essential=true,utility=true,buffs=false,combatOnly=false,size=34,spacing=12,columns=8,x=0,y=-300,locked=true,timer=true,readyGlow=true} end
function S:HaloSettings() return {on=false,stealth=false,showNumber=true,locked=true,x=0,y=-80,width=236,height=100,thickness="Regular"} end
function S:PoisonSettings() return {on=false,combatOnly=false,labels=true,pulse=true,locked=true,size=40,alpha=100,x=230,y=-185} end
S:ReadSettings()
-- New optional settings may be implemented in separate modules. Use their
-- documented persisted values so the profile parser sees actual field types.
S.db.combo.shape="Orb"
S.db.cdm={mode="Hybrid",essential=true,utility=true,buffs=true,combatOnly=false,size=34,spacing=12,columns=8,
    x=25,y=-300,locked=true,timer=true,readyGlow=true}
local applied=0
function S:Apply() applied=applied+1 end
loadLua("Profiles.lua")
-- Profile captures all settings and uses a safe one-line format.
S.db.riposte.on=true
S.db.riposte.size=62
S.db.riposte.x=123.25
S.db.riposte.timerConfig.x=12
S.db.riposte.timerConfig.font="Fantasy"
S.db.ring.radius=215
S.db.combo.x=-111
S.db.combo.followRing=false
S.db.combo.energyOn=true
S.db.combo.finishers.eviscerate.cp=4
S.db.cdm.mode="CDM"
Core.db.alert.opacity=.55
Core.db.classes.ROGUE.glow[14251][14251]=false
local code,err=S:ProfileExport()
assert(code,err)
assert(code:match("^FP1:5|") and #code<65536 and not code:find("\n",1,true))
assert(S:ProfileValidate(code)==true and S:ProfileValidate(" \t"..code.."\n")==true)
assert(applied==0)
-- Change multiple values to mimic a different character's imported layout.
S.db.riposte.on=false;S.db.riposte.size=30;S.db.riposte.x=-333
S.db.riposte.timerConfig.x=-7;S.db.riposte.timerConfig.font="Game"
S.db.ring.radius=180;S.db.combo.x=500;S.db.combo.shape="Diamond";S.db.combo.energyOn=false
S.db.combo.finishers.eviscerate.cp=2;S.db.cdm.mode="Manual";S.db.cdm.x=9
Core.db.alert.opacity=1;Core.db.classes.ROGUE.glow[14251][14251]=true
local comboRef=S.db.combo
local timerRef=S.db.riposte.timerConfig
local legacy=code.."|rot,on=1,combatOnly=1,spec=manual,lastPreset=combat,size=64,spacing=12,x=0,y=-190"
    .."|rotOrder,kick=1,hemorrhage=2|rotEnabled,kick=1,hemorrhage=0"
assert(S:ProfileValidate(legacy)==true and S.db.rotation==nil)
local ok,msg=S:ProfileImport(legacy)
assert(ok,msg)
assert(S.db.rotation==nil and not assert(S:ProfileExport()):find("|rot",1,true))
assert(S.db.riposte.on and S.db.riposte.size==30 and S.db.riposte.x==-333)
assert(S.db.riposte.timerConfig.x==-7 and S.db.riposte.timerConfig.font=="Fantasy")
assert(S.db.ring.radius==180 and S.db.combo.x==500 and S.db.combo.shape=="Diamond")
assert(S.db.combo.energyOn and S.db.combo.finishers.eviscerate.cp==4)
assert(S.db.cdm.mode=="CDM" and S.db.cdm.x==9)
assert(Core.db.alert.opacity==.55 and Core.db.classes.ROGUE.glow[14251][14251]==false)
assert(S.db.combo==comboRef and S.db.riposte.timerConfig==timerRef)
assert(applied==1)
ok,msg=S:ProfileImport(code,true);assert(ok,msg)
assert(S.db.riposte.size==62 and S.db.riposte.x==123.25 and S.db.riposte.timerConfig.x==12)
assert(S.db.ring.radius==215 and S.db.combo.x==-111 and S.db.combo.shape=="Orb")
assert(S.db.cdm.x==25)
assert(applied==2)
-- Failed validation does not partially mutate preferences or UI.
local saved=assert(S:ProfileExport())
local bad={
    code:gsub("FP1:5","FP1:999",1),
    code:gsub("s.riposte,on=1","s.riposte,on=37",1),
    code:gsub("size=62","size=999999",1),
    code.."|evil,x=return",
    code.."|rot,on=1,on=0",
    code.."|rot,on=1|rot,on=0",
    code.."|rot,exec=--()",
    code.."|c,on=1",
    code:gsub("s.riposte,on=1","s.riposte,exec=Lua",1),
    code:gsub("size=62","size=nan",1),
    code:gsub("size=62","size=1e2",1),
    code:sub(1,math.floor(#code/2)),
    string.rep("x",65537),
}
for i,v in ipairs(bad) do
    assert(S:ProfileValidate(v)==false,i)
    assert(S:ProfileImport(v,true)==false,i)
    assert(S:ProfileExport()==saved,i)
end
assert(applied==2)
-- Combat is a hard boundary; no import, preset or export runs.
combat=true
assert(not S:ProfileExport() and S:ProfileImport(code,true)==false)
assert(S:ApplyPreset("Combat","PvE")==false and S:ProfileValidate(code)==false)
combat=false
assert(S:ProfileExport()==saved and applied==2)
S.inCombat=true;assert(not S:ProfileExport() and S:ApplyPreset("Subtlety","PvP")==false)
S.inCombat=false
-- Each manual preset is deliberately applied to the current character,
-- leaves its art/coordinates and existing optional Energy/CDM intact.
local specExpected={Assassination="cold",Combat="riposte",Subtlety="ghostly"}
for spec,key in pairs(specExpected) do
    for _,mode in ipairs({"PvE","PvP"}) do
        assert(S:ApplyPreset(spec,mode)==true)
        assert(S.db[key].on and S.db.stealth_active.on and S.db.combo.on)
        assert(S.db.combo.energyOn and S.db.combo.shape=="Orb" and S.db.riposte.x==123.25)
        assert(S.db.cdm.mode=="CDM" and S.db.ring.radius==215)
        if mode=="PvP" then assert(S.db.blind.on and S.db.vanish.on) else assert(S.db.snd.on) end
    end
end
assert(applied==8)
assert(S:ApplyPreset("Unknown","PvE")==false and applied==8)
print("Profiles: validated share-code export/import, layout toggle, combat guard, malformed codes and six presets ("..#code.." bytes)")
