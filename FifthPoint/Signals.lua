local _,Core=...
local S=Core.Signals
if not S then return end
local number,plain=S.number,S.plain
local event=CreateFrame("Frame")
local function build()
    if Core.locked() then S.dirty=true;return end
    S.dirty=false
    S:ReadBuild()
    Core:RegisterSettings()
    Core:RegisterMinimap()
    S:FindBars()
    S.barDirty=true
    S:Apply()
end
local function closeEditor()
    if S.panel and S.panel:IsShown() then S.panel:Hide() end
    if S.demo then S:Stop() end
end
local function enter()
    S.inCombat=true
    closeEditor()
    S:CheckActions()
    S:ReadAuras()
    S:UpdatePoison()
end
local function world()
    closeEditor()
    S.ghostUntil=nil
    S:ResetPremedPoints();if S.ResetBootKnifePoints then S:ResetBootKnifePoints() end
    S.stealthAura=nil
    S.inCombat=Core.locked() or Core:Read(UnitAffectingCombat,"player")==true
    if S.inCombat then S.dirty=true;S:CheckActions();S:ReadAuras() else build() end
    S:UpdatePoison()
end
-- Count successful registrations, including the two one-shot startup events.
Core.requested,Core.registered=0,0
local function listen(name,...)
    Core.requested=Core.requested+1
    local ok,valid=pcall(C_EventUtils.IsEventValid,name)
    if ok and valid then
        local method=select("#",...)>0 and event.RegisterUnitEvent or event.RegisterEvent
        local registered,result=pcall(method,event,name,...)
        if registered and result~=false and event:IsEventRegistered(name) then
            Core.registered=Core.registered+1
            return true
        end
    end
    Core:Note("Event unavailable: "..name)
    return false
end
local function start()
    for _,name in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","COMBO_TARGET_CHANGED","PLAYER_REGEN_DISABLED",
        "PLAYER_REGEN_ENABLED","SPELLS_CHANGED","SPELL_UPDATE_COOLDOWN","PLAYER_DEAD","PLAYER_ALIVE",
        "PLAYER_UNGHOST","PLAYER_TALENT_UPDATE","ADDON_RESTRICTION_STATE_CHANGED","SPELL_UPDATE_USABLE",
        "ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","UPDATE_BONUS_ACTIONBAR","UPDATE_STEALTH",
        "ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN"}) do listen(name) end
    listen("UNIT_POWER_UPDATE","player")
    listen("UNIT_MAXPOWER","player")
    listen("UNIT_HEALTH","target")
    listen("UNIT_COMBAT","player")
    listen("UNIT_SPELLCAST_SUCCEEDED","player")
    listen("UNIT_AURA","player","target")
    listen("UNIT_POWER_FREQUENT","player")
    for _,name in ipairs({"WEAPON_ENCHANT_CHANGED","WEAPON_SLOT_CHANGED","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED","PLAYER_LEVEL_UP"}) do
        local ok,valid=pcall(C_EventUtils.IsEventValid,name)
        if ok and valid then listen(name) end
    end
    world()
    Core.started=true
end
event:SetScript("OnEvent",function(self,e,unit,token,id)
    if e=="ADDON_LOADED" then
        if not plain(unit) or unit~=Core.name or Core.db then return end
        self:UnregisterEvent(e)
        if not Core:InitDB() then return end
        S:ReadSettings()
        if not listen("PLAYER_LOGIN") then Core:Report() end
    elseif e=="PLAYER_LOGIN" then
        if not S.db or Core.started then return end
        self:UnregisterEvent(e)
        start()
    elseif e=="ADDON_ACTION_BLOCKED" or e=="ADDON_ACTION_FORBIDDEN" then
        if plain(unit) and unit==Core.name then
            Core:Note(e.." "..(plain(token) and type(token)=="string" and token or "unknown"))
        end
    elseif not Core.started then return
    elseif e=="PLAYER_REGEN_DISABLED" then enter()
    elseif e=="PLAYER_REGEN_ENABLED" then
        S.inCombat=false
        S.ghostUntil=nil
        if S.dirty then build() else S:CheckActions();S:ReadAuras() end
        S:UpdatePoison()
    elseif e=="PLAYER_DEAD" then
        closeEditor()
        S.ghostUntil=nil
            S:ResetPremedPoints();if S.ResetBootKnifePoints then S:ResetBootKnifePoints() end;S.stealthAura=nil
        S:HideAll()
        S:UpdateCombo()
        S:DrawGlows(false,false,true)
        S:UpdatePoison()
    elseif e=="PLAYER_ENTERING_WORLD" or e=="PLAYER_ALIVE" or e=="PLAYER_UNGHOST" then world()
    elseif e=="SPELLS_CHANGED" or e=="PLAYER_TALENT_UPDATE" then
        if not S.queued then
            S.queued=true
            C_Timer.After(0,function() S.queued=false;build() end)
        end
    elseif e=="ADDON_RESTRICTION_STATE_CHANGED" then
        if Core.locked() then S.dirty=true;closeEditor() else build() end
    elseif e=="ACTIONBAR_SLOT_CHANGED" or e=="ACTIONBAR_PAGE_CHANGED" or e=="UPDATE_BONUS_ACTIONBAR" then
        S.barDirty=true
        S:CheckActions()
    elseif e=="WEAPON_ENCHANT_CHANGED" or e=="WEAPON_SLOT_CHANGED" or e=="PLAYER_EQUIPMENT_CHANGED" or e=="PLAYER_LEVEL_UP" then S:UpdatePoison()
    elseif e=="UNIT_INVENTORY_CHANGED" then
        if plain(unit) and unit=="player" then S:UpdatePoison() end
    elseif e=="UNIT_AURA" then
        if plain(unit) and (unit=="player" or unit=="target") then S:ReadAuras();S:CheckActions() end
    elseif e=="UNIT_SPELLCAST_SUCCEEDED" then
        if plain(unit) and unit=="player" and number(id) and not S.demo then if S.BootKnifeCast then S:BootKnifeCast(id) end;S:PremedCast(id);S:GlowCast(id);S:CheckActions() end
    elseif e=="PLAYER_TARGET_CHANGED" then S:ResetPremedPoints();if S.ResetBootKnifePoints then S:ResetBootKnifePoints() end;S:ReadAuras();S:CheckActions()
    elseif e=="UPDATE_STEALTH" then S:ReadAuras();S:CheckActions()
    else S:CheckActions() end
end)
if not listen("ADDON_LOADED") then Core:Report() end
