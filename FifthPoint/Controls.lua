local _,Core=...
local S=Core.Signals
if not S then return end
local ui,bindings={},{}
local texts={} -- native UI regions need strong Lua references
local function setText(widget,original)
    texts[widget]=original
    S:PaintLocalizedText(widget,S:L(original))
end
local function switchLanguage(target)
    if target~="enUS" and target~="csCZ" and target~="deDE" then
        target=S.db.language=="enUS" and "csCZ" or (S.db.language=="csCZ" and "deDE" or "enUS")
    end
    S.db.language=target
    S:RefreshLocalizedFonts()
    for widget,original in pairs(texts) do S:PaintLocalizedText(widget,S:L(original),true) end
    S.comboRenderKey=nil
    S:Apply()
end
local page,sheet=1,1
local W,H,inner=960,720,924
local spellPage,spellPageSize,lastSelected=1,15,nil
local drawing=false
local canvasTarget="Spell"
local CW,CH=460,288
local pageSize=12
local spellQuery,artQuery,artFilter="","","all"
local function matches(name,q) return string.find(S:SearchText(name),q,1,true)~=nil end
local function filteredSpells()
    local list={}
    for _,r in ipairs(S.rows) do if matches(r.name,spellQuery) or matches(S:L(r.name),spellQuery) or matches(r.key,spellQuery) then list[#list+1]=r end end
    return list
end
local function current() return S.db[S.db.selected],S.byKey[S.db.selected] end
local function allowed() return not S.inCombat and not Core.locked() end
local function groupMode() return S.demo=="all" or S.demo=="enabled" end
local function signatureArt()
    local o,r=current()
    return S:UsesSignature(r,o)
end
local function choices()
    local _,r=current()
    return S:SkinChoices(r)
end
local function galleryChoices()
    local list={}
    for i,skin in ipairs(choices()) do
        local mode=S:IsSignatureArt(skin.id) and "aura" or "icon"
        local r=S.byKey[S.db.selected]
        if (artFilter=="all" or artFilter==mode) and (matches(skin.name,artQuery) or matches(S:L(skin.name),artQuery) or (i<=2 and matches(r.name,artQuery))) then
            list[#list+1]={skin=skin,index=i}
        end
    end
    return list
end
local function skinIndex()
    local o=current()
    for i,skin in ipairs(choices()) do if skin.id==o.art then return i end end
    return 1
end
local gold="|cffffd36b"
local function status(on)
    return on and "|cff9fe991On|r" or "|cffaaa69fOff|r"
end
local function rect(p,x,y,w,h,r,g,b,a,layer)
    local t=p:CreateTexture(nil,layer or "BACKGROUND")
    t:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetColorTexture(r,g,b,a)
    return t
end
local function label(p,x,y,text,style,width)
    local font=style or "GameFontHighlight"
    if not _G[font] then font="GameFontNormal" end
    local f=p:CreateFontString(nil,"OVERLAY",font)
    f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    if width then f:SetWidth(width);f:SetJustifyH("LEFT") end
    S:LocalizeFont(f,font=="GameFontNormalLarge" or font=="GameFontNormal")
    setText(f,text)
    return f
end
local function searchBox(p,x,y,w,onChange)
    local e=CreateFrame("EditBox",nil,p,"InputBoxTemplate")
    S:LocalizeFont(e)
    e:SetSize(w,22);e:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    e:SetAutoFocus(false)
    e:SetScript("OnTextChanged",function(self) if allowed() and not drawing then onChange(S:SearchText(self:GetText() or ""));S:Refresh() end end)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    return e
end
local function frame(p,x,y,w,h)
    local f=CreateFrame("Frame",nil,p)
    f:SetSize(w,h)
    f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    return f
end
local function button(p,x,y,w,title,fn)
    local b=CreateFrame("Button",nil,p,"UIPanelButtonTemplate")
    S:LocalizeButtonFont(b)
    b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    b:SetSize(w,25)
    setText(b,title)
    b:SetScript("OnClick",function(self) if allowed() then fn(self) end end)
    return b
end
local function row(p,x,y,w,h,title,fn)
    local b=CreateFrame("Button",nil,p)
    b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    b:SetSize(w,h)
    rect(b,0,0,w,h,.08,.105,.133,.97)
    rect(b,0,h-1,w,1,.28,.24,.17,.55,"BORDER")
    b.marker=rect(b,0,0,w,h,.28,.21,.115,.96)
    rect(b,0,0,w,1,.49,.40,.25,.48,"BORDER")
    b.accent=rect(b,0,0,3,h,.86,.63,.3,.85,"OVERLAY")
    b.accent:Hide()
    rect(b,0,0,w,h,1,.82,.39,.18,"HIGHLIGHT")
    b.title=label(b,9,math.floor((h-12)/2),title,"GameFontHighlightSmall",w-15)
    b.title:SetHeight(18)
    b:SetScript("OnClick",function(self) if allowed() then fn(self) end end)
    return b
end
local function section(p,y,title,w)
    rect(p,0,y,w or inner,18,.10,.135,.17,.55)
    rect(p,0,y,3,18,.76,.53,.24,.85,"BORDER")
    rect(p,0,y+18,w or inner,1,.65,.5,.31,.62)
    label(p,8,y+1,title,"GameFontNormal")
end
local function check(p,x,y,title,read,write,w)
    w=w or 184
    local f=CreateFrame("CheckButton",nil,p,"UICheckButtonTemplate")
    f:SetSize(26,26)
    f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    local titleText=label(p,x+29,y+5,title,"GameFontHighlightSmall",w-29)
    titleText:SetHeight(20)
    f.title=titleText
    local area=CreateFrame("Button",nil,p)
    area:SetSize(w-27,24)
    area:SetPoint("TOPLEFT",p,"TOPLEFT",x+27,-y-1)
    local function change()
        if allowed() then write(not read());S:Apply() end
    end
    f:SetScript("OnClick",change)
    area:SetScript("OnClick",change)
    bindings[#bindings+1]=function() f:SetChecked(not not read()) end
    return f
end
local function field(p,x,y,title,t,k,numeric)
    check(p,x,y,title,function() return t[k]==true or t[k]==1 end,
        function(v) if numeric then t[k]=v and 1 or 0 else t[k]=v end end)
end
local function slider(p,x,y,w,title,lo,hi,unit,read,write,position)
    local heading=label(p,x,y,title,"GameFontNormalSmall")
    local value=label(p,x+w-60,y,"","GameFontHighlightSmall",60)
    value:SetJustifyH("RIGHT")
    local f=CreateFrame("Slider",nil,p)
    f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y-14)
    f:SetSize(w,18)
    f:SetOrientation("HORIZONTAL")
    f:SetMinMaxValues(lo,hi)
    f:SetValueStep(1)
    f:SetObeyStepOnDrag(true)
    rect(f,0,8,w,4,.46,.4,.32,1)
    rect(f,1,9,w-2,2,.07,.06,.05,1,"BORDER")
    f:SetThumbTexture("Interface/Buttons/UI-SliderBar-Button-Horizontal")
    local thumb=f:GetThumbTexture()
    if thumb then thumb:SetSize(24,24) end
    local function enabled()
        if type(position)=="function" then return position() end
        if not position then return true end
        local o,r=current()
        if o.locked then return false end
        if (position=="x" or position=="y" or position=="gap") and signatureArt() and o.ring then return false end
        return position~="gap" or (signatureArt() and S:SignatureShape(r,o)=="Sides")
    end
    f:SetScript("OnValueChanged",function(_,v)
        if drawing or not allowed() or not enabled() then return end
        local n=math.max(lo,math.min(hi,math.floor(v+.5)))
        if n~=read() then write(n);S:Apply() end
    end)
    bindings[#bindings+1]=function()
        local n=math.floor(read()+.5)
        f:SetValue(math.max(lo,math.min(hi,n)))
        setText(value,n..unit)
        local on=enabled()
        f:EnableMouse(on)
        local alpha=on and 1 or .42
        f:SetAlpha(alpha);heading:SetAlpha(alpha);value:SetAlpha(alpha)
    end
    return f
end
local function adjust(p,x,y,w,title,lo,hi,unit,key,position)
    return slider(p,x,y,w,title,lo,hi,unit,function() return current()[key] end,function(n)
        local o=current()
        o[key]=n
        if position then S:ClampPosition(S.byKey[S.db.selected],o) end
    end,position)
end
local function selectSpell(key)
    S:FinishDrag()
    S.db.selected=key
    if groupMode() then S:PaintPreview();S:Refresh()
    elseif S.demo then S:Test(key) else S:Refresh() end
end
local function showTab(n)
    page=n
    if n==2 then
        sheet=math.ceil(skinIndex()/pageSize)
    end
    S:Refresh()
end
local function unlock(on)
    S:FinishDrag()
    current().locked=not on
    if on and not groupMode() then S:Test(S.db.selected) end
    S:Apply()
end
local function toggle()
    if S.demo then S:Stop() else S:Test(S.db.selected) end
end
local function toggleAll()
    if S.demo=="enabled" then S:Stop() else S:Test("enabled") end
end
local function lockAll(locked)
    S:FinishDrag()
    -- Keep the disabled spells and combo configuration untouched when
    -- arranging the checked HUD. Only explicit catalog diagnostics use all.
    local catalog=S.demo=="all"
    for _,r in ipairs(S.rows) do
        if catalog or S.db[r.key].on then S.db[r.key].locked=locked end
    end
    if S.db.combo.on then S.db.combo.locked=locked end
    if S.db.halo.on then S.db.halo.locked=locked end
    if S.db.poison.on or S.poisonPreview then S.db.poison.locked=locked end
    if not locked and not groupMode() then S:Test("enabled") end
    S:Apply()
end
local function resetSpell()
    S:FinishDrag()
    local o,r=current()
    local fresh=S:Defaults(r)
    fresh.on=o.on
    fresh.locked=o.locked
    fresh.combatOnly=o.combatOnly
    fresh.cooldown,fresh.timer,fresh.timerConfig,fresh.fade,fresh.fadeSeconds=o.cooldown,o.timer,o.timerConfig,o.fade,o.fadeSeconds
    S.db[r.key]=fresh
    S:Apply()
end
local function choose(index)
    local o,r=current()
    local list=choices()
    local before=S:UsesSignature(r,o)
    local skin=list[(index-1)%#list+1]
    o.art=skin.id
    if r.topOnly and S:UsesSignature(r,o) then o.shape="Top" end
    if r.key=="ghostly" and skin.ghostlyOnly then
        -- Selecting the linked visual replaces, rather than adds to,
        -- the two legacy Ghostly-only opener alerts. Ordinary ready cues
        -- for other circumstances stay completely independent.
        o.on=true
        S.db.ambush.on=false;S.db.garrote.on=false
    end
    if not before and S:UsesSignature(r,o) then
        o.ring=true
        -- A compact glyph's default 16% was never an appropriate starting
        -- size for a full curved aura. Keep larger explicit user settings.
        if o.size<35 then o.size=50 end
    end
    S:ClampPosition(r,o)
    S:Apply()
end
local function alerts(p)
    local l=frame(p,0,0,250,506)
    rect(l,0,0,250,506,.035,.048,.064,.94)
    rect(l,0,0,250,1,.52,.39,.22,.85,"BORDER")
    label(l,9,7,"SPELL CATALOG   •   I = icon  A = aura","GameFontNormalSmall",228)
    ui.spellSearch=searchBox(l,14,30,219,function(q) spellQuery=q;spellPage=1 end)
    rect(l,9,25,232,1,.65,.5,.31,.52)
    ui.spells={}
    for i,r in ipairs(S.rows) do
        local key=r.key
        local j=(i-1)%spellPageSize
        local f=row(l,7,59+j*23,236,22,r.name,function() selectSpell(key) end)
        f.page=math.floor((i-1)/spellPageSize)+1
        f.title:ClearAllPoints()
        f.title:SetPoint("TOPLEFT",f,"TOPLEFT",29,-5)
        f.title:SetWidth(135)
        rect(f,3,2,21,18,.025,.02,.018,1,"BORDER")
        local glyph=f:CreateTexture(nil,"ARTWORK")
        glyph:SetPoint("TOPLEFT",f,"TOPLEFT",3,-2);glyph:SetSize(21,18)
        glyph:SetTexture(S:ArtPath(r,{art="glyph",shape="Natural"},"Natural"))
        f.spellIcon=glyph
        f.kindLabel=label(f,165,5,S:CanSignature(r) and "I+A" or "I","GameFontHighlightSmall",26)
        f.state=label(f,195,5,"","GameFontHighlightSmall")
        ui.spells[key]=f
    end
    button(l,7,419,72,"< Prev",function()
        spellPage=(spellPage-2)%math.max(1,math.ceil(#filteredSpells()/spellPageSize))+1;S:Refresh()
    end)
    ui.spellPage=label(l,82,425,"","GameFontHighlightSmall",85)
    ui.spellPage:SetJustifyH("CENTER")
    button(l,171,419,72,"Next >",function()
        spellPage=spellPage%math.max(1,math.ceil(#filteredSpells()/spellPageSize))+1;S:Refresh()
    end)
    label(l,8,454,"Choose any spell. Enabled effects appear when their conditions are satisfied.","GameFontHighlightSmall",234)
    local d=frame(p,269,0,655,506)
    rect(d,0,0,655,506,.055,.070,.088,.93)
    rect(d,0,0,655,1,.52,.39,.22,.85,"BORDER")
    local q=frame(d,12,8,631,490)
    ui.name=label(q,0,0,"","GameFontNormalLarge",485)
    ui.desc=label(q,0,25,"","GameFontHighlightSmall",505)
    ui.selectedArt=q:CreateTexture(nil,"ARTWORK")
    ui.selectedArt:SetPoint("TOPLEFT",q,"TOPLEFT",539,-2)
    ui.selectedArt:SetSize(84,62)
    ui.selectedArt:SetBlendMode("BLEND")
    ui.selectedGlow=q:CreateTexture(nil,"OVERLAY")
    ui.selectedGlow:SetPoint("CENTER",ui.selectedArt,"CENTER",0,0)
    ui.selectedGlow:SetBlendMode("BLEND")
    section(q,69,"Signal behaviour",631)
    ui.enable=check(q,0,92,"Enable aura",function() return current().on end,function(v) current().on=v end)
    ui.pulse=check(q,210,92,"Pulse glow",function() return current().pulse end,function(v) current().pulse=v end,205)
    ui.combatRow=frame(q,420,92,205,26)
    ui.combat=check(ui.combatRow,0,0,"Only in combat",function() return current().combatOnly end,
        function(v) current().combatOnly=v end,205)
    ui.cooldownRow=frame(q,0,120,203,26)
    ui.cooldown=check(ui.cooldownRow,0,0,"Show cooldown",function() return current().cooldown end,
        function(v) local _,r=current();if r.ready or r.cooldownCapable then current().cooldown=v end end,203)
    ui.timer=check(q,210,120,"Timer",function() return current().timer end,function(v) current().timer=v end,90)
    ui.timerSettings=button(q,302,120,112,"Timer settings",function() showTab(5) end)
    ui.fade=check(q,420,120,"Fade timed effects",function() return current().fade end,function(v) current().fade=v end,205)
    ui.fadeSeconds=slider(q,421,152,201,"Fade final seconds",1,5,"s",
        function() return current().fadeSeconds or 2 end,
        function(n) current().fadeSeconds=n end,function() return current().fade==true end)
    button(q,0,156,34,"<",function() choose(skinIndex()-1) end)
    ui.texture=button(q,40,156,337,"",function() showTab(2) end)
    button(q,383,156,34,">",function() choose(skinIndex()+1) end)
    ui.ownIcon=button(q,0,378,147,"Own spell icon",function() choose(1) end)
    ui.ownAura=button(q,157,378,147,"Own signature aura",function() if S:CanSignature(S.byKey[S.db.selected]) then choose(2) end end)
    ui.availability=label(q,318,384,"","GameFontHighlightSmall",305)
    ui.openerOptions=frame(q,0,410,631,68)
    section(ui.openerOptions,0,"Ghostly Strike opener  |  One alert replaces separate opener cues",631)
    ui.openerButtons={}
    for i,choice in ipairs({{"signature_ghostly_garrote","Garrote aura"},{"signature_ghostly_ambush","Ambush aura"},
                            {"glyph_ghostly_garrote","Garrote icon"},{"glyph_ghostly_ambush","Ambush icon"}}) do
        local id,title=choice[1],choice[2]
        ui.openerButtons[id]=button(ui.openerOptions,(i-1)*158,28,150,title,function()
            if S.db.selected~="ghostly" then return end
            for index,skin in ipairs(choices()) do if skin.id==id then choose(index);break end end
        end)
    end
    section(q,192,"Position and size  |  Signature shapes share the common ring",631)
    ui.shapes={}
    local shapeW=math.floor(631/#S.shapes)
    for i,name in ipairs(S.shapes) do
        local shape=name
        ui.shapes[shape]=row(q,shapeW*(i-1),216,shapeW-5,25,name,function()
            local o=current()
            if o.locked or not signatureArt() or (S.byKey[S.db.selected].topOnly and shape~="Top") then return end
            o.shape=shape;S:ClampPosition(S.byKey[S.db.selected],o);S:Apply()
        end)
    end
    ui.size=adjust(q,1,253,196,"Size",10,250,"%","size",true)
    ui.opacity=adjust(q,216,253,196,"Opacity",5,100,"%","alpha")
    ui.aspect=adjust(q,431,253,196,"Aspect / thickness",25,200,"%","aspect",true)
    ui.x=adjust(q,1,298,196,"X offset",-math.ceil(UIParent:GetWidth()/2),math.ceil(UIParent:GetWidth()/2),"","x","x")
    ui.y=adjust(q,216,298,196,"Y offset",-math.ceil(UIParent:GetHeight()/2),math.ceil(UIParent:GetHeight()/2),"","y","y")
    ui.gap=adjust(q,431,298,196,"Side gap",0,900,"","gap","gap")
    ui.ringRow=frame(q,0,340,118,26)
    ui.ringCheck=check(ui.ringRow,0,0,"Follow ring",function() return current().ring end,function(v)
        local o,r=current()
        if o.locked or not signatureArt() then return end
        if v then o.ring=true else S:DetachRing(r,o) end
    end,118)
    ui.center=button(q,120,340,77,"Center",function()
        local o,r=current()
        if not o.locked then S:DetachRing(r,o);o.x,o.y=0,0;S:Apply() end
    end)
    label(q,211,346,"Glow:", "GameFontNormalSmall",39)
    ui.glowChoices={}
    local positions={{252,126},{384,85}}
    for i,id in ipairs(S.glowStyles) do
        local chosen=id
        local pos=positions[i]
        ui.glowChoices[id]=row(q,pos[1],340,pos[2],25,S.glowNames[id],function()
            current().glow=chosen
            S:Apply()
        end)
    end
end
local function gallery(p)
    ui.galleryTitle=label(p,1,2,"","GameFontNormalLarge",924)
    label(p,1,27,"Original spell-identity art. Select a glyph or signature matching your spell.","GameFontHighlightSmall",924)
    ui.artSearch=searchBox(p,14,40,265,function(q) artQuery=q;sheet=1 end)
    ui.artFilters={}
    for i,id in ipairs({"all","icon","aura"}) do
        local key=id;local names={all="All artwork",icon="Icons",aura="Auras"}
        ui.artFilters[id]=row(p,304+(i-1)*155,38,148,25,names[id],function() artFilter=key;sheet=1;S:Refresh() end)
    end
    ui.cells={}
    for i=1,pageSize do
        local f=row(p,((i-1)%4)*232,75+math.floor((i-1)/4)*117,226,109,"",function(self)
            if self.item then choose(self.choiceIndex) end
        end)
        f.title:ClearAllPoints()
        f.title:SetPoint("BOTTOM",f,"BOTTOM",0,8)
        f.title:SetWidth(216)
        f.title:SetJustifyH("CENTER")
        f.image=f:CreateTexture(nil,"ARTWORK")
        f.image:SetPoint("CENTER",f,"CENTER",0,8)
        f.image:SetBlendMode("BLEND")
        f.image:SetSize(83,68)
        f.emission=f:CreateTexture(nil,"OVERLAY")
        f.emission:SetPoint("CENTER",f.image,"CENTER",0,0)
        f.emission:SetBlendMode("BLEND")
        ui.cells[i]=f
    end
    local function advance(n)
        sheet=(sheet-1+n)%math.max(1,math.ceil(#galleryChoices()/pageSize))+1
        S:Refresh()
    end
    button(p,1,453,105,"< Prev",function() advance(-1) end)
    ui.pageNumber=label(p,116,460,"","GameFontHighlightSmall",148)
    ui.pageNumber:SetJustifyH("CENTER")
    button(p,274,453,106,"Next >",function() advance(1) end)
    label(p,402,460,"Click an artwork to select it for this spell.","GameFontHighlightSmall",330)
    button(p,772,453,151,"Edit aura",function() showTab(1) end)
end
local function options(p)
    local a=Core.db.alert
    local left=frame(p,0,0,450,506)
    local right=frame(p,474,0,450,506)
    rect(left,0,0,450,506,.055,.070,.088,.93)
    rect(left,0,0,450,1,.52,.39,.22,.85,"BORDER")
    rect(right,0,0,450,506,.055,.070,.088,.93)
    rect(right,0,0,450,1,.52,.39,.22,.85,"BORDER")
    local l=frame(left,14,10,422,485)
    local r=frame(right,14,10,422,485)
    section(l,0,"All auras",422)
    field(l,0,25,"Enable live auras",a,"enabled")
    field(l,210,25,"Alert sound",a,"sound",true)
    label(l,0,58,"Numeric timers, cooldown display and fade are independent per spell. Open Timers to edit font, size and position.","GameFontHighlightSmall",418)
    slider(l,2,130,418,"Master opacity",5,100,"%",function() return a.opacity*100 end,
        function(n) a.opacity=n/100 end)
    section(l,183,"Action bar highlights",422)
    local g=Core.db.classes.ROGUE.glow
    field(l,0,208,"Enable highlights",Core.db.glow,"enabled")
    field(l,0,238,"Riposte",g[14251],14251)
    field(l,210,238,"Shank",g[1329283],1329283)
    field(l,0,268,"Ambush",g[14278],8676)
    field(l,210,268,"Garrote",g[14278],703)
    label(l,0,308,"Ambush and Garrote follow Ghostly Strike. Button highlights work independently of the light effects.","GameFontHighlightSmall",418)
    section(l,354,"Shared signature ring",422)
    ui.ringRadius=slider(l,1,381,418,"Radius",60,360,"",function() return S.db.ring.radius end,function(n) S.db.ring.radius=n end)
    ui.ringX=slider(l,1,425,200,"Center X",-math.ceil(UIParent:GetWidth()/2),math.ceil(UIParent:GetWidth()/2),"",
        function() return S.db.ring.x end,function(n) S.db.ring.x=n end)
    ui.ringY=slider(l,215,425,200,"Center Y",-math.ceil(UIParent:GetHeight()/2),math.ceil(UIParent:GetHeight()/2),"",
        function() return S.db.ring.y end,function(n) S.db.ring.y=n end)
    section(r,0,"Editing and testing",422)
    label(r,0,29,"Start test for one spell, or Preview enabled to show the checked HUD. Unlock enabled lets you drag or resize those effects. Use /fifth test all only to inspect the full catalog.","GameFontHighlightSmall",418)
    label(r,0,95,"Your changes are saved per character. Closing this window or entering combat returns to live alerts.","GameFontHighlightSmall",418)
    section(r,152,"Timers and readable effects",422)
    label(r,0,180,"Numeric timers only. Native aura text uses client-owned time; readable cooldowns use real seconds. Timers tab has live layout samples, size, font and positioning.","GameFontHighlightSmall",418)
    section(r,270,"Diagnostics",422)
    button(r,0,296,200,"Run audit",function() Core:Report() end)
    button(r,216,296,200,"Print status",function() Core:Command("status") end)
    label(r,0,338,Core.build,"GameFontNormalSmall",419)
    button(r,0,369,200,"Preview full catalog",function()
        if S.demo=="all" then S:Stop() else S:Test("all") end
    end)
    ui.previewCooldown=button(r,216,369,200,"Preview cooldown",function()
        S.previewCooldown=not S.previewCooldown
        if not S.demo then S:Test("enabled") else S:Apply() end
    end)
    label(r,0,403,"Catalog includes disabled spells. Cooldown preview also shows two purple Premeditation points.","GameFontHighlightSmall",418)
    ui.language=button(r,216,445,200,"Language: English",switchLanguage)
    ui.previewTimer=button(r,0,445,200,"Preview timer sample",function()
        local nextValue=not S.previewTimer
        if nextValue then S:Test(S.db.selected);S.previewPremedTimer=nil;S.previewCooldown=nil end
        S.previewTimer=nextValue;S.previewTimerStart=GetTime();S:Apply()
    end)
end
local function comboLock(on)
    S:FinishDrag()
    S.db.combo.locked=not on
    if on and not groupMode() then S:Test("enabled") end
    S:Apply()
end
local orientationTurns={Bottom=0,Right=1,Top=2,Left=3}
local function comboOrientation(side)
    local c=S.db.combo
    if c.orientation==side then return end
    if not c.followRing then
        local turns=(orientationTurns[side]-orientationTurns[c.orientation])%4
        for _=1,turns do c.x,c.y=-c.y,c.x end
    end
    c.orientation=side
    S:Apply()
end
local function comboPage(p)
    local left=frame(p,0,0,450,506)
    local right=frame(p,474,0,450,506)
    rect(left,0,0,450,506,.055,.070,.088,.93)
    rect(left,0,0,450,1,.52,.39,.22,.85,"BORDER")
    rect(right,0,0,450,506,.055,.070,.088,.93)
    rect(right,0,0,450,1,.52,.39,.22,.85,"BORDER")
    local l=frame(left,14,10,422,485)
    local r=frame(right,14,10,422,485)
    local function c() return S.db.combo end
    local function writable() return not c().locked end
    local function independent() return writable() and not c().followRing end
    section(l,0,"Resource HUD",422)
    ui.comboOn=check(l,0,26,"Enable resource HUD",function() return c().on end,function(v) c().on=v end,206)
    ui.comboPulse=check(l,210,26,"Pulse glow at 5/5",function() return c().pulse end,function(v) c().pulse=v end,210)
    ui.comboCombat=check(l,0,54,"Only in combat",function() return c().combatOnly end,function(v) c().combatOnly=v end,208)
    ui.comboLock=button(l,210,55,208,"",function() comboLock(c().locked) end)
    ui.energyOn=check(l,0,82,"Energy arc",function() return c().energyOn end,function(v) c().energyOn=v end,208)
    ui.energyText=check(l,210,82,"Energy numbers",function() return c().energyText end,function(v) c().energyText=v end,208)
    section(l,113,"Orientation and curvature",422)
    ui.orientations={}
    for i,side in ipairs(S.orientations) do
        local chosen=side
        ui.orientations[side]=row(l,(i-1)*106,138,101,25,side,function()
            if writable() then comboOrientation(chosen) end
        end)
    end
    ui.comboFollow=check(l,0,168,"Follow shared ring",function() return c().followRing end,function(v)
        if writable() then c().followRing=v end
    end,208)
    ui.comboRadius=slider(l,211,166,208,"Own radius",60,360,"",function() return c().radius end,
        function(n) c().radius=n end,independent)
    ui.comboSize=slider(l,1,215,418,"Size",25,250,"%",function() return c().size end,function(n) c().size=n end,writable)
    ui.comboX=slider(l,1,260,200,"X offset",-math.ceil(UIParent:GetWidth()/2),math.ceil(UIParent:GetWidth()/2),"",
        function() return c().x end,function(n) c().x=n end,independent)
    ui.comboY=slider(l,215,260,200,"Y offset",-math.ceil(UIParent:GetHeight()/2),math.ceil(UIParent:GetHeight()/2),"",
        function() return c().y end,function(n) c().y=n end,independent)
    ui.comboReset=button(l,0,305,203,"Reset layout",function()
        if writable() then c().x,c().y,c().size,c().radius,c().orientation,c().followRing=0,-150,S.comboDefaultSize,150,"Bottom",true;S:Apply() end
    end)
    button(l,214,305,204,"Preview enabled",toggleAll)
    ui.comboGlow=button(l,0,342,208,"",function()
        local index=1
        for i,id in ipairs(S.glowStyles) do if c().glow==id then index=i;break end end
        c().glow=S.glowStyles[index%#S.glowStyles+1]
        S:Apply()
    end)
    ui.premed=check(l,210,342,"Premeditation effect",function() return c().premed end,function(v) c().premed=v end,208)
    ui.premedPulse=check(l,0,371,"Pulse violet glow",function() return c().premedPulse end,function(v) c().premedPulse=v end,210)
    ui.premedTimer=check(l,210,371,"Cooldown time",function() return c().premedTimer end,function(v) c().premedTimer=v end,208)
    ui.premedOutside=check(l,0,399,"Premed before combat",function() return c().premedOutside end,function(v) c().premedOutside=v end,208)
    ui.premedGained=check(l,210,399,"Color gained points",function() return c().premedGained end,function(v) c().premedGained=v end,208)
    ui.premedIntensity=slider(l,1,440,418,"Premeditation glow intensity",25,100,"%",function() return c().premedIntensity end,function(n) c().premedIntensity=n end)
    ui.bootKnifeGained=check(l,0,478,"Boot Knife points red",function() return c().bootKnifeGained end,function(v) c().bootKnifeGained=v end,208)
    ui.emptyOutOfCombat=check(l,210,478,"Empty CP outside combat",function() return c().emptyOutOfCombat end,function(v) c().emptyOutOfCombat=v end,208)
    section(r,0,"Combo points preview",422)
    ui.comboShape=button(r,0,23,418,"",function()
        local index=1
        for i,id in ipairs(S.comboStyles) do if c().shape==id then index=i;break end end
        c().shape=S.comboStyles[index%#S.comboStyles+1]
        S.comboRenderKey=nil;S:Apply()
    end)
    ui.comboPreview={}
    for j,n in ipairs({0,3,2}) do
        label(r,(j-1)*140,52,n.."/5  "..({"Normal","Premed ready","Premed gained"})[j],"GameFontHighlightSmall",138)
        for i=1,5 do
            local t=r:CreateTexture(nil,"ARTWORK")
            t:SetPoint("TOPLEFT",r,"TOPLEFT",(j-1)*140+(i-1)*24,-66)
            t:SetSize(24,24);t:SetBlendMode("BLEND")
            local glow
            if i<=n then
                glow=r:CreateTexture(nil,"OVERLAY")
                glow:SetPoint("CENTER",t,"CENTER",0,0)
                glow:SetSize(24,24)
                glow:SetBlendMode("ADD")
            end
            local edge,halo
            if j>1 then
                edge=r:CreateTexture(nil,"OVERLAY")
                edge:SetPoint("CENTER",t,"CENTER",0,0);edge:SetSize(24,24);edge:SetBlendMode("BLEND")
                if j==2 then halo=r:CreateTexture(nil,"BACKGROUND");halo:SetPoint("CENTER",t,"CENTER",0,0);halo:SetSize(24*S.comboPremedHaloScale,24*S.comboPremedHaloScale);halo:SetBlendMode("BLEND") end
            end
            ui.comboPreview[#ui.comboPreview+1]={tex=t,filled=i<=n,glow=glow,edge=edge,halo=halo,ready=j==2,credited=j==3 and i<=n}
        end
    end
    section(r,96,"Finisher hints",422)
    ui.comboHints=check(r,0,120,"Enable finisher hints",function() return c().hints end,function(v) c().hints=v end,208)
    ui.haloOpen=button(r,210,120,208,"Energy Halo settings",function() showTab(8) end)
    label(r,0,153,"Hints use your thresholds plus readable readiness, combo points and energy.","GameFontHighlightSmall",418)
    ui.finisherToggle,ui.finisherCP={},{}
    for i,key in ipairs(S.finisherKeys) do
        local k=key
        local y=190+(i-1)*47
        ui.finisherToggle[k]=check(r,0,y,S.finisherNames[k],function() return c().finishers[k].on end,
            function(v) c().finishers[k].on=v end,208)
        ui.finisherCP[k]=slider(r,215,y-2,200,"Combo threshold",1,5,"",function() return c().finishers[k].cp end,
            function(n) c().finishers[k].cp=n end)
    end
end
local function haloPage(p)
    rect(p,0,0,450,506,.055,.070,.088,.93)
    rect(p,474,0,450,506,.055,.070,.088,.93)
    local l=frame(p,14,10,422,485)
    local r=frame(p,488,10,422,485)
    local function h() return S.db.halo end
    local function writable() return not h().locked end
    section(l,0,"Energy Halo",422)
    ui.haloOn=check(l,0,26,"Enable Energy Halo",function() return h().on end,function(v)
        h().on=v
        if v and not groupMode() then S:Test("enabled") end
    end,206)
    ui.haloNumber=check(l,210,26,"Energy number",function() return h().showNumber end,
        function(v) h().showNumber=v end,208)
    ui.haloStealth=check(l,0,56,"Show in Stealth",function() return h().stealth end,
        function(v) h().stealth=v end,208)
    ui.haloLock=button(l,210,56,208,"",function()
        S:FinishDrag()
        h().locked=not h().locked
        if not h().locked and not groupMode() then S:Test("enabled") end
        S:Apply()
    end)
    section(l,90,"Halo style",422)
    ui.haloStyles={}
    for i,style in ipairs(S.haloStyles) do
        local selected=style
        local b=row(l,((i-1)%2)*210,114+math.floor((i-1)/2)*41,206,36,style,function()
            h().style=selected
            if h().on and not groupMode() then S:Test("enabled") else S:Apply() end
        end)
        b.title:SetWidth(127)
        local thumb=b:CreateTexture(nil,"OVERLAY")
        thumb:SetPoint("RIGHT",b,"RIGHT",-5,0)
        thumb:SetSize(64,29)
        local texture,left,right,top,bottom=S:HaloArt(100,"Regular",style)
        thumb:SetTexture(texture);thumb:SetTexCoord(left,right,top,bottom)
        b.preview=thumb
        ui.haloStyles[style]=b
    end
    section(l,209,"Preview charge",422)
    ui.haloSamples={}
    for i,n in ipairs({0,25,65,100}) do
        local charge=n
        ui.haloSamples[charge]=row(l,(i-1)*106,235,101,28,tostring(n).."%",function()
            S.haloSample=charge
            if not groupMode() then S:Test("enabled") else S:Apply() end
        end)
    end
    label(l,0,276,"Samples are previews only. Live energy is never guessed when the game restricts the data.",
        "GameFontHighlightSmall",418)
    button(l,0,330,208,"Preview enabled",toggleAll)
    button(l,210,330,208,"Back to Resource HUD",function() showTab(4) end)
    label(l,0,371,"Enable Halo and unlock it to drag in Canvas. Width and height control the ellipse independently.",
        "GameFontHighlightSmall",418)
    label(l,0,414,"The Halo is a 2D screen-space arc. It appears only in combat, or optionally in Stealth before combat.",
        "GameFontHighlightSmall",418)
    label(l,0,453,"While Halo is enabled the classic Energy arc is hidden. Your previous arc preferences stay saved.",
        "GameFontHighlightSmall",418)
    section(r,0,"Halo layout",422)
    ui.haloWidth=slider(r,0,30,418,"Halo width",80,600," px",function() return h().width end,
        function(n) h().width=n end,writable)
    ui.haloHeight=slider(r,0,82,418,"Halo height",30,260," px",function() return h().height end,
        function(n) h().height=n end,writable)
    ui.haloX=slider(r,0,134,418,"X offset",-math.ceil(UIParent:GetWidth()/2),math.ceil(UIParent:GetWidth()/2),"",
        function() return h().x end,function(n) h().x=n end,writable)
    ui.haloY=slider(r,0,186,418,"Y offset",-math.ceil(UIParent:GetHeight()/2),math.ceil(UIParent:GetHeight()/2),"",
        function() return h().y end,function(n) h().y=n end,writable)
    ui.haloThickness=button(r,0,242,418,"",function()
        local index=1
        for i,k in ipairs(S.haloThicknesses) do if h().thickness==k then index=i;break end end
        h().thickness=S.haloThicknesses[index%#S.haloThicknesses+1]
        S:Apply()
    end)
    button(r,0,290,418,"Reset Halo layout",function()
        if not writable() then return end
        local defaults=S:HaloSettings(nil)
        for _,k in ipairs({"width","height","x","y","thickness"}) do h()[k]=defaults[k] end
        S:Apply()
    end)
end
local function timerPage(p)
    local l=frame(p,14,10,422,485)
    local r=frame(p,488,10,422,485)
    rect(p,0,0,450,506,.055,.070,.088,.93)
    rect(p,474,0,450,506,.055,.070,.088,.93)
    local function chooseSpell(step)
        local index=1
        for i,row in ipairs(S.rows) do if row.key==S.db.selected then index=i;break end end
        selectSpell(S.rows[(index-1+step)%#S.rows+1].key)
    end
    section(l,0,"Spell timer • selected spell",422)
    ui.timerSpellName=label(l,0,27,"","GameFontNormalLarge",422)
    button(l,0,53,112,"< Previous",function() chooseSpell(-1) end)
    button(l,120,53,176,"Find spell (Auras)",function() showTab(1) end)
    button(l,304,53,112,"Next >",function() chooseSpell(1) end)
    check(l,0,84,"Enable numeric countdown",function() return current().timer end,function(v) current().timer=v end,422)
    local function timers(panel,read,y,prefix)
        local function cycle(field,list)
            local cfg=read()
            local at=1
            for i,v in ipairs(list) do if v==cfg[field] then at=i;break end end
            cfg[field]=list[at%#list+1];S:Apply()
        end
        ui[prefix.."Font"]=button(panel,0,y,205,"",function() cycle("font",S.timerFonts) end)
        ui[prefix.."Anchor"]=button(panel,215,y,205,"",function() cycle("anchor",S.timerAnchors) end)
        ui[prefix.."Size"]=slider(panel,0,y+44,418,"Font size",10,48," px",function() return read().size end,function(n) read().size=n end)
        ui[prefix.."X"]=slider(panel,0,y+88,418,"Horizontal offset",-500,500," px",function() return read().x end,function(n) read().x=n end)
        ui[prefix.."Y"]=slider(panel,0,y+132,418,"Vertical offset",-500,500," px",function() return read().y end,function(n) read().y=n end)
        local sample=panel:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        sample:SetPoint("CENTER",panel,"TOP",0,-(y+257))
        setText(sample,"30s")
        ui[prefix.."Sample"]=sample
    end
    timers(l,function() return current().timerConfig end,122,"spellTimer")
    ui.timerTest=button(l,0,307,418,"Preview spell timer",function()
        local nextValue=not S.previewTimer or S.demo~=S.db.selected
        if nextValue then
            S:Test(S.db.selected);S.previewPremedTimer=nil;S.previewCooldown=nil;S.previewTimerStart=GetTime()
        end
        S.previewTimer=nextValue;S:Apply()
    end)
    label(l,0,341,"Style sample (live layout via Preview).","GameFontHighlightSmall",418)
    label(l,0,428,"Offsets are relative to the selected aura. Use Canvas (top of editor) to move the menu out of the way. A preview is illustrative, never a live cooldown.","GameFontHighlightSmall",418)
    section(r,0,"Premeditation cooldown timer",422)
    check(r,0,27,"Enable numeric countdown",function() return S.db.combo.premedTimer end,function(v) S.db.combo.premedTimer=v end,422)
    label(r,0,62,"Independent text style. The default center is inside the resource arc, toward your character.","GameFontHighlightSmall",418)
    timers(r,function() return S.db.combo.premedTimerConfig end,122,"premedText")
    ui.premedTimerTest=button(r,0,307,418,"Preview Premed timer + 2 gained CP",function()
        local nextValue=not S.previewPremedTimer
        if nextValue then
            S:Test("enabled");S.previewTimer=nil;S.previewCooldown=nil;S.previewPremedStart=GetTime()
        end
        S.previewPremedTimer=nextValue;S:Apply()
    end)
    label(r,0,341,"Style sample (live layout via Preview).","GameFontHighlightSmall",418)
    label(r,0,428,"A real countdown only appears when the client provides readable cooldown time. Purple diamonds indicate confirmed Premeditation point gains.","GameFontHighlightSmall",418)
end
-- Native CDM is a separate, optional source. Manual is the untouched
-- FifthPoint alert workflow; none of these controls changes Blizzard's layout.
local function cdmPage(p)
    rect(p,0,0,450,506,.055,.070,.088,.93)
    rect(p,474,0,450,506,.055,.070,.088,.93)
    local l=frame(p,14,10,422,485)
    local r=frame(p,488,10,422,485)
    local function c() return S.db.cdm end
    section(l,0,"Cooldown Manager source",422)
    ui.cdmModes={}
    for i,mode in ipairs({"Manual","CDM","Hybrid"}) do
        local chosen=mode
        ui.cdmModes[mode]=row(l,(i-1)*140,28,135,28,mode,function()
            c().mode=chosen;S:Apply()
        end)
    end
    label(l,0,67,"Manual keeps your existing alerts. CDM uses selected Blizzard cooldowns; Hybrid combines both without duplicate readiness cues.", "GameFontHighlightSmall",418)
    section(l,122,"Blizzard selection",422)
    check(l,0,148,"Essential cooldowns",function()return c().essential end,function(v)c().essential=v end,208)
    check(l,210,148,"Utility cooldowns",function()return c().utility end,function(v)c().utility=v end,208)
    check(l,0,178,"Tracked buffs",function()return c().buffs end,function(v)c().buffs=v end,208)
    check(l,210,178,"Only in combat",function()return c().combatOnly end,function(v)c().combatOnly=v end,208)
    check(l,0,209,"Numeric cooldowns",function()return c().timer end,function(v)c().timer=v end,208)
    check(l,210,209,"Ready glow",function()return c().readyGlow end,function(v)c().readyGlow=v end,208)
    button(l,0,250,418,"Refresh Blizzard selection",function() S:Apply() end)
    ui.cdmStatus=label(l,0,287,"","GameFontNormal",418)
    label(l,0,328,"Choose spells in Blizzard's own Cooldown Manager. FifthPoint reads the saved list; it never changes Blizzard or EllesmereUI settings.", "GameFontHighlightSmall",418)
    label(l,0,390,"Unavailable or restricted values are never guessed. If the source is unavailable the existing manual alerts remain.", "GameFontHighlightSmall",418)
    section(r,0,"Cooldown icon layout",422)
    local function fieldSlider(x,y,w,title,key,low,high,unit)
        slider(r,x,y,w,title,low,high,unit or "",function()return c()[key]end,function(n)c()[key]=n end)
    end
    fieldSlider(0,30,200,"Icon size","size",16,96," px")
    fieldSlider(214,30,200,"Icon spacing","spacing",2,40," px")
    fieldSlider(0,78,418,"Icons per row","columns",1,16)
    fieldSlider(0,130,418,"X offset","x",-math.ceil(UIParent:GetWidth()/2),math.ceil(UIParent:GetWidth()/2))
    fieldSlider(0,182,418,"Y offset","y",-math.ceil(UIParent:GetHeight()/2),math.ceil(UIParent:GetHeight()/2))
    button(r,0,246,202,"Reset CDM layout",function()
        local defaults=S:CDMSettings(nil)
        for _,k in ipairs({"size","spacing","columns","x","y","locked"}) do c()[k]=defaults[k] end
        S:Apply()
    end)
    button(r,214,246,204,"Preview enabled",toggleAll)
    check(r,0,285,"Lock cooldown row",function()return c().locked end,function(v)c().locked=v end,418)
    label(r,0,324,"Use Canvas to keep the preview visible while arranging your combat HUD.", "GameFontHighlightSmall",418)
    label(r,0,374,"Ready glow means cooldown recovered, not energy, range or target readiness.", "GameFontHighlightSmall",418)
end
local function profilesPage(p)
    rect(p,0,0,450,506,.055,.070,.088,.93)
    rect(p,474,0,450,506,.055,.070,.088,.93)
    local l=frame(p,14,10,422,485)
    local r=frame(p,488,10,422,485)
    local includeLayout=false
    section(l,0,"Share your combat profile",422)
    label(l,0,28,"Export a text code to share with your guild. Copy it from the field below, or paste a code and validate it.", "GameFontHighlightSmall",418)
    local box=CreateFrame("EditBox",nil,l,"InputBoxTemplate")
    S:LocalizeFont(box)
    box:SetSize(412,28);box:SetPoint("TOPLEFT",l,"TOPLEFT",4,-78);box:SetAutoFocus(false)
    if box.SetMaxLetters then box:SetMaxLetters(S.profileMaxLength or 65536) end
    box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    ui.profileCode=box
    ui.profileStatus=label(l,0,118,"","GameFontHighlightSmall",418)
    local function status(msg) setText(ui.profileStatus,msg or "") end
    button(l,0,153,202,"Export profile",function()
        local code,err=S:ProfileExport()
        if code then
            box:SetText(code);if box.SetFocus then box:SetFocus() end
            if box.HighlightText then box:HighlightText() end
            status("Profile exported.")
        else status(err) end
    end)
    button(l,214,153,204,"Validate code",function()
        local ok,msg=S:ProfileValidate(box:GetText() or "");status(msg)
    end)
    check(l,0,195,"Import layout too",function()return includeLayout end,function(v)includeLayout=v end,418)
    label(l,0,228,"By default, import preserves your positions, sizes and CP shape. The Import button changes your current character's combat preferences.", "GameFontHighlightSmall",418)
    button(l,0,285,418,"Import profile",function()
        local ok,msg=S:ProfileImport(box:GetText() or "",includeLayout);status(msg)
    end)
    label(l,0,330,"Export your current profile before importing or applying a preset. Paste only FifthPoint profile codes.", "GameFontHighlightSmall",418)
    section(r,0,"Combat presets",422)
    ui.profileSpec="Subtlety";ui.profileMode="PvP";ui.profileSpecs={};ui.profileModes={}
    for i,spec in ipairs({"Assassination","Combat","Subtlety"}) do
        local chosen=spec
        ui.profileSpecs[spec]=row(r,(i-1)*140,30,135,28,spec,function() ui.profileSpec=chosen;S:Refresh() end)
    end
    for i,mode in ipairs({"PvP","PvE"}) do
        local chosen=mode
        ui.profileModes[mode]=row(r,(i-1)*210,76,205,28,mode,function() ui.profileMode=chosen;S:Refresh() end)
    end
    label(r,0,124,"Select a specialization and activity. A preset changes alert selections, not your personal layout or Energy settings.", "GameFontHighlightSmall",418)
    button(r,0,184,418,"Apply selected preset",function()
        local ok,msg=S:ApplyPreset(ui.profileSpec,ui.profileMode);setText(ui.presetStatus,msg or "")
    end)
    ui.presetStatus=label(r,0,225,"","GameFontHighlightSmall",418)
    label(r,0,266,"Presets are optional starting points, not automated rotations. Unlearned spells are never presented as ready.", "GameFontHighlightSmall",418)
end
local function poisonPage(p)
    local l=frame(p,12,10,430,480)
    local r=frame(p,480,10,420,480)
    local function o() return S.db.poison end
    section(l,0,"Poison reminder",418)
    ui.poisonEnable=check(l,0,28,"Enable poison reminder",function()return o().on end,function(v)o().on=v end,410)
    ui.poisonCombat=check(l,0,58,"Only in combat",function()return o().combatOnly end,function(v)o().combatOnly=v end,410)
    ui.poisonLabels=check(l,0,88,"Show MH / OH labels",function()return o().labels end,function(v)o().labels=v end,410)
    ui.poisonPulse=check(l,0,118,"Gentle pulse",function()return o().pulse end,function(v)o().pulse=v end,410)
    ui.poisonLock=check(l,0,148,"Lock poison reminder",function()return o().locked end,function(v)S:FinishDrag();o().locked=v end,410)
    ui.poisonPreview=button(l,0,188,410,"Preview poison reminder",function()
        if S.poisonPreview then S:Stop() else S.poisonPreview=true;S:Test("enabled") end
    end)
    label(l,0,235,"Shows only when a weapon is missing poison. Unknown or unreadable weapon data is ignored.", "GameFontHighlightSmall",410)
    label(l,0,290,"Preview is temporary. Enable and unlock the reminder to arrange it in Canvas.", "GameFontHighlightSmall",410)
    section(r,0,"Appearance",418)
    ui.poisonSize=slider(r,0,48,410,"Size",16,96," px",function()return o().size end,function(v)o().size=v end)
    ui.poisonAlpha=slider(r,0,100,410,"Opacity",5,100,"%",function()return o().alpha end,function(v)o().alpha=v end)
    local function unlocked()return not o().locked end
    ui.poisonX=slider(r,0,152,410,"Position X",-math.floor(UIParent:GetWidth()/2),math.floor(UIParent:GetWidth()/2),"",function()return o().x end,function(v)o().x=v end,unlocked)
    ui.poisonY=slider(r,0,204,410,"Position Y",-math.floor(UIParent:GetHeight()/2),math.floor(UIParent:GetHeight()/2),"",function()return o().y end,function(v)o().y=v end,unlocked)
end
local function mark(b,on)
    b.marker:SetShown(on)
    if b.accent then b.accent:SetShown(on) end
end
local function artShape(art,o,path)
    if type(path)=="string" then
        if path:find("glyph_",1,true) then return 66,66 end
        if path:find("_top",1,true) then return 96,36 end
        if path:find("_side",1,true) then return 72,96 end
    end
    return 66,66
end
local function paintSample(t,g,r,o,art,small)
    local sample={art=art,shape=o.shape,glow=o.glow,aspect=o.aspect,ring=o.ring,size=o.size}
    local sig=S:UsesSignature(r,sample)
    local shape=sig and S:SignatureShape(r,sample) or "Natural"
    local path=S:ArtPath(r,sample,shape)
    local w,h=artShape(art,o,path)
    if sig then
        local aspect=S:SignatureAspect(sample)
        if shape=="Top" or shape=="Bottom" then h=h*aspect else w=w*aspect end
    end
    if small then
        local f=math.min(1,82/w,62/h);w,h=w*f,h*f
    end
    w,h=S:SignatureRenderSize(r,sample,w,h)
    t:SetSize(w,h)
    t:SetTexture(path)
    local u1,u2,v1,v2=S:SignatureTexCoords(r,sample,shape=="Right")
    t:SetTexCoord(u1,u2,v1,v2)
    if g then
        local R,G,B=S:GlowColor(r,sample)
        g:SetTexture(S:GlowPath(path))
        g:SetSize(w,h)
        g:SetTexCoord(u1,u2,v1,v2)
        g:SetShown(R~=nil)
        if R then g:SetVertexColor(R,G,B,1);g:SetAlpha(S:GlowAlpha(false,1)) end
    end
    t:SetDesaturated(false)
    t:SetVertexColor(1,1,1,1)
end
function S:UpdateTimerSamples(now)
    if not self.panel or not self.panel:IsShown() or page~=5 then return end
    if self.previewTimer then setText(ui.spellTimerSample,self:TimerText(30-((now-(self.previewTimerStart or now))%30))) end
    if self.previewPremedTimer then setText(ui.premedTextSample,self:TimerText(90-((now-(self.previewPremedStart or now))%90))) end
end
function S:Refresh()
    if not self.panel or not self.panel:IsShown() or drawing then return end
    drawing=true
    local o,r=current()
    for i,tab in ipairs(ui.tabs) do
        mark(tab,page==i)
        ui.pages[i]:SetShown(page==i)
    end
    local rows=filteredSpells()
    local pages=math.max(1,math.ceil(#rows/spellPageSize))
    if lastSelected~=r.key then
        lastSelected=r.key
        for i,row in ipairs(rows) do if row.key==r.key then spellPage=math.ceil(i/spellPageSize);break end end
        sheet=1
    end
    spellPage=math.max(1,math.min(pages,spellPage))
    setText(ui.spellPage,spellPage.." / "..pages.." ("..#rows..")")
    local enabledCount=0
    for key,b in pairs(ui.spells) do
        b:Hide();mark(b,key==r.key);setText(b.state,status(self.db[key].on))
        if self.db[key].on then enabledCount=enabledCount+1 end
    end
    for j=1,spellPageSize do
        local row=rows[(spellPage-1)*spellPageSize+j]
        if row then local b=ui.spells[row.key];local parent=b:GetParent();b:ClearAllPoints();b:SetPoint("TOPLEFT",parent,"TOPLEFT",7,-(59+(j-1)*23));b:Show() end
    end
    local sigAvailable=S:CanSignature(r)
    ui.ownAura:SetShown(sigAvailable)
    ui.openerOptions:SetShown(r.key=="ghostly")
    for id,b in pairs(ui.openerButtons) do b:SetAlpha(o.art==id and 1 or .82) end
    setText(ui.availability,r.topOnly and "Own icon + top aura available" or sigAvailable and "Own icon + signature aura available" or "Own icon only • no signature aura")
    local sig=signatureArt()
    for shape,b in pairs(ui.shapes) do
        mark(b,shape==S:SignatureShape(r,o) and sig)
        b:SetAlpha((o.locked or not sig or (r.topOnly and shape~="Top")) and .52 or 1)
    end
    ui.ringRow:SetShown(sig)
    ui.ringRow:SetAlpha(o.locked and .52 or 1)
    ui.center:SetAlpha(o.locked and .5 or 1)
    setText(ui.name,r.name)
    setText(ui.desc,r.desc or "")
    ui.combatRow:SetShown(not r.aura and not r.stealthState)
    ui.cooldownRow:SetShown(r.ready==true or r.cooldownCapable==true)
    local skin=self.skinByID[o.art]
    setText(ui.texture,skin and skin.name or "Choose visual")
    paintSample(ui.selectedArt,ui.selectedGlow,r,o,o.art,true)
    for id,b in pairs(ui.glowChoices) do mark(b,id==o.glow) end
    setText(ui.test,self.demo and "Stop test" or "Start test")
    setText(ui.allTest,self.demo=="enabled" and "Stop preview" or "Preview enabled")
    setText(ui.lock,o.locked and "Unlock" or "Lock")
    local mode=self.demo=="all" and "Catalog diagnostic" or (self.demo=="enabled" and "Preview checked HUD" or
        (self.demo and "Testing" or (Core.db.alert.enabled and "Live" or "Live off")))
    if self.demo and self.previewCooldown then mode=mode.." / cooldown sim" end
    setText(ui.footer,gold..r.name.."|r  /  "..(o.locked and "Locked" or "Unlocked").."  /  "..mode)
    local hint="Unlock to test and move or resize this spell. Drag the menu itself to move it aside."
    if not o.locked then
        hint=self.demo and "Drag the aura to move it or scroll over it to resize. Move the menu aside if necessary." or "Start test to edit the effect directly on screen."
    elseif self.demo then hint="Unlock to drag or resize. Stop test to return to live alerts." end
    if groupMode() then hint="Select in list or drag unlocked effects. Scroll to resize." end
    if self.demo=="enabled" and enabledCount==0 and not self.db.combo.on and not self.db.halo.on and not self.db.poison.on and not self.poisonPreview then
        hint="No enabled elements. Check spells or enable combo points to preview them."
    end
    setText(ui.hint,hint)
    setText(ui.canvasStatus,gold..enabledCount.." checked spells|r  /  "..(self.db.combo.on and "Combo on" or "Combo off").."  /  "..mode)
    setText(ui.canvasTest,self.demo=="enabled" and "Stop" or "Preview")
    local g=self.db.canvasGuide
    setText(ui.guideSnap,"Snap: "..g.snap)
    setText(ui.guideTarget,canvasTarget=="Spell" and ("Spell: "..r.name) or (canvasTarget=="Halo" and "Energy Halo" or (canvasTarget=="Poison" and "Poison reminder" or "Resource HUD")))
    local canPlace=canvasTarget=="Spell" and not o.locked and
        (self.demo==r.key or self.demo=="all" or (self.demo=="enabled" and o.on))
        or canvasTarget=="Combo" and self.db.combo.on and not self.db.combo.locked and groupMode()
        or canvasTarget=="Halo" and self.db.halo.on and not self.db.halo.locked and groupMode()
        or canvasTarget=="Poison" and (self.db.poison.on or self.poisonPreview) and not self.db.poison.locked and groupMode()
    for side,b in pairs(ui.guidePlaces) do
        local enabled=canPlace and (side~="Pair" or (canvasTarget=="Spell" and sig and self:SignatureShape(r,o)=="Sides"))
        b:SetAlpha(enabled and 1 or .42)
    end
    setText(ui.unlockAll,self.demo=="all" and "Unlock catalog" or "Unlock enabled")
    setText(ui.lockAll,self.demo=="all" and "Lock catalog" or "Lock enabled")
    setText(ui.previewCooldown,self.previewCooldown and "Preview active" or "Preview cooldown")
    setText(ui.previewTimer,self.previewTimer and "Hide timer sample" or "Preview timer sample")
    setText(ui.timerSpellName,r.name)
    setText(ui.timerTest,self.previewTimer and "Hide spell timer sample" or "Preview spell timer")
    setText(ui.premedTimerTest,self.previewPremedTimer and "Hide Premed sample" or "Preview Premed timer + 2 gained CP")
    for prefix,cfg in pairs({spellTimer=o.timerConfig,premedText=self.db.combo.premedTimerConfig}) do
        setText(ui[prefix.."Font"],"Font: "..cfg.font)
        setText(ui[prefix.."Anchor"],"Position: "..cfg.anchor)
        local text=ui[prefix.."Sample"]
        if text.SetFont then pcall(text.SetFont,text,self.timerFontPaths[cfg.font],cfg.size,"OUTLINE") end
        text:SetSize(cfg.size*4.5,cfg.size*1.6)
        setText(text,prefix=="spellTimer" and "30s" or "1:30")
    end
    local lang=self.db.language=="csCZ" and "Language: Czech" or (self.db.language=="deDE" and "Language: German" or "Language: English")
    setText(ui.language,lang)
    setText(ui.languageHeader,lang)
    setText(ui.comboGlow,"Glow: "..self.glowNames[self.db.combo.glow])
    setText(ui.comboShape,"CP shape: "..self.db.combo.shape)
    setText(ui.haloLock,self.db.halo.locked and "Unlock Halo" or "Lock Halo")
    setText(ui.haloThickness,"Thickness: "..self.db.halo.thickness)
    for key,b in pairs(ui.haloStyles) do mark(b,key==self.db.halo.style) end
    for charge,b in pairs(ui.haloSamples) do mark(b,charge==(self.haloSample or 65)) end
    setText(ui.comboLock,self.db.combo.locked and "Unlock combo points" or "Lock combo points")
    ui.comboReset:SetAlpha(self.db.combo.locked and .52 or 1)
    for side,b in pairs(ui.orientations) do
        mark(b,side==self.db.combo.orientation)
        b:SetAlpha(self.db.combo.locked and .52 or 1)
    end
    if page==2 then
        local list=galleryChoices()
        local pages=math.max(1,math.ceil(#list/pageSize));sheet=math.max(1,math.min(pages,sheet))
        setText(ui.galleryTitle,r.name.."   /   "..(S:CanSignature(r) and "Icon + aura" or "Icon only").."   /   "..#list.." matches")
        setText(ui.pageNumber,sheet.." / "..pages)
        for id,b in pairs(ui.artFilters) do mark(b,id==artFilter) end
        for i,b in ipairs(ui.cells) do
            local index=(sheet-1)*pageSize+i
            local match=list[index]
            local item=match and match.skin
            b.item=item
            b.choiceIndex=match and match.index
            b:SetShown(item~=nil)
            if item then
                setText(b.title,(S:IsSignatureArt(item.id) and "[AURA] " or "[ICON] ")..item.name)
                paintSample(b.image,b.emission,r,o,item.id,false)
                mark(b,item.id==o.art)
            end
        end
    end
    if page==4 then
        local base=self:ComboTextureBase(self.db.combo)
        local R,G,B=self:GlowColor(nil,self.db.combo)
        for _,item in ipairs(ui.comboPreview) do
            item.tex:SetTexture(base..(item.filled and (item.credited and self.db.combo.premedGained and "purple" or "on") or "off")..".tga")
            if item.halo then
                item.halo:SetTexture(base.."premed_halo.tga");item.halo:SetVertexColor(.61,.24,1,1);item.halo:SetAlpha(self.db.combo.premedIntensity/100*.9);item.halo:SetShown(self.db.combo.premed)
            end
            if item.edge then
                item.edge:SetTexture(base.."premed.tga")
                if item.ready then item.edge:SetVertexColor(.88,.67,.96,1);item.edge:SetAlpha(.8)
                else item.edge:SetVertexColor(.52,.55,.61,1);item.edge:SetAlpha(.46) end
                item.edge:SetShown(self.db.combo.premed)
            end
            if item.glow then
                item.glow:SetTexture(base.."on_glow.tga")
                item.glow:SetShown(R~=nil)
                if R then if item.credited and self.db.combo.premedGained then item.glow:SetVertexColor(.65,.53,1,1) else item.glow:SetVertexColor(R,G,B,1) end;item.glow:SetAlpha(self:ComboGlowAlpha(false,1)) end
            end
        end
    end
    if ui.cdmStatus then
        local state,count,origin=self:CDMStatus()
        setText(ui.cdmStatus,S:L(state).." / "..(count or 0).." "..S:L("spells").." / "..S:L(origin or "Unavailable"))
        for mode,b in pairs(ui.cdmModes) do mark(b,self.db.cdm.mode==mode) end
    end
    if ui.profileSpecs then
        for spec,b in pairs(ui.profileSpecs) do mark(b,spec==ui.profileSpec) end
        for mode,b in pairs(ui.profileModes) do mark(b,mode==ui.profileMode) end
    end
    if ui.poisonPreview then setText(ui.poisonPreview,self.poisonPreview and "Hide poison preview" or "Preview poison reminder") end
    for _,fn in ipairs(bindings) do fn() end
    -- Hidden pages have no trustworthy glyph metrics; repaint once visible.
    if self.db.language=="csCZ" or self.db.language=="deDE" then
        for widget,original in pairs(texts) do
            if widget.IsVisible and widget:IsVisible() then S:PaintLocalizedText(widget,S:L(original)) end
        end
    end
    drawing=false
end
local function build()
    local name=type(UISpecialFrames)=="table" and not _G.FifthPointControls and "FifthPointControls" or nil
    local p=CreateFrame("Frame",name,UIParent,BackdropTemplateMixin and "BackdropTemplate" or nil)
    p:Hide()
    if name then table.insert(UISpecialFrames,name) end
    p:SetSize(W,H)
    p:SetScale(math.min(1,UIParent:GetWidth()/(W+28),UIParent:GetHeight()/(H+28)))
    p:SetPoint("LEFT",UIParent,"LEFT",16,0)
    p:SetFrameStrata("FULLSCREEN_DIALOG")
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",function(self) if allowed() then self:StartMoving() end end)
    p:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    local main=frame(p,0,0,W,H)
    local compact=frame(p,0,0,CW,CH)
    compact:Hide()
    local function canvasMode(on)
        S:FinishDrag()
        S.canvasActive=on
        p:SetSize(on and CW or W,on and CH or H)
        main:SetShown(not on)
        compact:SetShown(on)
        S:UpdateCanvasGuides()
    end
    ui.canvasMode=canvasMode
    p:SetScript("OnHide",function(self)
        self:StopMovingOrSizing()
        canvasMode(false)
        if S.demo then S:Stop() end
    end)
    if p.SetBackdrop then
        pcall(p.SetBackdrop,p,{bgFile="Interface/Tooltips/UI-Tooltip-Background",edgeFile="Interface/DialogFrame/UI-DialogBox-Border",edgeSize=24,insets={left=5,right=5,top=5,bottom=5}})
    end
    rect(main,7,7,W-14,H-14,.027,.039,.055,.98)
    local header=main:CreateTexture(nil,"BORDER")
    header:SetPoint("TOPLEFT",main,"TOPLEFT",8,-7);header:SetSize(W-16,56)
    header:SetTexture("Interface/DialogFrame/UI-DialogBox-Background")
    header:SetVertexColor(.35,.38,.48,.8)
    rect(main,1,61,W-2,1,.58,.43,.22,.9,"BORDER")
    -- Decorative Rogue spell medallions use FifthPoint's own paintings.
    for i,key in ipairs({"backstab","premeditation","stealth"}) do
        local x=666+(i-1)*65
        rect(main,x,11,52,44,.42,.31,.18,.9,"BORDER")
        rect(main,x+1,12,50,42,.038,.045,.055,1,"BORDER")
        local art=main:CreateTexture(nil,"ARTWORK")
        art:SetPoint("TOPLEFT",main,"TOPLEFT",x+5,-12);art:SetSize(42,42)
        art:SetTexture("Interface/AddOns/FifthPoint/textures/identity/glyph_"..key..".tga")
        art:SetAlpha(.92)
    end
    rect(main,0,0,W,2,.79,.60,.34,1,"BORDER")
    rect(main,0,H-2,W,2,.47,.36,.19,1,"BORDER")
    rect(main,0,0,2,H,.47,.36,.19,1,"BORDER")
    rect(main,W-2,0,2,H,.47,.36,.19,1,"BORDER")
    local logo=main:CreateTexture(nil,"ARTWORK")
    logo:SetTexture("Interface/AddOns/FifthPoint/textures/FifthPoint")
    logo:SetSize(46,46)
    logo:SetPoint("TOPLEFT",main,"TOPLEFT",14,-7)
    label(main,72,9,"FIFTH POINT","GameFontNormalLarge")
    label(main,72,34,"ROGUE HUD   •   "..Core.version,"GameFontDisableSmall",300)
    ui.canvas=button(main,390,18,82,"Canvas",function()
        if not S.previewTimer and not S.previewPremedTimer and S.demo~="enabled" then S:Test("enabled") end
        canvasMode(true)
    end)
    ui.languageHeader=button(main,482,18,164,"Language: English",switchLanguage)
    button(main,904,18,40,"X",function() p:Hide() end)
    ui.tabs,ui.pages={},{}
    local builders={alerts,gallery,options,comboPage,timerPage,cdmPage,profilesPage,haloPage,poisonPage}
    for i,title in ipairs({"Auras","Artwork","Options","Resource HUD","Timers","Cooldowns","Profiles","Energy Halo","Poison"}) do
        local n=i
        ui.tabs[i]=row(main,18+(i-1)*102,68,99,30,gold..title.."|r",function() showTab(n) end)
        ui.pages[i]=frame(main,18,108,inner,506)
        builders[i](ui.pages[i])
    end
    rect(main,18,623,inner,1,.65,.5,.31,.52)
    ui.footer=label(main,18,632,"","GameFontHighlightSmall",924)
    ui.test=button(main,18,654,148,"Start test",toggle)
    ui.lock=button(main,171,654,145,"Unlock",function() unlock(current().locked) end)
    ui.reset=button(main,321,654,151,"Reset appearance",resetSpell)
    ui.allTest=button(main,477,654,151,"Preview enabled",toggleAll)
    ui.unlockAll=button(main,633,654,151,"Unlock enabled",function() lockAll(false) end)
    ui.lockAll=button(main,789,654,153,"Lock enabled",function() lockAll(true) end)
    ui.hint=label(main,18,692,"","GameFontHighlightSmall",924)
    rect(compact,0,0,CW,CH,.027,.039,.055,.97)
    rect(compact,0,0,CW,2,.79,.60,.34,1,"BORDER")
    rect(compact,0,CH-2,CW,2,.47,.36,.19,1,"BORDER")
    label(compact,8,7,"FIFTH POINT / CANVAS","GameFontNormalSmall",CW-16)
    ui.canvasStatus=label(compact,8,27,"","GameFontHighlightSmall",CW-16)
    ui.canvasTest=button(compact,8,49,85,"Preview",toggleAll)
    ui.canvasAll=button(compact,97,49,110,"Unlock enabled",function() lockAll(false) end)
    ui.canvasLock=button(compact,211,49,106,"Lock enabled",function() lockAll(true) end)
    ui.canvasExpand=button(compact,321,49,131,"Full settings",function() canvasMode(false) end)
    section(compact,80,"Layout guides  |  Edit only",CW)
    local function g() return S.db.canvasGuide end
    ui.guideGrid=check(compact,8,102,"Grid",function()return g().grid end,function(v)g().grid=v end,74)
    ui.guideCircle=check(compact,82,102,"Circle",function()return g().circle end,function(v)g().circle=v end,78)
    ui.guideCross=check(compact,160,102,"Center axes",function()return g().cross end,function(v)g().cross=v end,110)
    ui.guideSnap=button(compact,274,102,178,"Snap: Off",function()
        local modes={"Off","Grid","Ring","Axis"}
        for i,mode in ipairs(modes) do if g().snap==mode then
            g().snap=modes[i%#modes+1];break
        end end
        if g().snap=="Grid" then g().grid=true elseif g().snap=="Ring" then g().circle=true elseif g().snap=="Axis" then g().cross=true end
        S:Apply()
    end)
    local function gs(x,y,title,key,low,high)
        return slider(compact,x,y,211,title,low,high,"",function()return g()[key]end,function(n)g()[key]=n end)
    end
    ui.guideSpacing=gs(8,137,"Grid spacing","spacing",20,120)
    ui.guideRadius=gs(241,137,"Circle radius","radius",60,360)
    ui.guideX=gs(8,173,"Center X","x",-math.floor(UIParent:GetWidth()/2),math.floor(UIParent:GetWidth()/2))
    ui.guideY=gs(241,173,"Center Y","y",-math.floor(UIParent:GetHeight()/2),math.floor(UIParent:GetHeight()/2))
    ui.guideReset=button(compact,8,211,100,"Screen center",function()g().x,g().y=0,0;S:Apply() end)
    ui.guideMatch=button(compact,112,211,104,"HUD ring",function()g().x,g().y,g().radius=S.db.ring.x,S.db.ring.y,S.db.ring.radius;S:Apply() end)
    ui.guideTarget=button(compact,220,211,232,"Spell",function()
        if canvasTarget=="Spell" then canvasTarget="Combo"
        elseif canvasTarget=="Combo" and S.db.halo.on then canvasTarget="Halo"
        elseif (canvasTarget=="Combo" or canvasTarget=="Halo") and (S.db.poison.on or S.poisonPreview) then canvasTarget="Poison"
        else canvasTarget="Spell" end
        S:Refresh()
    end)
    label(compact,8,240,"Place unlocked:", "GameFontNormalSmall",104)
    ui.guidePlaces={}
    for i,side in ipairs({"Center","Top","Bottom","Left","Right","Pair"}) do
        local target=side
        ui.guidePlaces[side]=button(compact,8+(i-1)*74,255,70,side,function()
            if canvasTarget=="Spell" then S:CanvasPlaceSpell(target)
            elseif canvasTarget=="Halo" and target~="Pair" then S:CanvasPlaceEnergyHalo(target)
            elseif canvasTarget=="Combo" and target~="Pair" then S:CanvasPlaceCombo(target)
            elseif canvasTarget=="Poison" and target~="Pair" then S:CanvasPlacePoison(target) end
        end)
    end
    S.panel=p
    S.ui=ui
end
function Core:OpenSignals(tab)
    if not S.db or not allowed() then print(S:L("Fifth Point | Open settings outside combat."));return false end
    if not S.panel then build()
    elseif S.panel:IsShown() and not tab then S.panel:Hide();return false end
    S.panel:Show()
    if tab and ui.canvasMode then ui.canvasMode(false) end
    showTab(tab or 1)
    return true
end
local function register()
    if not Settings or not Settings.RegisterCanvasLayoutCategory or not Settings.RegisterAddOnCategory then
        Core:Note("Settings shortcut unavailable. Use /fifth.");return
    end
    local p=CreateFrame("Frame",nil,UIParent)
    label(p,18,17,"Fifth Point","GameFontNormalLarge")
    label(p,18,58,"Use /fifth outside combat. Close Settings to see the full preview.","GameFontHighlight",450)
    button(p,18,109,184,"Open Fifth Point",function() Core:OpenSignals(1) end)
    local category=Settings.RegisterCanvasLayoutCategory(p,"Fifth Point")
    Settings.RegisterAddOnCategory(category)
end
function Core:RegisterSettings()
    if self.menuTried or Core.locked() then return end
    self.menuTried=true
    if not pcall(register) then self:Note("Settings shortcut unavailable. Use /fifth.") end
end
-- An ordinary addon-owned minimap shortcut. The map is never moved or
-- modified. Right-drag is optional; the left click remains a simple toggle.
local function minimapPosition(b)
    local angle=math.rad(Core.db.minimap.angle)
    local x=math.cos(angle)*(Minimap:GetWidth()/2+5)
    local y=math.sin(angle)*(Minimap:GetHeight()/2+5)
    b:ClearAllPoints()
    b:SetPoint("CENTER",Minimap,"CENTER",x,y)
end
local function moveMinimap(b)
    if not allowed() then b:SetScript("OnUpdate",nil);return end
    local x,y=GetCursorPosition()
    local cx,cy=Minimap:GetCenter()
    local scale=Minimap:GetEffectiveScale()
    if not (S.number(x) and S.number(y) and S.number(cx) and S.number(cy) and S.number(scale) and scale>0) then return end
    local dx,dy=x/scale-cx,y/scale-cy
    if dx==0 and dy==0 then return end
    local angle
    if dx==0 then angle=dy>0 and math.pi/2 or -math.pi/2
    else
        angle=math.atan(dy/dx)
        if dx<0 then angle=angle+math.pi end
    end
    Core.db.minimap.angle=math.deg(angle)%360
    minimapPosition(b)
end
local function makeMinimap()
    local b=CreateFrame("Button",nil,Minimap)
    b:Hide()
    b:SetSize(32,32)
    b:SetFrameStrata("MEDIUM")
    if Minimap.GetFrameLevel and b.SetFrameLevel then b:SetFrameLevel(Minimap:GetFrameLevel()+8) end
    b:EnableMouse(true)
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetTexture("Interface/AddOns/FifthPoint/textures/FifthPoint")
    icon:SetSize(25,25)
    icon:SetPoint("CENTER",b,"CENTER",0,0)
    local highlight=b:CreateTexture(nil,"HIGHLIGHT")
    highlight:SetAllPoints(b)
    highlight:SetColorTexture(1,.82,.39,.18)
    b:SetScript("OnClick",function() Core:OpenSignals() end)
    local draggable=type(GetCursorPosition)=="function" and Minimap.GetCenter and Minimap.GetEffectiveScale
    if draggable then
        b:RegisterForDrag("RightButton")
        b:SetScript("OnDragStart",function(self)
            if allowed() then self:SetScript("OnUpdate",moveMinimap) end
        end)
        b:SetScript("OnDragStop",function(self)
            self:SetScript("OnUpdate",nil)
            moveMinimap(self)
        end)
        b:SetScript("OnHide",function(self) self:SetScript("OnUpdate",nil) end)
    end
    -- Own tooltip: applying Czech fonts here never changes shared GameTooltip.
    local tip=CreateFrame("Frame",nil,UIParent)
    tip:SetFrameStrata("TOOLTIP");tip:SetSize(250,draggable and 66 or 47)
    tip:SetPoint("RIGHT",b,"LEFT",-8,0);tip:EnableMouse(false);tip:SetClampedToScreen(true)
    rect(tip,0,0,250,draggable and 66 or 47,.025,.028,.034,.97)
    rect(tip,0,0,250,1,.65,.5,.31,1)
    label(tip,8,7,"Fifth Point","GameFontNormal")
    label(tip,8,26,"Left-click: Open / close editor","GameFontHighlightSmall",234)
    if draggable then label(tip,8,44,"Right-drag: Move minimap icon","GameFontHighlightSmall",234) end
    tip:Hide()
    b:SetScript("OnEnter",function() tip:Show() end)
    b:SetScript("OnLeave",function() tip:Hide() end)
    S.minimapTooltip=tip
    minimapPosition(b)
    b:Show()
    S.minimap=b
end
function Core:RegisterMinimap()
    if S.minimap or self.minimapTried or not allowed() or not Minimap then return end
    self.minimapTried=true
    if not pcall(makeMinimap) then self:Note("Minimap shortcut unavailable. Use /fifth.") end
end
function Core:Command(msg)
    local k,arg=msg:lower():match("^%s*(%S*)%s*(%S*)")
    if not S.db then return end
    if k=="" then self:OpenSignals()
    elseif k=="cz" or k=="cs" or k=="en" or k=="de" then
        if not allowed() then print(S:L("Fifth Point | Open settings outside combat."));return end
        local lang=k=="de" and "deDE" or (k=="en" and "enUS" or "csCZ")
        if S.db.language~=lang then switchLanguage(lang) end
        print(S:L(lang=="csCZ" and "Fifth Point | Language: Czech" or (lang=="deDE" and "Fifth Point | Language: German" or "Fifth Point | Language: English")))
    elseif k=="stop" or (k=="test" and arg=="off") then
        if S.demo then S:Stop() end
    elseif k=="test" or k=="unlock" or k=="lock" or k=="edit" then
        local key=arg=="" and S.db.selected or arg
        if not S.byKey[key] and key~="all" and key~="enabled" then print(S:L("Fifth Point | Unknown spell. Use /fifth list."));return end
        if not self:OpenSignals(1) then return end
        if k=="test" and S.demo==key then S:Stop();return end
        if k=="test" then S:Test(key)
        elseif key=="all" or key=="enabled" then lockAll(k=="lock")
        else selectSpell(key);unlock(k~="lock") end
    elseif k=="base" then self:OpenSignals(3)
    elseif k=="timers" or k=="timer" then self:OpenSignals(5)
    elseif k=="cdm" then self:OpenSignals(6)
    elseif k=="profiles" or k=="profile" then self:OpenSignals(7)
    elseif k=="halo" then self:OpenSignals(8)
    elseif k=="poison" then self:OpenSignals(9)
    elseif k=="combo" or k=="resource" then self:OpenSignals(4)
    elseif k=="themes" or k=="textures" or k=="artwork" then self:OpenSignals(2)
    elseif k=="list" then
        local keys={}
        for _,r in ipairs(S.rows) do keys[#keys+1]=r.key end
        print("Fifth Point | "..table.concat(keys,", "))
    elseif k=="status" then
        print("Fifth Point "..self.version.." | "..S:L("Test").." "..(S.demo or S:L("Off")).." | "..S:L("Live auras").." "..S:L(status(self.db.alert.enabled)))
        for _,r in ipairs(S.rows) do
            local o=S.db[r.key]
            local mode=r.aura and (S.native[r.key] and "native" or "readable only") or (S.ids[r.key] or "not learned")
            print(S:L(r.name).." | "..S:L(status(o.on)).." | "..S:L(mode).." | "..S:L(S.skinByID[o.art].name).." | "..o.size.."%"..(o.combatOnly and (" | "..S:L("combat only")) or ""))
        end
    else print("/fifth  /fifth test [spell|enabled|all]  /fifth unlock [spell|all]  /fifth lock  /fifth combo  /fifth cdm  /fifth profiles  /fifth halo  /fifth poison   /fifth artwork  /fifth cz  /fifth de  /fifth en  /fifth stop  /fifth list  /fifth status  /fifth audit") end
end
