-- Share only explicitly whitelisted addon preferences. No evaluated Lua,
-- character names, game state, secure frames, or external addon settings.
local _, Core = ...
local S = Core.Signals
if not S then return end

S.profileMaxLength = 65536
local FORMAT = "FP1"
local MIN_SCHEMA = 5
local ERR = "Invalid or incompatible profile code."
local LOCKED = "Leave combat to change profiles."

local function allowed(self)
    return self.db~=nil and Core.db~=nil and not self.inCombat and not Core.locked()
end
local function finite(n)
    return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge
end
local function contains(list,value)
    for _,v in ipairs(list) do if v==value then return true end end
    return false
end

-- `layout` fields are applied only on explicit Import layout; the default
-- import keeps coordinates, ring, orientation, art, size and editing locks.
local function boolField(key,layout) return {key=key,kind="bool",layout=layout} end
local function numField(key,lo,hi,layout,integer) return {key=key,kind="num",lo=lo,hi=hi,layout=layout,integer=integer} end
local function enumField(key,values,layout) return {key=key,kind="enum",values=values,layout=layout} end
local function artField(key,layout) return {key=key,kind="art",layout=layout} end
local ringFields = {numField("radius",60,360,true),numField("x",-8192,8192,true),numField("y",-8192,8192,true)}
local comboFields = {
    boolField("on"), boolField("pulse"), boolField("combatOnly"), enumField("glow",{"auto","off"}),
    boolField("energyOn"),boolField("energyText"),boolField("hints"),boolField("premed"),boolField("premedPulse"),boolField("premedTimer"),boolField("premedOutside"),
    numField("premedIntensity",25,100),boolField("premedGained"),
    {key="bootKnifeGained",kind="bool",optional=true},{key="emptyOutOfCombat",kind="bool",optional=true},
    numField("x",-8192,8192,true),numField("y",-8192,8192,true),numField("size",25,250,true),
    enumField("orientation",S.orientations,true),numField("radius",60,360,true),boolField("followRing",true),
    enumField("shape",{"Diamond","Orb","Shank Blade"},true),
}
local timerFields = {
    numField("size",10,48,true),enumField("font",S.timerFonts),enumField("anchor",S.timerAnchors,true),
    numField("x",-500,500,true),numField("y",-500,500,true),
}
local finisherFields = {boolField("on"),numField("cp",1,5,false,true)}
local spellFields = {
    boolField("on"),numField("alpha",5,100),boolField("pulse"),boolField("combatOnly"),boolField("cooldown"),boolField("timer"),boolField("fade"),
    numField("fadeSeconds",1,5),enumField("glow",{"auto","off"}),
    artField("art",true),numField("size",10,250,true),enumField("shape",S.shapes,true),
    numField("x",-8192,8192,true),numField("y",-8192,8192,true),numField("gap",0,900,true),enumField("source",S.sources,true),
    numField("aspect",25,200,true),boolField("ring",true),
}
local cdmFields = {
    enumField("mode",{"Manual","CDM","Hybrid"}),boolField("essential"),boolField("utility"),boolField("buffs"),boolField("combatOnly"),
    boolField("timer"),boolField("readyGlow"),numField("size",16,96,true,true),numField("spacing",2,40,true,true),
    numField("columns",1,16,true,true),numField("x",-8192,8192,true),numField("y",-8192,8192,true),
}
local haloFields = {
    boolField("on"),boolField("stealth"),boolField("showNumber"),
    numField("x",-8192,8192,true,true),numField("y",-8192,8192,true,true),
    numField("width",80,600,true,true),numField("height",30,260,true,true),
    enumField("thickness",{"Thin","Regular","Bold"},true),
    enumField("style",{"Low Profile","Blade Crescent","Ground Sweep","Double Trace"},true),
}
local poisonFields={boolField("on"),boolField("combatOnly"),boolField("labels"),boolField("pulse"),numField("size",16,96,true,true),numField("alpha",5,100),numField("x",-8192,8192,true),numField("y",-8192,8192,true)}
local alertFields = {boolField("enabled"),numField("opacity",.05,1),numField("sound",0,1)}
local glowFields = {boolField("enabled")}
local guideFields = {boolField("grid",true),boolField("circle",true),boolField("cross",true),
    numField("spacing",20,120,true,true),numField("radius",60,360,true),numField("x",-8192,8192,true),numField("y",-8192,8192,true),
    enumField("snap",{"Off","Grid","Ring","Axis"},true)}
local function plainTable(t) return type(t)=="table" end

-- Named fields rather than executable/recursive serialization. Each group
-- has a short fixed-width prefix and known keys. Unknown groups, unknown keys,
-- malformed numbers and duplicates are rejected before any changes occur.
local function groups(self)
    local list,byCode={},{}
    local function add(code,t,fields,row,optional)
        if not plainTable(t) then return end
        local group={code=code,t=t,fields=fields,row=row,optional=optional,keys={}}
        for _,f in ipairs(fields) do group.keys[f.key]=f end
        list[#list+1]=group
        byCode[code]=group
    end
    local db,c=self.db,self.db.combo
    add("r",db.ring,ringFields)
    add("g",db.canvasGuide,guideFields)
    add("c",c,comboFields)
    add("p",c.premedTimerConfig,timerFields)
    add("d",db.cdm,cdmFields,nil,true)
    add("e",db.halo,haloFields,nil,true)
    add("w",db.poison,poisonFields,nil,true)
    add("a",Core.db.alert,alertFields)
    add("h",Core.db.glow,glowFields)
    -- Separate action bar highlights live in Core.db; use the existing table
    -- references, not newly allocated objects, because Controls holds them.
    local rg=Core.db.classes and Core.db.classes.ROGUE and Core.db.classes.ROGUE.glow
    if type(rg)=="table" then
        local function highlight(code,id,key)
            add(code,rg[id],{{key=key,wire="on",kind="bool"}})
        end
        highlight("hRip",14251,14251)
        highlight("hShank",1329283,1329283)
        highlight("hAmbush",14278,8676)
        highlight("hGarrote",14278,703)
        -- Numeric keys aren't wire keys. No numeric indexing from user input.
        for _,group in ipairs(list) do
            for _,f in ipairs(group.fields) do if f.wire then group.keys[f.wire]=f end end
        end
    end
    for _,key in ipairs(self.finisherKeys) do
        add("f."..key,c.finishers[key],finisherFields)
    end
    for _,r in ipairs(self.rows) do
        add("s."..r.key,db[r.key],spellFields,r)
        add("t."..r.key,db[r.key].timerConfig,timerFields)
    end
    return list,byCode
end

local function validField(self,group,field,v)
    if field.kind=="bool" then return type(v)=="boolean" end
    if field.kind=="num" then
        return finite(v) and v>=field.lo and v<=field.hi and (not field.integer or v==math.floor(v))
    end
    if field.kind=="enum" then return type(v)=="string" and contains(field.values,v) end
    if field.kind=="art" then return type(v)=="string" and self:ArtAllowed(group.row,v)==true end
    return false
end
local function encode(self,group,field,value)
    if not validField(self,group,field,value) then return nil end
    if field.kind=="bool" then return value and "1" or "0" end
    if field.kind=="num" then
        -- Positions and sliders need no more than three decimal places.
        return (string.format("%.3f",value):gsub("0+$",""):gsub("%.$",""))
    end
    return value
end
local function decode(self,group,field,value)
    local v
    if field.kind=="bool" then
        if value=="1" then v=true elseif value=="0" then v=false else return nil,false end
    elseif field.kind=="num" then
        if #value>20 or not value:match("^%-?%d+%.?%d*$") then return nil,false end
        v=tonumber(value)
    else
        if #value>64 or value:match("[^%w_ %-]") then return nil,false end
        v=value
    end
    if field.kind=="art" and v=="glyph_crusader" then return "glyph",true end
    if field.kind=="art" and self:RetiredSignature(group.row,v) then return "glyph",true,true end
    if not validField(self,group,field,v) then return nil,false end
    return v,true
end

function S:ProfileExport()
    if not allowed(self) then return nil,LOCKED end
    local records={FORMAT..":"..tostring(Core.schema)}
    local list=groups(self)
    for _,group in ipairs(list) do
        local record={group.code}
        for _,field in ipairs(group.fields) do
            local value=group.t[field.key]
            -- Old/incomplete optional settings can be absent, but no
            -- out-of-bounds or illegal values are ever emitted.
            if value~=nil then
                local encoded=encode(self,group,field,value)
                if encoded==nil then return nil,ERR end
                record[#record+1]=(field.wire or field.key).."="..encoded
            end
        end
        if #record>1 then records[#records+1]=table.concat(record,",") end
    end
    local code=table.concat(records,"|")
    if #code>S.profileMaxLength then return nil,ERR end
    return code
end

local function split(text,delimiter,max)
    local items,start={},1
    while true do
        if #items>=max then return nil end
        local sep=text:find(delimiter,start,true)
        local token=text:sub(start,sep and sep-1 or #text)
        if token=="" then return nil end
        items[#items+1]=token
        if not sep then return items end
        start=sep+1
    end
end
local function parse(self,code)
    if not allowed(self) then return nil,LOCKED end
    if type(code)~="string" or #code>S.profileMaxLength or #code<8 then return nil,ERR end
    -- Only surrounding paste whitespace is accepted. No line breaks or
    -- control characters inside records, no arbitrary Lua literals.
    code=code:match("^%s*(.-)%s*$")
    if not code or code:match("[%c]") then return nil,ERR end
    local tokens=split(code,"|",160)
    if not tokens or #tokens<2 then return nil,ERR end
    local schemaText=tokens[1]:match("^"..FORMAT..":(%d+)$")
    local schema=schemaText and tonumber(schemaText)
    if not finite(schema) or schema<MIN_SCHEMA or schema>Core.schema then return nil,ERR end
    local list,byCode=groups(self)
    -- Recognize and validate the two retired Crusader records from older FP1 codes, never restore them.
    for code,fields in pairs({["s.crusader"]=spellFields,["t.crusader"]=timerFields}) do
        local group={code=code,t={},fields=fields,row={key="crusader"},keys={},retiredGroup=true}
        for _,f in ipairs(fields) do group.keys[f.key]=f end
        byCode[code]=group
    end
    local seen,updates={},{}
    local retiredRotation={rot=true,rotOrder=true,rotEnabled=true}
    for i=2,#tokens do
        local fields=split(tokens[i],",",64)
        local code=fields and fields[1]
        local group=code and byCode[code]
        if not code or seen[code] or #fields<2 or (not group and not retiredRotation[code]) then return nil,ERR end
        local values={}
        seen[code]=values
        for j=2,#fields do
            local key,value=fields[j]:match("^([%w_]+)=(.+)$")
            if not key or values[key] then return nil,ERR end
            if retiredRotation[code] then
                -- Old 0.13.x export fields are never restored; tolerate
                -- future old rotation option names without executing data.
                if #key>64 or #value>64 or value:match("[^%w_%. %-]") then return nil,ERR end
            else
                local field=group.keys[key]
                if not field or type(field.key)=="number" and key~=field.wire then return nil,ERR end
                local decoded,ok,retired=decode(self,group,field,value)
                if not ok then return nil,ERR end
                if not group.retiredGroup then updates[#updates+1]={target=group.t,key=field.key,value=decoded,layout=field.layout,group=group,retired=retired} end
            end
            values[key]=true
        end
    end
    -- Full profile only: every present group and every field present in the
    -- current profile must be present in the code. CDM and Halo are optional for codes
    -- from an earlier implementation; absent optional keys remain untouched.
    -- This prevents accidental truncation or partial-profile paste mistakes.
    for _,group in ipairs(list) do
        local keys=seen[group.code]
        if not group.optional then
            if not keys then return nil,ERR end
            for _,f in ipairs(group.fields) do
                local wire=f.wire or f.key
                if not f.optional and group.t[f.key]~=nil and not keys[wire] then return nil,ERR end
            end
        end
    end
    if #updates==0 then return nil,ERR end
    return updates
end

function S:ProfileValidate(code)
    local updates,err=parse(self,code)
    return updates~=nil,updates and "Profile code is valid." or err
end

function S:ProfileImport(code,includeLayout)
    local updates,err=parse(self,code)
    if not updates then return false,err end
    -- Stop any current editor drag before mutating, never accept implicit
    -- includeLayout and never replace settings objects held by Controls.
    if not allowed(self) then return false,LOCKED end
    if self.FinishDrag then self:FinishDrag() end
    if self.FinishComboDrag then self:FinishComboDrag() end
    local retired={}
    for _,u in ipairs(updates) do
        -- Active aura and actual stealth cues may not be made combat-only,
        -- even when a malicious code supplied a boolean accepted by syntax.
        local blocked=u.key=="combatOnly" and u.group.row and (u.group.row.aura or u.group.row.stealthState)
        if not blocked and (not u.layout or includeLayout==true) then
            u.target[u.key]=u.value
            if u.retired then retired[u.group.row]=u.target end
        end
    end
    for row,o in pairs(retired) do self:NormalizeRetiredSignature(row,o,self.db.ring) end
    for _,row in ipairs(self.rows) do
        if not self:UsesSignature(row,self.db[row.key]) then self.db[row.key].ring=false
        elseif row.topOnly then self.db[row.key].shape="Top" end
    end
    -- Do not duplicate the two legacy Ghostly-only opener alerts when
    -- importing the combined artwork, even without importing its layout.
    local ghost=self.db.ghostly
    local skin=ghost and self.skinByID[ghost.art]
    if ghost and ghost.on and skin and skin.ghostlyOnly then
        self.db.ambush.on=false
        self.db.garrote.on=false
    end
    self.comboRenderKey=nil
    self.comboLayoutKey=nil
    self:Apply()
    return true,"Profile imported."
end

-- These are voluntary starter checklists of Rogue indicators (not rotation
-- advice). Applying replaces the manual selection and leaves the artwork,
-- positions, existing Energy settings, CDM settings, and timing preferences.
-- Learned-spell/real aura checks still decide what can appear during gameplay.
local common={
    PvE={"shank","kick","snd","evasion","stealth_active"},
    PvP={"shank","kick","blind","gouge","vanish","evasion","sprint","kidney_shot","stealth_active"},
}
local presets={
    Assassination={
        PvE={"cold","cold_active","deathmark","remorseless","venom"},
        PvP={"cold","cold_active","deathmark","remorseless","venom"},
    },
    Combat={
        PvE={"riposte","flurry","flurry_active","rush","rush_active"},
        PvP={"riposte","flurry","rush"},
    },
    Subtlety={
        PvE={"ghostly","prep","remorseless","venom"},
        PvP={"ghostly","prep","remorseless","cheap_shot","sap"},
    },
}
function S:ApplyPreset(spec,mode)
    if not allowed(self) then return false,LOCKED end
    local specific=presets[spec] and presets[spec][mode]
    if not common[mode] or not specific then return false,"Unknown combat preset." end
    if self.FinishDrag then self:FinishDrag() end
    if self.FinishComboDrag then self:FinishComboDrag() end
    local selected={}
    for _,key in ipairs(common[mode]) do selected[key]=true end
    for _,key in ipairs(specific) do selected[key]=true end
    for _,r in ipairs(self.rows) do self.db[r.key].on=selected[r.key]==true end
    self.db.combo.on=true
    self.comboRenderKey=nil
    self:Apply()
    return true,"Preset applied."
end
