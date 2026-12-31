local _,Core=...
if not Core.enabled then return end
Core.art={}
Core.TexName={} -- legacy file IDs deliberately not reused
local function skin(id,name) Core.art[#Core.art+1]={id=id,name=name} end
skin("glyph","Own ability glyph")
skin("signature","Signature aura (where available)")
local keys={
    "sinister_strike","backstab","shank","ghostly","ambush","garrote","hemorrhage","mutilate","eviscerate","rupture","deathmark","expose_armor",
    "blind","gouge","sap","cheap_shot","kidney_shot","kick","distract","feint","evasion","sprint","vanish","stealth",
    "prep","premeditation","cold","snd","flurry","rush","riposte","remorseless","poised","venom","boot_knife"}
local titles={ghostly="Ghostly Strike",deathmark="Death Mark",prep="Preparation",cold="Cold Blood",snd="Slice and Dice",flurry="Blade Flurry",rush="Adrenaline Rush",remorseless="Remorseless Attacks"}
for _,k in ipairs(keys) do
    local name=titles[k] or k:gsub("_"," "):gsub("(%a)([%w]*)",function(a,b)return a:upper()..b end)
    skin("glyph_"..k,name.." glyph")
end
-- These alternatives replace the Ghostly Strike opener cue itself.
-- They are not additional independently triggered spell alerts.
for _,opener in ipairs({"garrote","ambush"}) do
    local name=opener=="garrote" and "Garrote" or "Ambush"
    skin("glyph_ghostly_"..opener,"Ghostly + "..name.." icon")
    Core.art[#Core.art].ghostlyOnly=true
    skin("signature_ghostly_"..opener,"Ghostly + "..name.." aura")
    Core.art[#Core.art].ghostlyOnly=true
    Core.art[#Core.art].signature=true
end
Core.glyphKeys=keys
-- Proc/reactive opener windows and the active Slice and Dice buff have Signature Auras.
Core.signatureKeys={riposte=true,ghostly=true,remorseless=true,snd=true,boot_knife=true}
