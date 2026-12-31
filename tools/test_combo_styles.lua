-- Runs in the full addon simulation (test.lua), including real settings
-- normalization, Resource HUD controls, timer preview and combat events.
return function(s,ui,c,click,fire,setPoints,setTarget,secret,near)
    local p=s.db.combo
    local expected={Diamond="combo_",Orb="combo_orb_",["Shank Blade"]="combo_shank_"}
    local function path(t,suffix)
        return t.source and t.source:match("resource\\"..suffix.."%.tga$")
    end
    local function assets(shape,n,gained)
        local prefix=expected[shape]
        for i=1,5 do
            local lit=i<=n
            assert(path(s.comboTextures[i],prefix..(lit and (gained and i<=gained and "purple" or "on") or "off")),shape.." point "..i)
            assert(path(s.comboGlows[i],prefix.."on_glow"),shape.." glow")
            assert(path(s.comboPremedEdges[i],prefix.."premed"),shape.." edge")
            assert(path(s.comboPremedHalos[i],prefix.."premed_halo"),shape.." halo")
        end
    end
    assert(p.shape=="Diamond" and #s.comboStyles==3)
    setTarget(true);setPoints(3)
    assets("Diamond",3)
    c("combo")
    local savedX,savedY,savedSize=p.x,p.y,p.size
    local oldEnergyOn,oldEnergyText,oldPremed=p.energyOn,p.energyText,p.premed
    local function selectShape(shape)
        if ui.comboStyles and ui.comboStyles[shape] then click(ui.comboStyles[shape])
        elseif ui.comboShape then
            local n=0
            while p.shape~=shape and n<3 do click(ui.comboShape);n=n+1 end
        else
            error("Missing selectable combo point style control")
        end
        assert(p.shape==shape,shape)
    end
    for _,shape in ipairs(s.comboStyles) do
        selectShape(shape)
        assets(shape,3)
        assert(p.x==savedX and p.y==savedY and p.size==savedSize)
        assert(p.energyOn==oldEnergyOn and p.energyText==oldEnergyText and p.premed==oldPremed)
        for _,q in ipairs(ui.comboPreview) do
            assert(path(q.tex,expected[shape]..(q.filled and (q.credited and p.premedGained and "purple" or "on") or "off")))
            if q.halo then assert(path(q.halo,expected[shape].."premed_halo")) end
            if q.edge then assert(path(q.edge,expected[shape].."premed")) end
            if q.glow then assert(path(q.glow,expected[shape].."on_glow")) end
        end
    end
    -- Premeditation gained points use the selected shape and its own masks.
    setPoints(0)
    fire("UNIT_SPELLCAST_SUCCEEDED","player","cast",14183)
    setPoints(2)
    assert(s.comboPurple[1] and s.comboPurple[2] and not s.comboPurple[3])
    assets("Shank Blade",2,2)
    setPoints(5)
    assert(s.comboPulsing)
    -- Readiness is an independent visual layer, even when the point
    -- painting is already violet, red, gold or empty.
    setPoints(4)
    s.bootKnifePoints[3]=true;s.comboRenderKey=nil;s:Apply()
    local suffix={"purple","purple","red","on","off"}
    for i=1,5 do
        assert(path(s.comboTextures[i],expected[p.shape]..suffix[i]))
        assert(s.comboPremedHalos[i]:IsShown() and s.comboPremedEdges[i]:IsShown())
        assert(near(s.comboPremedHalos[i].width,s.comboTextures[i].width*s.comboPremedHaloScale))
        assert(near(s.comboPremedHalos[i].height,s.comboTextures[i].height*s.comboPremedHaloScale))
        assert(near(s.comboPremedEdges[i].tint[1],s.comboReadyEdgeColor[1]))
    end
    local ready=s.PremedStatus
    s.PremedStatus=function()return "unavailable" end
    s:Apply()
    for i=1,5 do
        assert(path(s.comboTextures[i],expected[p.shape]..suffix[i]))
        assert(not s.comboPremedHalos[i]:IsShown() and s.comboPremedEdges[i]:IsShown())
        assert(near(s.comboPremedEdges[i].tint[1],.52))
    end
    s.PremedStatus=ready;s.bootKnifePoints[3]=nil;setPoints(5)
    assert(s.comboPulsing)
    p.pulse=false;s:Apply();assert(not s.comboPulsing)
    p.pulse=true;s:Apply();assert(s.comboPulsing)
    setPoints(secret);assert(not s.comboFrame:IsShown() and not s.comboPulsing)
    setPoints(1);assert(s.comboFrame:IsShown())
    p.followRing=false
    -- Shape choice must not disturb four inward-facing UV orientations.
    for _,shape in ipairs(s.comboStyles) do
        p.shape=shape
        for _,side in ipairs({"Top","Bottom","Left","Right"}) do
            p.orientation=side;s:Apply()
            local uv=s.comboTextures[3].uv
            local dx=(uv[6]-uv[2]+uv[8]-uv[4])/2
            local dy=(uv[2]-uv[4]+uv[6]-uv[8])/2
            if side=="Top" then assert(near(dx,0) and dy<-.99)
            elseif side=="Bottom" then assert(near(dx,0) and dy>.99)
            elseif side=="Left" then assert(dx>.99 and near(dy,0))
            else assert(dx<-.99 and near(dy,0)) end
        end
    end
    p.shape="Orb";s:ReadSettings();assert(s.db.combo.shape=="Orb")
    assert(s:ComboTextureBase({shape="../../never-a-path"}):match("combo_$"))
    s.db.combo.shape="unsupported";s:ReadSettings();assert(s.db.combo.shape=="Diamond")
    print("Approved combo styles, all HUD/preview states, no impact on saved layout/energy, Premeditation, pulse, radial orientation and reload validation OK")
end
