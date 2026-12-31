-- Local +X is the firing axis. All joints are authored at the same scale as the garden models.
local Cast={}
local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local sin,cos,pi,abs=math.sin,math.cos,math.pi,math.abs
local clamp=math.clamp
local rigs=setmetatable({},{__mode="k"})
local white,ink=rgb(255,250,222),rgb(29,25,39)
local pine,grass,lime=rgb(48,115,48),rgb(103,181,47),rgb(172,219,71)
local shade={FirePea=rgb(136,37,25),Husk=rgb(70,27,28),Puff=rgb(72,37,78),Frost=rgb(33,104,130),Torch=rgb(62,50,26),Corn=rgb(108,80,30)}
local heights={FirePea=2.706,Puff=1.04,Husk=1.53,Frost=2.706,Boxer=1.48,Loop=1.48,Torch=2.35,Corn=1.38,Leaf=1.14}
-- The court looks down the Z axis. Keep faces clear of brims and gloves in profile.
-- The root and targeting pointer retain the true heading for either seat.
local presentation={
    Puff={.416,.404}, Loop={.384,.372}, Boxer={.695,.387},
    Leaf={.487,.303}, Corn={.458,.29}, Frost={.155,.102},
    Torch={.104,.048}, Husk={.117,.063}
}
local storage=game:GetService("ReplicatedStorage")
local combat=require(storage:WaitForChild("Combat"))
local Coconut=require(storage:WaitForChild("Coconut"))
local Dragon=require(storage:WaitForChild("Dragon"))(C,A)
local Skin=require(storage:WaitForChild("GardenSkin"))
local Crown=require(storage:WaitForChild("FlameCrown"))
local baked={}
local compact={}
local function usable(part)
    return part and part.Archivable and part.MeshSize.Magnitude>1e-5
end
local function clearParts(groups)
    for _,group in pairs(groups) do
        for _,item in ipairs(group) do item.p:Destroy() end
    end
end
local waiting,loading,misses,blocked={},{},{},{}
local function awaitRig(key,model,rig)
    if blocked[key] then return end
    waiting[key]=waiting[key] or setmetatable({},{__mode="k"})
    waiting[key][model]=rig
end
local function variant(id,court,style)
    if id=="Frost" and style then return "FrostSwan"..style end
    return court and (id=="Torch" or id=="Husk") and id.."Court" or id
end
local function fit(model,rig)
    local variants=baked[rig.variant]
    if not variants or rig.fine or Display.modelMode==2 then return false end
    local new={}
    local ok=pcall(function()
        assert(#variants>0)
        for _,item in ipairs(variants) do
            assert(usable(item.part))
            local p=item.part:Clone()
            new[item.joint]={{p=p,cf=p.CFrame,original=p.Size}}
            assert(usable(p))
        end
        if rig.id=="Frost" or rig.id=="FirePea" then
            assert(new.stem and new.cup and new.foot and new.eyes and new.frostEye)
            for i,state in ipairs(Skin.frostCheeks) do
                assert(new[Skin.frostCheeks[compact[rig.variant] and Skin.mobileCheek[i] or i][1]])
            end
            for i,state in ipairs(Skin.frostMouth) do
                assert(new[Skin.frostMouth[compact[rig.variant] and Skin.mobileLip[i] or i][1]])
            end
            if rig.style then assert(new.swan and new.plumes and new.plumesMid and new.plumesLow) end
        end
        for _,group in pairs(new) do group[1].p.Parent=model end
    end)
    if not ok then clearParts(new) return false end
    clearParts(rig.groups)
    rig.fine,rig.groups,rig.compact=true,new,compact[rig.variant]
    rig.eyeY,rig.healAt=nil,nil
    rig.revision=(rig.revision or 0)+1
    model:SetAttribute("GeometryRevision",rig.revision)
    if rig.id=="Corn" or rig.id=="Leaf" then
        rig.pivot=V(-.157,rig.id=="Corn" and 1.18 or .925,0)
    end
    model:SetAttribute("Geometry",rig.compact and "Compact" or "Full")
    model:SetAttribute("Sculpted",true)
    return true
end
local function bake(id,court,style)
    local key=variant(id,court,style)
    loading[key]=true
    local factory=require(storage:WaitForChild("PlantModels"))
    local build=factory.surface
    local parts={}
    compact[key]=(id=="Frost" or id=="FirePea") and factory.light or false
    local ok,why=pcall(function()
        local batches=Skin.build(id,court,style,compact[key])
        for index,batch in ipairs(batches) do
            local card=court and not style and baked[id] and baked[id][index]
            if card and card.joint==batch.joint and not (batch.botanical or batch.portrait) then
                parts[index]=card
            else
                batch.freeze=true
                batch.loadAs=key
                batch.source=batch.source or "Garden_"..key.."_"..batch.joint
                -- A portrait is optional. Prefer a card eye over discarding
                -- the entire sculpt if only this extra mesh exceeds budget.
                local success,mesh,part=pcall(build,batch,batch.name,nil)
                if not success and batch.portrait and card then
                    parts[index]=card
                else
                    if not success then error(mesh) end
                    if not batch.botanical then part.Material=Enum.Material.SmoothPlastic end
                    if id=="Frost" or id=="FirePea" then
                        part.DoubleSided=false
                        if batch.joint:sub(1,5)=="solar" then
                            part.Material=(batch.joint=="solar6" or batch.joint=="solar5") and Enum.Material.Neon or (Enum.Material.Plaster or Enum.Material.Plastic)
                            part.Reflectance=0
                            part.DoubleSided=true
                        elseif batch.joint:sub(1,3)=="ice" then
                            part.Transparency=.061
                        elseif not Skin.frostEyeSign[batch.joint] then
                            part.Material=Enum.Material.Plaster or Enum.Material.Plastic
                            part.Reflectance=0
                        end
                    end
                    if batch.portrait then part:SetAttribute("CourtEyes",true) end
                    parts[index]={joint=batch.joint,part=part}
                end
            end
            batches[index]=nil
            if factory.light and index%4==0 then task.wait() end
        end
    end)
    loading[key]=nil
    if ok then
        baked[key],misses[key],blocked[key]=parts,nil,nil
        if not court and (id=="Torch" or id=="Frost") then require(storage:WaitForChild("GardenFX")).prepare(id) end
    else
        for i,item in ipairs(parts) do
            if not court or not baked[id] or item~=baked[id][i] then item.part:Destroy() end
        end
        baked[key]=court and not style and baked[id] or false
        warn("GardenCast fallback",key,tostring(why))
        misses[key]=(misses[key] or 0)+1
        if not baked[key] and misses[key]<=2 and not (factory.denied and factory.denied(why)) and task.delay then
            -- Retain the complete local rig and its subscriptions while the
            -- asset service recovers. One job per key for all open courts.
            loading[key]=true
            task.delay(misses[key]==1 and .65 or 1.85,bake,id,court,style)
            return
        end
        if not baked[key] then blocked[key]=true end
    end
    for model,rig in pairs(waiting[key] or {}) do
        if baked[key] and rigs[model]==rig and not (rig.unit and rig.unit.exitParts) and fit(model,rig) then
            Cast.pose(model,rig.base or C(),rig.time or 0,rig.unit,rig.reduce)
        end
    end
    waiting[key]=nil
end
local function prepare()
    -- Prepare both cards before the optional court refinements. A pending
    -- battle copy still binds atomically through its own waiting list.
    local order=combat.customOrder
    for _,id in ipairs(order) do
        bake(id,false)
    end
    for _,id in ipairs(order) do
        if variant(id,true)~=id then
            while loading[id] do task.wait(.1) end
            if baked[id] then bake(id,true)
            else
                local key=variant(id,true)
                baked[key],waiting[key]=false,nil
            end
        end
    end
end
function Cast.ready(id,style)
    local key=variant(id,true,style)
    local set=baked[key]
    return not loading[key] and set~=nil,set~=false and set~=nil
end
-- Blinks compress each lens about its own fixed attachment on the pod.
local shape=require(storage:WaitForChild("PlantShape"))
local frostSeats={}
for _,sign in ipairs({-1,1}) do
    local lat,lon=Skin.iceLatitude,Skin.iceLongitude
    local r=shape.frostEquator*cos(lat)
    frostSeats[sign]=V(shape.frostCenter+r*cos(lon),shape.frostRadius*sin(lat),sign*r*sin(lon))
end
-- Load only the outfits that this session uses. All portraits and
-- reflections of the same colour share one immutable set of parts.
function Cast.winter(style)
    local key=variant("Frost",false,style)
    if not loading[key] and baked[key]==nil then
        loading[key]=true
        task.defer(bake,"Frost",false,style)
    end
    return baked[key]~=nil and baked[key]~=false
end
-- A self-contained, locally animated rig. This path needs no uploaded
-- assets, editable mesh permissions, or mesh contents.
local function buildBasic(model,rig)
    local warm=rig.id=="FirePea"
    local id,style,court=warm and "Frost" or rig.id,rig.style,rig.court
    local joint="head"
    local function put(name,color,cf,size,form)
        local p=Instance.new(form=="Wedge" and "WedgePart" or "Part")
        if form~="Wedge" then p.Shape=form=="Block" and Enum.PartType.Block or form=="Drum" and Enum.PartType.Cylinder or Enum.PartType.Ball end
        p.Name,p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=name,true,false,false,false
        p.CastShadow,p.Material=false,Enum.Material.SmoothPlastic
        if id=="Frost" and (Skin.frostFace[joint] or Skin.frostLip[joint]) then
            p.Material=Enum.Material.Plaster or Enum.Material.Plastic
        end
        if style and joint and not Skin.frostEyeSign[joint] and joint~="swan" and joint:sub(1,6)~="plumes" then
            local bright=math.clamp(color.G*.72+color.B*.29,0,1)
            color=style==2 and rgb(6,15,58):Lerp(rgb(48,144,255),bright^1.66)
                or rgb(36,100,177):Lerp(rgb(233,254,255),bright)
        end
        if warm and joint:sub(1,5)~="solar" then color=Crown.shade(name,joint,color) end
        p.Color,p.Size,p.CFrame=color,size,cf
        p.Parent=model
        if joint then
            local list=rig.groups[joint] or {}
            rig.groups[joint]=list
            list[#list+1]={p=p,cf=cf}
        end
        return p
    end
    local function oval(name,col,x,y,z,w,u,d,roll,yaw)
        return put(name,col,C(x,y,z)*A(0,yaw or 0,roll or 0),V(w,u,d))
    end
    local function link(name,col,a,b,r)
        return put(name,col,CFrame.lookAt((a+b)*.5,b),V(r,r,(a-b).Magnitude+r*.68))
    end
    local function leaf(cf,col,n,w)
        put("Leaf",col,cf*C(.42*n,0,0),V(.98*n,.28*w,w))
        put("Tip",col,cf*C(.734*n,.029,0)*A(0,0,-.12),V(.584*n,.205*w,.721*w))
        put("Rib",col:Lerp(lime,.49),cf*C(.45*n,.129*w,0),V(.8*n,.06*w,.075*w))
    end
    local function eyes(x,y,z,r,sclera)
        for _,sign in ipairs({-1,1}) do
            joint=sign<0 and "eyeL" or "eyeR"
            local at=C(x,y,z*sign)*A(0,-sign*.31,.22)
            if sclera then put("Sclera",sclera,at,V(.36*r,.61*r,.51*r)) end
            local pupil=at*C(sclera and r*.165 or 0,0,0)
            local f=r*(sclera and .52 or 1)
            put("Eye",ink,pupil,V(.245*f,.46*f,.336*f))
            put("Catchlight",white,pupil*C(.100*f,.092*f,.036*f),V(.071*f,.127*f,.099*f))
            if id=="Boxer" and sign==1 then
                put("Lid",rgb(183,225,97),at*C(.13,.15,0),V(.21,.312,.55))
            end
        end
        rig.eyeY=y
        joint="head"
    end
    local function bell(x,y,r,col,lip,hole)
        oval("Snout",col,x,y,0,r*1.3,r*1.5,r*1.52)
        oval("Lip",lip,x+r*.37,y,0,.62*r,2*r,2*r)
        oval("Throat",hole,x+r*.54,y,0,.32*r,1.57*r,1.57*r)
        oval("Mouth",ink,x+r*.62,y,0,.20*r,1.20*r,1.20*r)
    end
    joint="foot"
    if id~="Puff" and id~="Husk" and id~="Boxer" and id~="Frost" then
        local count=id=="Corn" and 7 or 4
        for j=1,count do
            local cf=A(0,2*pi*(j-.5)/count,0)*C(.08,.175,0)*A(0,0,.10)
            local col=id=="Torch" and (j%2==0 and rgb(195,58,37) or rgb(236,86,48))
                or (j%2==0 and grass or (id=="Corn" and lime or rgb(126,203,48)))
            leaf(cf,col,id=="Loop" and .88 or 1.34,id=="Loop" and .64 or 1.02)
        end
    end
    if id=="Torch" then
        local bend=-.61
        local stalk=rgb(110,124,44)
        local p=V(0,.15,0)
        for j=1,6 do
            local q=V(bend*sin(pi*j/6),.16+j*.29,0)
            local tube=CFrame.lookAt((p+q)*.5,q)*A(0,pi/2,0)
            put("Stem",stalk,tube,V((p-q).Magnitude+.03,.268,.268),"Drum")
            put("Joint",stalk,C(q),V(.27,.27,.27))
            p=q
        end
    end
    joint="head"
    if id=="Frost" then
        -- One bell and one cheek follow the firing envelopes continuously.
        for _,spec in ipairs(Skin.frostLeaves) do
            joint=spec[1]
            local s=spec[3]
            local x,z=s*.619,(spec[4] and -.546 or .574)
            local rear=s<0
            oval("Leaf",rear and rgb(73,137,54) or rgb(108,174,61),x,rear and .425 or .341,z,
                rear and 1.557 or 1.742,rear and .639 or .517,rear and 1.156 or 1.309,0,-math.atan2(z,x))
        end
        joint="stem"
        local stalk=rgb(94,163,64)
        link("Stem",stalk,V(0,.19,0),V(-.208,.858,0),.318)
        link("Stem",stalk,V(-.208,.858,0),V(-.111,1.806,0),.294)
        joint="cup"
        oval("FrostCalyx",rgb(52,132,151),-.13,-.936,0,.742,.551,.722)
        local blue,pale=rgb(101,191,208),rgb(164,228,230)
        joint="head"
        local diameter=2*shape.frostEquator
        oval("IcePod",blue,shape.frostCenter,0,0,diameter,2*shape.frostRadius,diameter)
        joint="lip"
        local x,y=1.367,shape.frostLipY(0)
        oval("Neck",blue,.832,-.029,0,1.011,1.074,1.158)
        oval("Rim",rgb(77,158,181),x,y,0,.436,1.57,1.51)
        oval("Fold",pale,x+.08,y,0,.313,1.424,1.414)
        oval("InnerLip",rgb(72,169,197),x+.165,y,0,.196,1.113,1.173)
        oval("Mouth",rgb(25,85,132),x+.239,y,0,.103,.92,.99)
        if warm then
            Crown.basic(function(key,...)
                joint=key
                return put(...)
            end)
        else
        for j,cut in ipairs(Skin.frostCut) do
            joint="ice"..j
            local anchor=V(cut[1],cut[2],cut[3])
            local ray=V(cut[4],cut[5],cut[6])-anchor
            local cf=CFrame.lookAt(anchor+ray*.49,anchor+ray,V(0,-sin(cut[10]),cos(cut[10])))
            -- Smooth scalloped fan even while the faceted mesh is absent.
            -- The lighter, offset spine has the same pivot as the blade.
            local w=cut[7]*.86
            put("Prism",rgb(62,147,213),cf,V(w*1.173,w*1.51,ray.Magnitude*1.03)).Transparency=.117
            put("Prism",pale,cf*C(w*.293,w*.224,-ray.Magnitude*.083),
                V(w*.512,w*.827,ray.Magnitude*.889)).Transparency=.216
        end
        end
        if style then
            local dark=style==2
            local pearl=dark and rgb(100,186,255) or rgb(245,252,255)
            local plumage=dark and rgb(18,39,101) or rgb(201,224,255)
            for _,side in ipairs({-1,1}) do
                joint="swan"
                local function cheek(x,y,d)
                    local z=math.sqrt(math.max(.02,1.31-(x-shape.frostCenter)^2-y*y))
                    return V(x,y,(z+d)*side)
                end
                local last=cheek(-.516,-.442,.045)
                for i,p in ipairs({{-.66,-.163},{-.852,.012},{-.872,.196},{-.752,.319},{-.611,.309}}) do
                    local next=cheek(p[1],p[2],.071)
                    link("WinterSilver",i<3 and plumage or pearl,last,next,.161-.013*i)
                    last=next
                end
                put("SwanBrow",pearl,C(last)*A(0,0,-.291),V(.244,.148,.149))
                put("SwanBill",dark and rgb(48,121,211) or rgb(134,185,234),C(last)*C(.108,-.047,0)*A(0,0,-.49),V(.192,.068,.072))
                put("SwanEye",rgb(10,26,61),C(last)*C(.028,.017,.072*side),V(.041,.041,.027))
                for j,k in ipairs({"plumes","plumesMid","plumesLow"}) do
                    joint=k
                    local at=C(cheek(-.975,.226-(j-1)*.246,.061))*A(0,-.44*side,(j-2)*.352-(dark and .164 or 0))
                    put("WinterPlumes",plumage,at,V(.795,.264,.196))
                    put("QuillTip",pearl,at*C(-.197,.049,0)*A(0,0,-.182),V(.56,.077,.138))
                end
            end
        end
        for _,s in ipairs({-1,1}) do
            joint=s==1 and "eyes" or "frostEye"
            local at=C(frostSeats[s])*A(0,-Skin.iceLongitude*s,Skin.iceLatitude)
            put("GlacierEyes",rgb(3,8,20),at,V(.113,.674,.502))
            put("Catchlight",white,at*C(.058,.072,.048*s),V(.036,.235,.137))
            joint=s==1 and "lids" or "frostLid"
            put("IceLids",rgb(6,31,48),at*C(.04,0,0),V(.044,.073,.493))
        end
    elseif id=="Puff" then
        local mint=rgb(204,233,173)
        oval("Stem",mint,0,-.13,0,1.58,1.78,1.58)
        bell(.876,-.108,.319,mint,rgb(223,246,192),rgb(89,131,72))
        eyes(.684,.037,.334,.538)
        joint="crown"
        oval("Gills",rgb(120,61,115),-.099,.46,0,2.625,.51,2.605)
        oval("Cap",rgb(193,97,178),-.093,.733,0,2.87,1.43,2.81)
        for j=1,8 do
            local a=j*pi/4
            local cf=C(-.093,.735,0)*A(0,a,0)*C(1.024,.449,0)*A(0,0,-.43)
            put("CapSpot",rgb(139,57,134),cf,V(j%2==0 and .75 or .47,.148,j%2==0 and .643 or .39))
        end
        oval("CrownSpot",rgb(133,50,128),-.15,1.408,0,.79,.152,.67)
        oval("Dew",rgb(238,165,216),.194,1.332,.454,.395,.103,.227,-.13)
    elseif id=="Husk" then
        local shell,grain=rgb(157,83,22),rgb(184,102,32)
        if court then shell,grain=rgb(197,101,32),rgb(229,147,45) end
        joint="foot"
        for _,s in ipairs({-1,1}) do
            oval("CoconutWheel",shell,-.623,.59,.75*s,1.27,1.23,.82)
            oval("Hub",grain,-.63,.601,1.072*s,.83,.862,.27)
            for j=1,3 do
                oval("Dimple",rgb(83,43,20),-.63+.187*cos(j*2.094),.59+.194*sin(j*2.094),1.203*s,.12,.117,.077)
            end
            leaf(C(-.484,1.01,s*.81)*A(0,-.45*s,-.54),grass,1.10,.703)
            leaf(C(-.69,1.07,s*.85)*A(0,-2.58*s,-.44),pine,.95,.74)
            leaf(C(.422,.85,.311*s)*A(0,-.546*s,-.666),grass,1.044,.73)
        end
        joint="head"
        oval("Coconut",shell,-.37,0,0,2.63,2.32,2.31)
        put("Tube",shell,C(.612,.033,0),V(1.78,2.041,2.041),"Drum")
        for j=1,15 do
            local c=C(1.11,0,0)*A(pi*j/7.5,0,0)*C(0,.897,0)
            put("Fibre",j%3==1 and grain or shell,c,V(1.043+j%3*.062,.272,.51))
        end
        for j,col in ipairs({grain,white,rgb(91,108,115),ink}) do
            local r=({2.02,1.93,1.349,1.081})[j]
            put("CutShell",col,C(1.52+j*.042,0,0),V(.098,r,r),"Drum")
        end
        for _,s in ipairs({-1,1}) do
            local z=s*1.086
            joint="eyes"
            oval("EyeWhite",white,.136,.207,z,.764,.851,.243)
            oval("Pupil",ink,.217,.223,z+s*.111,.139,.18,.078)
            joint="brow"
            put("Brow",rgb(79,40,38),C(.04,.553,z+s*.057)*A(0,0,-.213),V(.962,.335,.246),"Block")
        end
        joint="fuse"
        local p=V(-.94,.85,0)
        for j=1,12 do
            local q=V(-.944-j*.099,.85+j*.051+.22*sin(j*.44),0)
            link("Fuse",j%2==1 and grain or rgb(104,55,24),p,q,.147)
            p=q
        end
        joint="spark"
        for j=1,3 do put("Spark",rgb(255,219,55),C(p)*A(0,0,j*1.047),V(1.183,.148,.125)) end
    elseif id=="Boxer" then
        local pear=rgb(196,231,127)
        oval("Bulb",pear,0,-.256,0,2.048,2.394,2.223)
        oval("Neck",pear,-.06,.495,0,1.681,1.702,1.812)
        for j=-2,2 do
            local cf=C(-.13,.644,0)*A(j*.396,0,.057)*C(0,.727,0)
            local g=j==0 and rgb(126,206,64) or grass
            put("BokChoy",g,cf,V(1.166,1.749,1.21))
            for i=-1,1 do
                put("Scallop",g,cf*C(i*.327,.433-abs(i)*.16,0),V(.728,1.003,1.112))
            end
        end
        eyes(.916,.131,.347,.91,white)
        for _,s in ipairs({-1,1}) do
            oval("Scowl",pine,1.005,-.36,.174*s,.084,.091,.478,0,.35*s).CFrame=C(1.006,-.346,s*.17)*A(s*.309,0,0)
            joint=s<0 and "armL" or "armR"
            link("Arm",pine,V(0,-.72,.65*s),V(.214,-.624,1.546*s),.278)
            link("Arm",grass,V(.214,-.624,1.546*s),V(.831,.194,s*1.716),.31)
            local cf=C(.894,.313,s*1.728)*A(0,.318*s,.52)
            put("Cuff",pine,cf*C(-.22,0,0),V(.83,1.106,.935))
            put("Glove",rgb(57,156,55),cf*C(.11,0,0),V(1,1.11,.963))
            for i=-1,1 do put("Knuckle",grass,cf*C(.29,.24,.244*i),V(.71,.78,.47)) end
            put("Thumb",pine,cf*C(.245,-.19,-.35*s),V(.582,.61,.462))
            joint="head"
        end
        put("Tooth",white,C(1.017,-.469,.043),V(.148,.23,.22),"Block")
    elseif id=="Torch" then
        local olive,red=rgb(147,161,65),rgb(202,68,37)
        if court then olive,red=rgb(172,193,59),rgb(246,87,32) end
        oval("DragonHead",olive,0,0,0,2.422,2.123,2.15)
        joint="jaw"
        oval("Jaw",rgb(172,174,72),.59,-.407,0,1.76,.872,1.68)
        oval("Grimace",rgb(73,47,24),.85,-.16,0,1.519,.23,1.655)
        joint="head"
        oval("Snout",olive,1.229,.01,0,1.006,.691,1.354)
        for _,s in ipairs({-1,1}) do
            oval("Nostril",ink,1.601,.15,s*.36,.156,.145,.222,.32)
            oval("GoldEye",rgb(255,217,104),.54,.251,s*.856,.695,.533,.221)
            oval("CatPupil",rgb(97,41,20),.661,.255,s*.955,.125,.335,.107)
            oval("Brow",rgb(101,117,39),.548,.524,s*.826,1.228,.323,.375,-.198)
            joint="jaw"
            for j=0,2 do
                put("Fang",white,C(.60+j*.25,-.114,s*(.827-.026*j))*A(0,pi/2,0),V(.125,.235,.148),"Wedge")
            end
            joint="head"
            for j=0,10 do
                local f=j/10
                oval("Horn",rgb(231,203,100),-.473-.333*f,.664+.59*f,s*(.686+.19*f),.461-.39*f,.424-.296*f,.432-.35*f)
            end
        end
        for j=-3,3 do
            local cf=C(-.881,0,0)*A(.522*j,0,.427)*C(-.194,-.777,0)
            put("DragonFin",red,cf,V(.66,1.126,.492))
            put("Spine",rgb(248,119,54),cf*C(-.186,-.39,0)*A(pi,pi/2,0),V(.22,.64,.51),"Wedge")
        end
        put("NoseHorn",rgb(245,212,115),C(1.475,.462,0)*A(0,-pi/2,0),V(.222,.59,.346),"Wedge")
        joint="flame"
        oval("Breath",rgb(255,211,33),1.526,-.22,0,.312,.347,.864)
    elseif id=="Loop" then
        oval("LeafFace",rgb(119,201,54),0,.04,0,1.364,2.214,1.359)
        oval("Bud",rgb(139,210,61),0,.49,0,1.603,1.64,1.608)
        eyes(.584,-.113,.304,.747)
        oval("Smile",pine,.603,-.423,0,.075,.064,.287)
        joint="crown"
        oval("Hub",rgb(44,165,173),0,1.335,0,1.351,.912,1.396)
        oval("Glint",rgb(111,223,213),.14,1.701,.13,.599,.192,.557)
        for j=1,10 do
            local cf=A(0,j*pi/5,0)*C(.56,1.303,0)*A(0,-.17,.14)
            local ivory=rgb(255,238,171)
            put("PetalRoot",ivory,cf*C(.236,0,0),V(.88,.364,.402))
            cf=cf*C(.456,0,0)*A(0,-.254,-.772)
            put("Boomerang",ivory,cf*C(.331,0,0),V(.938,.333,.404))
            put("Band",rgb(245,158,59),cf*C(.514,0,0),V(.253,.341,.408))
            put("PetalTip",ivory,cf*C(.76,0,0),V(.576,.229,.256))
        end
    elseif id=="Leaf" or id=="Corn" then
        local corn=id=="Corn"
        if corn then
            oval("Ear",rgb(236,173,37),0,.06,0,1.701,2.338,1.704)
            for j=1,6 do
                local radius=.788-(j-2)^2*.027
                for n=1,10 do
                    local cf=A(0,(n+.5)*pi/5,0)*C(radius,(j-3.13)*.354,0)
                    put("Kernel",j%2==0 and rgb(255,219,65) or rgb(255,230,83),cf,V(.525,.535,radius*.71+.059))
                end
            end
            oval("Silk",rgb(255,225,79),0,1.142,0,.912,.474,.929)
        else
            oval("Cabbage",rgb(192,225,75),0,.04,0,2.414,2.061,2.436)
            for j=1,9 do
                local cf=A(0,(j-.5)*pi/4.5,0)*C(.801,.124,0)*A(0,0,.128)
                local col=j%2==0 and rgb(155,207,58) or rgb(185,221,67)
                put("Fold",col,cf,V(.958,1.698,1.092))
                put("FoldTip",col,cf*C(-.066,.634,0)*A(0,0,.239),V(.577,1.084,.721))
                put("TipCurl",col,cf*C(-.124,.979,0)*A(0,0,.25),V(.315,.827,.357))
                put("Vein",lime,cf*C(.435,-.098,0)*A(0,0,.023),V(.077,.612,.095))
            end
        end
        local x=corn and .985 or 1.189
        eyes(x,.034,.287,.773)
        for _,s in ipairs({-1,1}) do
            oval("Brow",corn and rgb(138,117,36) or pine,x-.034,.374,s*.337,.155,.15,.509,0,s*.14).CFrame=
                C(x-.011,.354,s*.337)*A(s*(corn and .493 or -.22),s*-.24,0)
        end
        joint="arm"
        local start=V(-.157,corn and 1.18 or .925,0)
        local p=start
        rig.pivot=start
        for j=1,7 do
            local f=j/7
            local q=start+V(-1.843*f,(corn and .622 or .733)*sin(pi*f*.89)+.204*f,0)
            if corn then q=start+V(-1.843*f,.78*math.min(f*3,1)-.453*math.max(0,f-.34)*1.45,0) end
            link("SlingStem",corn and rgb(151,157,54) or pine,p,q,.16)
            p=q
        end
        if not corn then leaf(C(-.701,1.61,0)*A(0,-.24,1.175),grass,.675,.416) end
        local tray=C(p)*C(-.574,0,0)
        put("Bowl",rgb(117,68,26),tray,V(1.539,.544,1.574))
        for j=1,15 do
            put("Wicker",rgb(192,128,47),tray*A(0,j*2*pi/15,0)*C(.674,.019,0)*A(0,0,-.26),V(.306,.541,.343))
        end
        joint="load"
        if corn then
            put("Seed",rgb(255,219,56),tray*C(0,.429,0),V(.816,.693,.801))
            put("Tip",rgb(255,231,93),tray*C(-.08,.671,0)*A(0,0,.32),V(.413,.626,.448))
            joint="butter"
            put("Butter",rgb(255,225,105),tray*C(0,.461,0)*A(0,.166,-.16),V(.956,.569,.802),"Block")
        else
            put("Heart",lime,tray*C(0,.404,0),V(1.108,1.02,1.108))
            for j=1,6 do
                put("BabyLeaf",rgb(201,237,89),tray*A(0,pi*j/3,0)*C(.393,.406,0)*A(0,0,.26),V(.341,.962,.605))
            end
        end
    end
end
local function fallback(model,rig)
    local old=rig.groups
    rig.groups,rig.fine,rig.compact={},false,false
    buildBasic(model,rig)
    clearParts(old)
    rig.revision=(rig.revision or 0)+1
    model:SetAttribute("GeometryRevision",rig.revision)
    model:SetAttribute("Sculpted",false)
    model:SetAttribute("Geometry","Basic")
end
function Cast.model(id,court,style)
    local model=Instance.new("Model")
    model.Name=id
    local key=variant(id,court,style)
    if style then
        model:SetAttribute("FrostForm",style)
        Cast.winter(style)
    end
    local rig={height=heights[id],groups={},id=id,variant=key,style=style,court=court,preference=Display.modelMode}
    rigs[model]=rig
    model.Destroying:Once(function()
        rigs[model]=nil
        if waiting[key] then waiting[key][model]=nil end
    end)
    local root=Instance.new("Part")
    root.Name,root.Size,root.Transparency="Root",V(.12,.12,.12),1
    root.Anchored,root.CastShadow,root.CanCollide,root.CanQuery,root.CanTouch=true,false,false,false,false
    root.Parent=model
    model.PrimaryPart=root
    if baked[key]==nil or loading[key] then awaitRig(key,model,rig) end
    if not fit(model,rig) then fallback(model,rig) end
    Cast.pose(model,C(),0)
    return model
end
function Cast.pose(model,base,t,u,reduce)
    local r=rigs[model]
    if not r then return end
    if r.preference~=Display.modelMode and not (u and u.exitParts) then
        r.preference=Display.modelMode
        if Display.modelMode==2 then
            if r.fine then fallback(model,r) end
        elseif not r.fine then fit(model,r) end
    end
    -- Repair a single lost part immediately. If the renderer loses more
    -- than one in succession, hold a complete basic rig before promoting
    -- it again. Never rebuild during the defeat sequence.
    if not (u and u.exitParts) and (not r.inspectAt or t>=r.inspectAt or t<r.inspectAt-1) then
        r.inspectAt=t+.36
        local broken=false
        for _,list in pairs(r.groups) do
            for _,entry in ipairs(list) do
                local p=entry.p
                if p.Parent~=model or r.fine and not usable(p) then broken=true break end
            end
            if broken then break end
        end
        local key=r.variant
        if broken then
            local wasFine=r.fine
            r.fine=false
            if not wasFine or r.repaired and t<r.repaired or not fit(model,r) then
                fallback(model,r)
                r.healAt=t+1.15
            end
            r.repaired=t+3
        elseif not r.fine and r.healAt and (t>=r.healAt or t<r.healAt-2) and Display.modelMode~=2 then
            r.healAt=nil
            if fit(model,r) then r.repaired=nil end
        end
        -- A lost template must be rebuilt only once across all its clones.
        if not r.fine and Display.modelMode~=2 and not blocked[key] then
            if not baked[key] or loading[key] then awaitRig(key,model,r)
            elseif not r.healAt and not fit(model,r) then
                awaitRig(key,model,r)
                loading[key]=true
                task.defer(bake,r.id,key==r.id.."Court",r.style)
            end
        end
    end
    if not r.fine then r.base,r.time,r.unit,r.reduce=base,t,u,reduce end
    local warm=r.id=="FirePea"
    local k,h=warm and "Frost" or r.id,r.height
    local b=u and u.snapshot or {}
    local cue=u and u.showPose or {}
    local age=u and u.fire and t-u.fire or 20
    local hit=u and u.hit and clamp(1-(t-u.hit)/.215,0,1) or 0
    local pressure=u and u.press
    if pressure and pressure.coconut and t-pressure.release<.182 and not u.showPose then
        hit=pressure.power*(1-clamp((t-pressure.release)/.182,0,1))^2
        if reduce then hit=hit*.46 end
    elseif pressure and (pressure.dragon or pressure.style) and t-pressure.release<.174 and not u.showPose then
        hit=pressure.power*(1-clamp((t-pressure.release)/.174,0,1))^2
        if reduce then hit=hit*.46 end
    end
    local f=clamp(age/.201,0,1)
    local kick=math.sin(pi*f)*(1-f)*1.7+(cue.mouth or 0)
    local load=b.wind and clamp(1-(b.wind-u.sim)/.34,0,1) or 0
    local move=reduce and .28 or 1
    local idle=sin(t*4.433+(u and u.phase or 0))*move
    local down=pressure and pressure.style and pressure.vertical and not u.showPose
    local nod=.041*idle-(down and .092 or .218)*hit+(cue.tilt or 0)
    local face=k=="Torch" and .061 or .144
    local side=(r.fine and u) and base.RightVector.X or 0
    local profile=presentation[k]
    local turn=side*(1-.93*math.max(load,clamp(kick,0,1)))
    local dent=u and u.solarDent or 0
    local chest=base*C(-(.117*hit+kick*.065),h-.78*dent+.064*idle-.376*(cue.squash or 0)-(down and .186 or .081)*hit,0)
        *A(-profile[2]*side,-profile[1]*turn,face+nod-.095*load+.104*kick)
    local root=model.PrimaryPart
    root.CFrame=base
    local hip=base*C(0,.028*idle,0)
    local spin=k=="Loop" and (t*.39+2.2*kick+(b.loop and (u.sim-b.loop)*7 or 0))*move or 0
    local frames={head=chest,foot=hip,crown=chest*C(0,.053*idle+.084*kick,0)*A(0,spin,0),flame=chest}
    local hidden={flame=not (load>0 or kick>.14 or (b.heat or 0)>73)}
    local shut=0
    if r.fine then
        local eyeAge=(t+(u and u.phase or h))%4.09
        shut=reduce and 0 or math.max(clamp(1-abs(eyeAge-3.75)/.083,0,1),hit*.82)
        local focus=math.min(1,kick*.57+load)
        local glance=u and u.targetAngle and sin(u.targetAngle-(u.facing or 0)) or 0
        frames.eyes=chest*C(.004,.034*hit-.021*focus,.029*glance)
        frames.brow=chest*C(.009,.062*hit-.053*focus+.019*idle,0)*A(.034*glance,0,.026*idle)
        frames.jaw=chest*C(.171,-.064,0)*A(0,0,-.251*kick-.054*load+.021*idle)*C(-.171,.064,0)
        if k=="Boxer" or k=="Puff" then
            local fall=.487
            frames.crown=frames.crown*C(0,fall,0)*A(0,0,(k=="Puff" and .109 or .065)*(kick-hit)+.027*idle)*C(0,-fall,0)
        end
    end
    if r.eyeY then
        local eye=chest*C(0,r.eyeY,0)*A(0,0,hit*.103)*C(0,-r.eyeY,0)
        frames.eyeL,frames.eyeR=eye,eye
        if not reduce then shut=math.max(clamp(1-abs(t%3.73-3.56)/.09,0,1),hit*.82) end
    end
    if r.pivot then
        local swing=1.35*math.sin(pi*clamp((age+.038)/.431,0,1))+(cue.mouth or 0)
        local arm=chest*C(r.pivot)*A(0,0,-swing+.075*idle)*C(-r.pivot)
        frames.arm,frames.load,frames.butter=arm,arm,arm
        local butter=k=="Corn" and (b.series or 0)%4==3
        hidden.load,hidden.butter=age<.394 or butter,age<.394 or not butter
    elseif k=="Boxer" then
        for _,s in ipairs({-1,1}) do
            local punch=(u and u.swing or 1)%2==(s==1 and 1 or 0) and kick or 0
            local lift=b.attack=="Upper" or b.attack=="UpperPlus" or cue.finale
            local guard=math.max(0,s*side)*(1-clamp(punch,0,1))
            frames[s==1 and "armR" or "armL"]=chest*C(punch*.593-.237*guard,idle*.105*s-.124*guard+punch*(lift and .76 or .136),-.472*s*punch)
                *A(0,s*.222*punch,punch*(lift and .329 or -.125))
        end
    end
    local fatigue=u and not u.showPose and not u.finished and u.fatigue or 0
    local pant=u and u.pant or 0
    local recover=u and u.springBack or 0
    local coconut,flameSize,heat,inhale,puff,faceSize,lipSize
    if k=="Frost" then
        local function smooth(x) x=clamp(x,0,1) return x*x*(3-2*x) end
        local left=(u and u.due or math.huge)-t
        local heavy=b.pending=="Spike" or (b.series or 0)%4==3
        if b.pending=="Spike" and b.wind then left=math.max(0,b.wind-u.sim-math.max(0,t-(u.frostClock or t)))
        elseif heavy then left=left+.12 end
        local ready=u and not (u.shotBlocked or u.showPose or u.finished) and (not u.readyPose or b.wind)
        if cue.frostWind then left=cue.frostWind ready=left>0 end
        local stroke=age<.344 and age or ready and -math.max(.001,left) or -1
        local close,pressure,squeeze,push,flare,recoil,settle
        local fireHold=b.fireSince or b.sunAt
        local charge=warm and (cue.solarCharge or (b.sunAt and 1) or (fireHold and clamp(((u.sim or t)-fireHold)/combat.firePea.hold[3],0,1)) or 0) or 0
        if warm then
            heavy=charge>=.5
            close,pressure,squeeze,push,flare,recoil,settle=Crown.stroke(age,charge,
                fireHold or cue.solarCharge,b.sunAt,b.fireStage)
        else
            close,pressure,squeeze,push,flare,recoil,settle=Skin.frostStroke(stroke,heavy)
        end
        local crystal=u and u.frostFive
        local strength=b.attack=="Spike" and (crystal and 1.344 or 1.197) or 1
        if warm then strength=(.58+.238*(b.fireStage or 1))*(b.sunAt and .64 or 1) end
        local scale=reduce and .41 or 1
        inhale,puff=pressure,clamp(flare+(cue.mouth or 0),0,1)
        local impulse=push*strength
        local spring=(recoil-(warm and .30 or .286)*settle)*strength
        -- Stretch and recover around the common edge. Both pieces share
        -- the same vertical/lateral deformation for the entire stroke.
        local width=1+.57*dent+scale*((warm and .062 or .033)*inhale-.026*impulse+.014*spring)
        local height=1-dent+scale*((warm and .056 or .019)*inhale-.035*impulse+.016*spring)
        faceSize=V(1+scale*(-.046*inhale+.057*impulse-.026*spring),height,width)
        local draw=warm and (-.036*close+.054*puff*strength-.041*spring) or (-.086*close+.116*puff*strength-.063*spring)
        lipSize=V(1+scale*draw,height,width)
        -- Lag comes from displayed movement only. The shot clock and aim never wait for it.
        local dt=clamp(t-(r.frostPoseAt or t),0,.068)
        r.frostPoseAt=t
        r.lean=(r.lean or 0)+((u and u.turnLoad or 0)-(r.lean or 0))*(1-math.exp(-dt*14))
        r.run=(r.run or 0)+(clamp(u and u.speed or 0,0,1)-(r.run or 0))*(1-math.exp(-dt*10))
        local phase=u and u.phase or 0
        local breath=cos(3.23*t+phase)
        local step=r.run*sin(t*10.4+phase)
        local sway=scale*(.049*breath+.104*r.lean+.033*step)
        local windup=warm and .333 or heavy and (crystal and .244 or .191) or .142
        local rail,press=0,0
        if warm then
            local w=u and u.solarWall
            if w and t>=w.at and t-w.at<.242 then
                local v=base:VectorToObjectSpace(V(w.x,0,w.z))
                r.wallX,r.wallZ=v.X,v.Z
                local a=t-w.at
                rail=w.gain*(1-smooth((a-.029)/.069)-.532*sin(pi*clamp((a-.061)/.181,0,1)))
                press=math.max(0,rail)*scale
                sway=sway-.174*v.Z*rail*scale
                local deform=V(1-.115*press*abs(v.X),1+.074*press,1-.1*press*abs(v.Z))
                faceSize,lipSize=faceSize*deform,lipSize*deform
                height=height*deform.Y
            end
            r.wallWave=rail
        end
        local send=scale*(.235*impulse-windup*inhale-(crystal and .156 or .127)*spring
            +.031*cos(t*4.433+phase)-.059*r.run)
        local lift,tilt=0,0
        if warm then
            local tremble=reduce and 0 or smooth((charge-.76)/.24)*.024*sin(t*43)
            local catch=math.exp(-((charge-.505)/.049)^2)
            local pinch=math.exp(-((charge-.929)/.042)^2)
            local burst=smooth((charge-.948)/.052)
            local braceBack=.27*smooth((charge-.27)/.66)+.164*catch+.183*pinch-.043*burst
            local drawIn=sin(pi*clamp(charge/.143,0,1))
            local tense=smooth((charge-.68)/.32)
            local breath=tense*(reduce and 0 or .032*cos(13.09*((u and u.sim or t)-(b.fireSince or 0))))
            send=send+scale*(.106*impulse-.328*spring+.179*strength*settle+tremble-braceBack+.012*drawIn+breath-.232*rail*(r.wallX or 0))
            lift=scale*(-.225*inhale-.099*impulse+.092*spring-.105*settle+tremble-.126*catch+.122*drawIn-.157*pinch+.053*burst+breath)-.111*press
            tilt=scale*(.046*inhale-.057*impulse+.218*spring-.098*drawIn-.054*catch-.059*pinch+.042*burst+.174*rail*(r.wallX or 0))
        end
        if not warm and u and u.frostStyle then
            local dark=u.frostStyle==2
            local tension=heavy and b.pending=="Spike" and clamp(1-left/.12,0,1) or 0
            local j=(b.series or 0)%4
            local heavyShot=b.attack=="Spike"
            local power=scale*(heavyShot and 1.46 or j==3 and .98 or j==2 and .854 or .765)
            local early=smooth(age/.025)*(1-smooth((age-.065)/.073))
            local recover=sin(pi*clamp((age-.096)/.141,0,1))
            local breathing=sin(t*2*math.pi/(dark and 3.2 or 2.6)+(u.phase or 0))
            local side=j==2 and .093 or j==1 and -.033 or .021
            sway=sway+scale*side*(early-.53*recover)
            lift=lift+scale*(.077*breathing+(dark and -.073 or .043))
            if dark then
                send=send-.149*power*early+.069*power*recover
                tilt=tilt-.042*power*early
            else
                lift=lift+power*(.073*early-.041*recover)
                tilt=tilt+.051*power*(early-recover)
            end
            local impact=power*(spring-.32*settle)
            send=send+power*(.102*impulse-(dark and .216 or .131)*spring-.14*tension)
            lift=lift-.112*tension*scale+(dark and -.075 or .127)*impact
            tilt=tilt+(dark and -.083 or .067)*tension*scale+.106*impact
            local bend=cue.frostBend or 0
            sway=sway+bend*scale
            send=send+(cue.frostLean or 0)*scale
            lift=lift+(cue.frostRise or 0)*scale
            local rise=u.winterNod or 0
            lift=lift+.174*rise*scale
            tilt=tilt+.146*rise*scale
        end
        local head=base*C(send-.11*hit,h-.59*dent+.052*idle+scale*(.052*inhale-.053*impulse+.029*spring+.03*step)-.086*hit+lift,sway)
            *A(0,0,.031+.82*nod+scale*(.043*inhale-.052*impulse+.042*spring)+tilt)
        if not warm and u and u.frostStyle and u.winterTurn and not reduce then
            head=head*A(0,u.winterTurn,0)
        end
        local soil=u and C(base.Position)*(u.rig and u.rig.base or C()) or base
        local brace=0
        if warm and not reduce and type(b.fireKick)=="table" and b.fireKick.dx and b.fireKick.dy and age>=0 and age<.108 then
            -- A small visual delay at the root of the stalk and leaves.
            -- Use the kick direction even if the player is already turning.
            brace=.184*strength*smooth(age/.036)*(1-smooth((age-.04)/.068))*(1-.68*press)
            soil=soil+V(-b.fireKick.dx,0,-b.fireKick.dy)*brace
        end
        -- Place the calyx on a short arc around the planted foot. Move the
        -- whole head (lips, eyes, fire and muzzle included), never just scale
        -- the stem to hide a gap. This runs on the basic rig as well.
        if warm then
            local foot=soil.Position+V(0,.18,0)
            local link=(head*C(-.108,-.725,0)).Position-foot
            local d=link.Magnitude
            if d>.0001 then
                local bounded=Crown.neck(d)
                head=head+link*((bounded-d)/d)
            end
        end
        local leafKick=(crystal or warm) and scale*strength*sin(pi*clamp((age-.055)/.242,0,1)) or 0
        for i,spec in ipairs(Skin.frostLeaves) do
            local wave=leafKick*(i%2==1 and 1 or -1)
            if warm then
                local follow=sin(pi*clamp((age-.032-.012*i)/.136,0,1))
                local echo=sin(pi*clamp((age-.163-.009*i)/.159,0,1))
                local grip=smooth((charge-.19-.047*i)/.561)+.38*math.exp(-((charge-.93-.009*i)/.056)^2)
                local foot=scale*(.337*strength*follow-.09*inhale-.189*grip-.235*echo-.086*settle+.15*rail)
                frames[spec[1]]=soil*A(.079*wave-.063*foot,(.064*foot-.156*scale*grip)*(i%2==1 and 1 or -1),.048*wave+foot*(i<=2 and 1 or -.71))
            else
                local curl=scale*(cue.frostLeaf or 0)
                if u and u.frostStyle then
                    curl=curl+scale*(.078*(u.winterNod or 0)+.069*strength*sin(pi*clamp((age-.057-.013*i)/.153,0,1)))
                end
                local side=i%2==1 and 1 or -1
                frames[spec[1]]=(leafKick>.001 or math.abs(curl)>.0001) and
                    soil*A(.024*wave+.51*curl*side,-.428*curl*side,.022*wave+(i<=2 and 1 or -.78)*curl) or soil
            end
        end
        frames.stem=hip*C(0,.227,0)*A(.54*sway,0,-.568*(send-.098*hit))*C(0,-.227,0)
        if r.fine then
            local foot=(base*C(0,.18,0)).Position
            if brace~=0 then foot=foot+V(-b.fireKick.dx,0,-b.fireKick.dy)*brace end
            local tip=(head*C(-.108,-.725,0)).Position
            local axis=tip-foot
            local up=axis.Unit
            local right=up:Cross(base.ZVector).Unit
            local stem=r.groups.stem[1]
            local width=clamp(1+((warm and 1.78 or 1.54)-axis.Magnitude)*.12+.061*hit,.91,1.135)
            stem.p.Size=V(stem.original.X*width,axis.Magnitude,stem.original.Z*width)
            frames.stem=CFrame.fromMatrix((tip+foot)*.5+right*(stem.cf.Position.X*width),right,up)*stem.cf:Inverse()
        end
        frames.cup=head*C(0,-.936*(height-1),0)
        if r.groups.swan then
            frames.swan,frames.petals=head,frames.cup
            local function vane(layer,y)
                local delay=(layer-1)*((not warm and u and u.frostStyle) and .049 or .035)
                local wave=sin(pi*clamp((age-delay)/.117,0,1))
                    -.51*sin(pi*clamp((age-.117-delay)/.164,0,1))
                    +.133*sin(pi*clamp((age-.281-delay)/.127,0,1))
                local fan=(u and u.winterFan or 0)+(cue.frostLag and cue.frostLag[layer] or cue.frostWing or 0)
                if not warm and u and u.frostStyle then
                    local night=u.frostStyle==2
                    local armed=not u.showPose and heavy and not b.pending and .51 or 0
                    local wind=b.pending=="Spike" and clamp(1-left/.12,0,1) or 0
                    local ordinal=(b.series or 0)%4
                    local kick=b.attack=="Spike" and 1.61 or ordinal==2 and 1.19 or .94
                    local snap=sin(pi*clamp((age-delay)/.146,0,1))
                    local prepare=wind*(1-smooth((wind-.77)/.23))
                    fan=fan+(night and -1 or 1)*(armed+.86*wind-.39*prepare)
                        +wave*kick*(night and 1.24 or .92)+layer*.113*snap*(night and -1 or 1)
                        +.10*sin(t*2*math.pi/(night and 3.2 or 2.6)-.32*layer)
                end
                local lift=layer==1 and 1 or layer==2 and .39 or -.52
                local echo=sin(t*2.29+phase-.81*layer)
                local flutter=scale*(.031*sin(t*3.23+phase-layer*.87)+.035*r.run+.025*step*lift
                    +.083*lift*inhale-(.134*lift+.029)*strength*wave
                    -.126*lift*fan+.011*echo*lift)
                local drift=scale*(.025*r.lean+.008*step+.014*echo*r.run+.009*strength*wave)*layer
                return head*C(-.485,y,0)*A(.31*drift,drift,flutter)*C(.485,-y,0)
            end
            frames.plumes=vane(1,.447)
            frames.plumesMid=vane(2,.148)
            frames.plumesLow=vane(3,-.309)
        end
        -- Give the loaded shooter a focused expression while the eyelids and
        -- catchlights stay on the same spherical seats during cheek inflation.
        local focus=warm and (.044+.896*smooth((charge-.15)/.85)) or 0
        for key,eyeSide in pairs(Skin.frostEyeSign) do
            local frame=head
            if focus>.001 then
                local pivot=frostSeats[eyeSide]*faceSize
                local az=Skin.iceLongitude*eyeSide
                frame=head*C(pivot)*A(0,-az,0)*A(-eyeSide*.394*focus,0,0)*A(0,az,0)*C(-pivot)
            end
            frames[key]=frame
        end
        if warm then
            local heat=math.max(smooth(charge),puff*.98)
            local flicker=reduce and 0 or .063*sin(t*12+phase)*(.44+.56*heat)
            r.glaze=math.floor(24*clamp(.113+.82*heat+flicker+.181*math.exp(-((charge-.502)/.041)^2),0,1)+.5)
        end
        -- Squash/stretch can exceed the sculpted endpoint. Saturate the
        -- discrete selection only, retaining continuous inflation on the rig.
        local cheeks=1+math.floor(clamp(inhale,0,1)*(#Skin.frostCheeks-1)+.5)
        if not r.fine then
            cheeks=1
            faceSize=faceSize+V(0,.021,.085)*inhale
        elseif r.compact then cheeks=Skin.mobileCheek[cheeks] end
        for index,pose in ipairs(Skin.frostCheeks) do
            frames[pose[1]],hidden[pose[1]]=head,index~=cheeks
        end
        local tick=(t+phase)%8.71
        local wink=(reduce or (warm and fireHold and not b.sunAt)) and 0 or 1-smooth(math.min(abs(tick-2.71),abs(tick-7.49))/.089)
        local blink=math.max(wink,squeeze,hit*.819,cue.frostBlink or 0,(not warm and u and u.twinLids) or 0)
        hidden.lids,hidden.eyes=blink<.568,blink>=.568
        hidden.frostLid,hidden.frostEye=hidden.lids,hidden.eyes
        shut=blink
        local mouthClose=r.groups.swan and close*(.78+.22*close^5) or close
        local chosen=puff>.745 and 13 or puff>.252 and 12 or 1+math.floor(clamp(mouthClose,0,1)*10+.5)
        if r.compact then chosen=Skin.mobileLip[chosen] end
        if not r.fine then
            lipSize=lipSize*V(1-.041*mouthClose,1-.365*mouthClose+.058*puff,1-.097*mouthClose+.049*puff)
            r.bowl=1-.949*mouthClose+.069*puff
        end
        local join=shape.frostJoin*(faceSize.X-lipSize.X)
        local lip=head*C(join,0,0)
        for index,item in ipairs(Skin.frostMouth) do
            local key=item[1]
            frames[key],hidden[key]=lip,index~=(r.fine and chosen or 1)
        end
        if u then
            local pose=Skin.frostMouth[chosen]
            local tip=1.619+.029*(pose[5] or 0)-.091*pose[4]
            u.frostPort=(lip*C(tip*lipSize.X,shape.frostLipY(pose[4])*height,0)).Position
            u.iceCuts,u.iceRoots=u.iceCuts or {},u.iceRoots or {}
            u.iceCharge,u.iceHeavy,u.iceKick=close,heavy,puff
            u.rimePress=crystal and heavy and pressure or 0
            u.iceHead=head
            u.shadowPress,u.shadowLift=.07*inhale,.048*idle
        end
        if warm then
            Crown.motion(r,frames,head,t,age,charge,fireHold or cue.solarCharge,b,dt,reduce)
            if u then
                u.solarPort,u.solarHead=u.frostPort,head
                u.firePlume,u.solarWicks=r.plume,r.wicks
            end
        else
        for i,cut in ipairs(Skin.frostCut) do
            local theta=cut[10]
            local a=age-.031-.011*(1+cos(theta))-.006*(i%2)
            local flutter=sin(pi*clamp(a/.156,0,1))-.33*sin(pi*clamp((a-.156)/.163,0,1))
            local bend=scale*(.029*sin(t*3.38+phase+theta)+(heavy and (crystal and .169 or .128) or .083)*inhale-.15*strength*flutter
                +.061*r.lean*sin(theta)+.025*step*cos(theta))
            local torsion=scale*(.025*cos(theta+3.19*t)-.05*flutter*sin(theta))
            local hinge=head*C(V(cut[1],cut[2],cut[3])*faceSize)*A(theta,0,0)
                *A(torsion,0,bend)*A(-theta,0,0)*C(-cut[1],-cut[2],-cut[3])
            frames["ice"..i]=hinge
            if u then
                u.iceRoots[i]=(hinge*C(cut[1],cut[2],cut[3])).Position
                u.iceCuts[i]=(hinge*C(cut[4],cut[5],cut[6])).Position
            end
        end
        end
    elseif k=="Torch" then
        -- The jaw and the upward column use seconds on the same summon clock.
        local rise=b.pending=="Wyrm" and clamp(.86-(b.wind-u.sim),0,.86)
        local lit
        heat=b.heat or 0
        if u and u.showPose then
            heat,age,rise=100*(cue.fan or 0),20,nil
        end
        local lead=u and u.breathDue and u.breathDue-t
        local confirmed=u and u.torchConfirm and not u.showPose and t-u.torchConfirm
        frames,lit,flameSize=Dragon.pose(base,t,age,b.attack=="Flare",rise,heat,side,idle,hit,reduce,cue,lead,confirmed)
        if u and not u.showPose then
            local rest=1-clamp(kick+(rise or 0)*2,0,1)
            local droop=fatigue*rest
            local lift=(u.swayLift or 0)*rest
            local fan=(u.swayTip or 0)*(.51+.49*rest)
            -- Rotate the entire head around the neck. Horns, jaw and the true
            -- breath origin stay together when the frill follows through.
            local neck=base*C(0,1.63-.107*droop+.051*pant+.064*recover+.042*lift,0)
                *A(0,0,-.114*droop+.048*pant+.093*recover+.041*lift)*C(0,-1.63,0)*base:Inverse()
            for key,frame in pairs(frames) do
                if key~="foot" then frames[key]=neck*frame end
            end
            frames.fins=frames.fins*C(-.81,0,0)*A(0,0,.166*droop-.143*recover+.18*fan)*C(.81,0,0)
            frames.brow=frames.brow*C(0,-.044*droop,0)
            if r.variant=="TorchCourt" then
                -- Lift the ridge independently of the jaw. The nose and
                -- breath origin retain the same forward direction.
                local intent=math.max(rise or 0,clamp(heat/100,0,1)*.62)
                local front=math.max(0,base.RightVector.Z)^2
                frames.brow=frames.brow*C(-.055-.051*front,.148+.073*front-.044*kick-.042*intent+.041*hit,0)
                    *A(0,0,-.069*intent+.056*hit)
                frames.eyes=frames.eyes*C(.016+.037*front,.072+.034*front-.019*intent,0)
            end
            local prep=Dragon.prepare(lead)
            shut=math.max(shut,.23*droop,.32*prep)
            local plant=rise and math.sin(pi*clamp(rise/.284,0,1)) or 0
            u.shadowPress=.19*hit+.075*kick+.17*prep+.28*plant-.12*(rise or 0)
        end
        if u then
            u.torchHead,u.torchFins=frames.head,frames.fins
            local upper=(frames.head*C(1.67,-.105,0)).Position
            local lower=(frames.jaw*C(1.56,-.133,0)).Position
            u.torchLips=upper:Lerp(lower,.42)
        end
        -- The blue tongue follows the live lip socket in GardenFX. The
        -- neutral plant, including its red frill, keeps its original pigments.
        if u then u.torchOpen=lit and flameSize or .38 end
        hidden.flame=not lit or (u and u.torchFive) or false
    elseif k=="Husk" then
        -- Record the visual impulse on release. Cooldown color follows the
        -- replicated fire timer, including speed modifiers and held attacks.
        local remaining=(b.nextShot or 0)-(u and u.sim or 0)
        local shot=u and u.fire and not b.wind and not u.showPose
        if b.wind then load=clamp(1-(b.wind-u.sim)/(b.pending=="Drill" and .5 or .35),0,1) end
        if cue.drillAge then
            age,load=cue.drillAge,cue.drillLoad
            side,idle=0,0
        end
        coconut=Coconut.motion(t,age,load,remaining,shot,idle,hit,side,reduce,cue)
        if u and not u.showPose then
            local tired=fatigue*(1-load)*(1-.86*clamp(kick,0,1))
            coconut.tilt=coconut.tilt-.066*tired+.031*pant+.085*recover
            coconut.brow=coconut.brow-.044*tired
            coconut.curl=coconut.curl-.136*tired+.147*recover+.052*pant
            local settled=1-clamp(load+kick+hit+((shot and age<.65) and 1 or 0),0,1)
            coconut.fuse=coconut.fuse+.164*(u.swayTip or 0)*settled
            coconut.curl=coconut.curl+.089*(u.swayLift or 0)*settled
            coconut.rise=coconut.rise+.036*(u.swayLift or 0)*settled
            u.shadowLift,u.shadowPress=coconut.rise,.15*hit+.11*load
            u.shadowX,u.shadowZ=base.RightVector.X*coconut.travel,base.RightVector.Z*coconut.travel
        end
        frames=Coconut.frames(coconut,base,C,A)
        if cue.drillAge then cue.muzzle=frames.head*C(1.81,0,0) end
        if u and r.variant=="HuskCourt" then
            local front=math.max(0,base.RightVector.Z)^2
            frames.brow=frames.brow*C(-.037+.034*front,.219+.054*front+.043*hit,0)*A(0,0,-.106*load+.073*hit)
            frames.eyes=frames.eyes*C(-.024+.075*front,.197+.038*front-.027*load,0)
        end
        hidden.spark,hidden.fuse=not coconut.lit,not coconut.fused
        shut=math.max(shut,coconut.shut)
    end
    for key,parts in pairs(r.groups) do
        local cf=frames[key]
        local gone=hidden[key] or false
        for _,item in ipairs(parts) do
            if k=="Frost" then
                -- Never overwrite the visibility of hidden mouth, cheek or eyelid poses.
                local ghost=u and u.frostGhost==true or false
                if ghost~=item.ghost then
                    item.ghost=ghost
                    item.p.LocalTransparencyModifier=ghost and (Skin.frostEyeSign[key] and .32
                        or key:sub(1,3)=="ice" and .5 or .58) or 0
                end
            end
            if warm and r.fine and not gone and r.glaze~=item.glaze and (Skin.frostFace[key] or Skin.frostLip[key]) then
                local start=rgb(251,225,210)
                item.p.Color=start:Lerp(rgb(255,252,234),r.glaze/24)
                item.glaze=r.glaze
            end
            if k=="Frost" and not gone then
                item.original=item.original or item.p.Size
                if u and u.frostStyle and (cue.tintPulse or item.winterTint) and (key=="swan" or key:sub(1,6)=="plumes") then
                    item.winterTint=item.winterTint or item.p.Color
                    local glint=u.frostStyle==2 and rgb(255,244,202) or rgb(68,132,220)
                    item.p.Color=item.winterTint:Lerp(glint,(cue.tintPulse or 0)*.317)
                end
                local side=Skin.frostEyeSign[key]
                local scale=(side or Skin.frostFace[key] or key=="swan" or key:sub(1,6)=="plumes") and faceSize or Skin.frostLip[key] and lipSize
                -- The lower end of the scroll rides the expanding cheek.
                -- Lift both sides off the changing surface by equal amounts.
                if not r.fine and item.p.Name=="Mouth" then
                    scale=scale*V(1,r.bowl,1)
                elseif scale and key=="swan" then
                    scale=scale+V(0,.022,.105)*inhale
                elseif scale and key:sub(1,6)=="plumes" then
                    scale=scale+V(0,0,.028)*inhale
                end
                if scale then
                    local delta=item.cf.Position*(scale-V(1,1,1))
                    if side and (key=="eyes" or key=="frostEye") then
                        local dy=-scale.Y*.396*shut
                        delta=delta+V(0,(item.cf.Position.Y-frostSeats[side].Y)*dy,0)
                        scale=scale+V(0,dy,0)
                    end
                    if item.scale~=scale then
                        item.p.Size=item.original*scale
                        item.scale=scale
                    end
                    cf=frames[key]*C(delta)
                end
            end
            if k~="Frost" and (key=="eyes" or key=="eyeL" or key=="eyeR") then
                item.original=item.original or item.p.Size
                local openness=1-.93*shut
                if item.openness~=openness then
                    local d=item.original
                    local lift=u and r.variant=="TorchCourt" and 1.11 or 1
                    item.p.Size=V(d.X*lift,math.max(.008,d.Y*openness*lift),d.Z)
                    item.openness=openness
                end
            end
            if heat and r.fine and (key=="horns" or key=="eyes" or key=="fins") then
                local hot=heat>=(key=="fins" and 40 or 60)
                if item.hot~=hot then
                    local frill=r.variant=="TorchCourt" and rgb(244,211,193) or rgb(204,168,183)
                    item.p.Color=hot and Color3.new(1,1,1) or key=="fins" and frill or rgb(232,222,207)
                    item.hot=hot
                end
            end
            if flameSize and key=="flame" and r.fine then
                item.p.Size=item.original*flameSize
            elseif coconut and key=="spark" and r.fine then
                item.p.Size=item.original*coconut.spark
            elseif coconut and key=="eyes" and r.fine then
                local eyelid=math.max(coconut.dim,.875*shut)
                if item.dim~=eyelid then
                    item.p.Color=Color3.new(1,1,1):Lerp(rgb(40,14,13),eyelid)
                    item.dim=eyelid
                end
            elseif coconut and item.dim~=coconut.dim then
                item.tint=item.tint or item.p.Color
                item.p.Color=item.tint:Lerp(rgb(34,27,39),coconut.dim)
                item.dim=coconut.dim
            end
            item.p.CFrame=cf*item.cf
            if gone~=(item.gone or false) then item.p.Transparency=gone and 1 or 0 item.gone=gone end
        end
    end
    if not u or u.image then return end
    local light=u.light
    light.OutlineColor=shade[r.id] or rgb(42,93,39)
    light.OutlineTransparency=k=="Frost" and r.fine and .697 or (k=="Husk" or k=="Torch") and .144 or .074
    light.FillColor=b.frozen and rgb(101,212,246) or b.burn and (u.blueBurn and rgb(44,153,255) or rgb(255,111,47))
        or u.blueHit and u.guardColor or rgb(255,192,122)
    light.FillTransparency=1-math.max(hit*.39*Display.peak,b.frozen and .38 or b.burn and .14 or 0)
end
task.defer(prepare)
return Cast
