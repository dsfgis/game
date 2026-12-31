-- The card keeps its original surfaces. Court poses may use a finer skin.
local S=game:GetService("ReplicatedStorage")
local Rules=require(S:WaitForChild("Combat"))
local Display=require(S:WaitForChild("DisplaySettings"))
local Models=require(S:WaitForChild("PlantModels"))
local skin=require(S:WaitForChild("MelonSkin"))
local Rig={}
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local cos,sin,abs,pi,max,min=math.cos,math.sin,math.abs,math.pi,math.max,math.min
local baked={}
-- Several models can be converting at first spawn. Retry only transient
-- allocation failures, off the draw path, and keep the primitive fallback.
local function bake(batch,name)
    local ok,mesh,part=pcall(Models.surface,batch,name,nil)
    for attempt=1,3 do
        if ok or not string.find(tostring(mesh),"mesh budget",1,true) then break end
        task.wait(.21*attempt)
        ok,mesh,part=pcall(Models.surface,batch,name,nil)
    end
    return ok,mesh,part
end
task.spawn(function()
    for _,name in ipairs({"Rind","Striped","Crescent","Basket","Coil","Shard"}) do
        local batch=skin(name)
        batch.loadAs="Melon"
        local ok,mesh,part=bake(batch,name)
        if ok then baked[name]={mesh=mesh,part=part} end
    end
    -- Give the shell damage stages priority over optional fruit refinements.
    while Models.starting and Models.starting() do task.wait(.1) end
    if not Models.worn("leaf") then return end
    for _,name in ipairs({"Blade","Basket","Rind","Crescent","Striped","Bloom","Socket"}) do
        task.wait()
        if not baked.Rind then break end
        local ok,mesh,part=bake(skin(name,true),"Court"..name)
        if not ok then warn("PlantDuel: court mesh unavailable",name,mesh) break end
        part:SetAttribute("CourtFinish","Court"..name)
        baked["Court"..name]={mesh=mesh,part=part}
    end
    -- Allocate the optional shower surfaces last. A low-memory client can
    -- always draw the standard rig and the primitive version of the shower.
    local shapes=require(S:WaitForChild("RainShapes"))
    for _,name in ipairs(shapes.names) do
        task.wait()
        local key="Storm"..name
        local ok,mesh,part=bake(shapes.build(name),key)
        if not ok then break end
        part:SetAttribute("StormShape",name)
        baked[key]={mesh=mesh,part=part}
    end
end)
function Rig.stormReady(name)
    return baked["Storm"..name]~=nil
end
local white=rgb(255,255,255)
local dark,leaf,lime=rgb(40,103,33),rgb(75,158,40),rgb(168,222,59)
local ink,red,peach=rgb(30,46,22),rgb(244,55,69),rgb(255,142,93)
local function clip(t) return max(0,min(1,t)) end
local function ease(t)
    t=clip(t)
    return t*t*(3-2*t)
end
local function bump(t)
    t=clip(t)
    return 4*t*(1-t)
end
function Rig.part(root,name,geometry)
    local ref=geometry and not Models.compat() and baked[geometry]
    if ref and not Models.usable(ref.part) then ref=nil end
    local p=ref and ref.part:Clone() or Instance.new("Part")
    p.Name=name
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    if not ref or not geometry:match("^Court") then p.Material=Enum.Material.SmoothPlastic end
    if not ref then
        local mesh=Instance.new("SpecialMesh")
        mesh.MeshType=Enum.MeshType.Sphere
        mesh.Parent=p
    end
    p.Parent=root
    return p,ref~=nil
end
-- Slots are stable even when the fruit is exchanged for three slices.
function Rig.put(set,name,cf,size,color,alpha,geometry)
    local item=set.slots[name]
    if set.court and geometry and baked["Court"..geometry] then geometry="Court"..geometry end
    local ref=geometry and baked[geometry]
    local want=ref and not Models.compat() and Models.usable(ref.part)
    if not item or not item.p.Parent or want and (not item.mesh or item.key and item.key~=geometry)
        or item.mesh and (not want or not Models.usable(item.p)) then
        if item then item.p:Destroy() end
        local p,mesh=Rig.part(set.root,name,geometry)
        item={p=p,mesh=mesh,key=geometry}
        set.slots[name]=item
    end
    if geometry and not item.key then item.key=geometry end
    local p=item.p
    p.Transparency=alpha or 0
    if p.Transparency<1 then
        local tint=item.mesh and white or color
        if set.court and not item.mesh then
            if name=="Gourd" or name=="Loaded" then tint=color:Lerp(rgb(180,233,68),.39)
            elseif name:match("^Leaf") then tint=color:Lerp(rgb(113,204,55),.31) end
        end
        if set.court and geometry=="Coil" and item.mesh then tint=rgb(216,226,240) end
        p.CFrame,p.Size,p.Color=cf,size,tint
    end
    return item.mesh
end
function Rig.fruit(set,id,cf,d,name)
    local cut=id=="slice"
    local partName=name or "Pulp"
    local current=set.slots[partName]
    if current and not current.mesh and not Models.compat() and baked[cut and "Crescent" or "Striped"] then
        for k,item in pairs(set.slots) do
            if k~=partName and string.sub(k,1,#partName)==partName then
                item.p:Destroy()
                set.slots[k]=nil
            end
        end
    end
    if cut then
        if not Rig.put(set,partName,cf,V(d,.52*d,.185*d),red,0,"Crescent") then
            Rig.put(set,partName.."Peel",cf*C(0,-.07*d,0),V(d*1.03,d*.51,d*.165),dark)
            for j=-1,1 do
                Rig.put(set,partName.."Pip"..j,cf*C(.22*d*j,0,.088*d),V(.05,.075,.029)*d,ink)
            end
        end
    else
        if set.court then
            local stalk=cf*C(-.614*d,0,0)*A(.52,.16,-.48)
            Rig.put(set,partName.."Stem",stalk*C(-.051*d,0,0),V(.161,.064,.054)*d,rgb(97,121,42))
            Rig.put(set,partName.."Bud",stalk*C(-.116*d,.049*d,0)*A(0,.45,-.97),V(.144,.044,.078)*d,rgb(124,188,55))
        end
        if not Rig.put(set,partName,cf,V(1.24*d,d,d),lime,0,"Striped") then
            for j=1,5 do
                Rig.put(set,partName.."Band"..j,cf*A(j*pi/5,0,0),V(1.237,1.034,.32)*d,dark)
            end
        end
    end
end
local function hide(set,prefix)
    for k,v in pairs(set.slots) do
        if string.sub(k,1,#prefix)==prefix then v.p.Transparency=1 end
    end
end
local function render(set,u,cf,now,win)
    local cue=u.showPose
    local dunk=cue and cue.dunk
    local t=now+u.phase
    local sim=u.clock and u.clock+min(.12,now-u.sync) or 0
    local b=u.sample
    local age=b and b.raiseAt and sim-b.raiseAt or -1
    local lower=b and b.lowerAt and sim-b.lowerAt or -1
    local fire=b and b.thrownAt and sim-b.thrownAt or 10
    local cut=b and b.load=="slice"
    local left=b and b.nextShot-sim or 99
    local leftLife=u.life
    if cue or u.finished then age,lower,fire,left,cut=-1,-1,10,99,false end
    if cue and cue.pulse then fire=cue.pulse end
    local idle=Display.reduce and 0 or sin(t*3.8)
    local up=ease((age-.045)/.295)*(1-ease(lower/.245))
    local recoil=bump(fire/.18)
    local pull=ease((.34-left)/.265)*(1-ease((.074-left)/.074))
    -- Preload and release the spring under the first three sky streaks.
    -- The loaded volley and the ordinary throwing clock stay independent.
    local rainRecoil=0
    if b and b.rain and not cue and not u.finished and not Display.reduce then
        local age=sim-b.rain.at
        local t0=age
        if age>=2.62 then
            t0=(age-2.62)*.53
        elseif age>=.30 then
            t0=(age-.30*min(3,math.floor(age/.30)))*1.17
        end
        pull=max(pull,bump(t0/.117))
        rainRecoil=ease((t0-.063)/.093)*(1-ease((t0-.191)/.158))
        recoil=max(recoil,rainRecoil)
    end
    local pressure=u.press
    local hurt=bump((now-(u.hit or -2))/.177)
    if pressure and now-pressure.at<.23 then
        local recovery=ease((now-pressure.release)/.134)
        hurt=max(hurt*.78,pressure.power*(1-recovery)*(Display.reduce and pressure.style and .46 or 1))
    end
    local leap=win and max(0,sin((now-(u.cheerTime or now))*7.1))^2 or 0
    if win then u.cheerTime=u.cheerTime or now else u.cheerTime=nil end
    local defeat=leftLife<=0
    local flat=.205*hurt+.13*pull+.21*recoil+(set.court and not Display.reduce and (.025*hurt+.028*pull+.045*recoil) or 0)+.19*bump(age/.18)+.13*bump(lower/.24)+(cue and cue.squash or 0)
    local follow=u.springBack or 0
    local pant=u.pant or 0
    -- The spring and loaded fruit follow the cup. Suppress secondary sway
    -- while the throw, the tall bloom or a cinematic owns the pose.
    local sway=set.court and not cue and not Display.reduce and (1-up)*(1-pull)*(1-recoil)*(1-hurt) or 0
    local carried=(u.swayTip or 0)*sway
    local swaying=(u.swayLift or 0)*sway
    flat=flat-.055*follow
    u.shadowLift,u.shadowPress=.24*leap,.68*flat
    local scale=set.scale
    local function at(x,y,z) return C(x*scale,y*scale,z*scale) end
    local base=cf*at(0,.038+.24*leap,0)
    local function put(name,c,x,y,z,color,alpha,geometry)
        return Rig.put(set,name,c,V(max(.008,x),max(.008,y),max(.008,z))*scale,color,alpha,geometry)
    end
    local root=set.root.PrimaryPart
    root.CFrame=cf
    local sculpt=set.court
    local bloom=sculpt and baked.CourtBloom and up>.34
    local fatigue=sculpt and clip((.44-leftLife)/.35) or 0
    local h=(1.66+up*1.49)*(1-min(.54,flat))+.045*idle
    local w=1.27-.23*up+.23*flat
    local depth=1.53-.52*up+.16*flat
    local rock=.034*idle+.11*pull-.12*recoil-.085*hurt+(cue and cue.tilt or 0)
    if sculpt then
        h=h+.097*(1-up)+.035*idle*fatigue+.054*pant
        w=w+.036*(1-up)
        depth=depth+.104*(1-up)
        rock=rock-.076*fatigue+.026*idle*pull+.068*follow-.026*pant+.035*swaying
    end
    if defeat then rock=-.34 end
    local axis=base*at(0,.20,0)*A(0,0,rock)
    local head=axis*at(0,.5*h,0)
    put("Gourd",head,2*w,h,2*depth,lime,0,bloom and "Bloom" or "Rind")
    if sculpt then
        -- The six leaf roots overlap under this calyx. Keep their tips
        -- free to fan out while the tall launch pose narrows the torso.
        put("Calyx",base*at(0,.221,0),1.115+.163*up,.372,1.212+.129*up,rgb(82,174,55))
    end
    for j=1,6 do
        local a=(j-.5)*pi/3
        local droop=leftLife<.45 and j%2==0
        local blade=base*A(0,a,0)*at(.85,.168,0)*A(0,0,.065+.05*idle+.21*up+.11*recoil)
        local hue=droop and rgb(159,166,44) or j%2==1 and leaf or dark
        if set.court then
            local flutter=Display.reduce and 0 or .036*sin(j*2.61+t*1.4)+.103*sin(3*j+fire*18)*recoil+.108*follow*cos(a)-.061*pant
            local curl=.106*carried*cos(a)+.059*swaying*sin(a)
            if curl~=0 then blade=blade*at(-.77,0,0)*A(0,0,curl)*at(.77,0,0) end
            blade=blade*A(.104*sin(2*j)+flutter,.073*cos(j)+.084*up*sin(j),flutter-.142*fatigue*(j%2))*at(-.07*up,.049*up,0)
            local mesh=put("Leaf"..j,blade,1.64+.15*up+.13*sin(j*11),.42,.89+.063*cos(j),hue,0,"Blade")
            if mesh then
                set.slots["Leaf"..j].p.Color=droop and rgb(255,203,83) or j%2==1 and white or rgb(227,244,245)
            end
            put("Vein"..j,blade*at(.12,.12,0),1.03,.092,.099,rgb(174,211,64),mesh and 1 or 0)
        else
            put("Leaf"..j,blade,1.55,.24,.83,hue)
            put("Vein"..j,blade*at(.12,.08,0),1.03,.105,.099,rgb(174,211,64))
        end
    end
    -- Flatten into the rosette, raise the torso, reveal the cut rim and
    -- pulse the opening downward on each vertical launch.
    local cap=axis*at(0,h-.12,0)
    local r=(.18+1.67*up)*(1+.18*recoil)
    if sculpt and baked.CourtBloom then
        -- The red throat, pith and inner rind live in the continuous
        -- Bloom surface. OpenTop sits at the bottom of the real cavity.
        local hole=axis*at(0,h*.786,0)
        put("OpenTop",hole,w*.687,h*.072,depth*.687,rgb(111,17,42),bloom and 0 or 1)
        for j=1,9 do
            local a=j*(2*pi/9)+.046*sin(j*17)
            local d=.649+.023*cos(5*j)
            local lip=axis*at(w*d*cos(a),h*(.955+.004*sin(3*a)),depth*d*sin(a))
            put("CrownSeed"..j,lip*A(0,-a,0)*A(0,0,.226),.141,.061,.084,ink,bloom and 0 or 1)
        end
        -- Reveal the waiting fruit during the last tenth of the windup.
        -- The first projectile snapshot takes its place at the same socket.
        local ready=bloom and lower<0 and left>=0 and ease((.157-left)/.157) or 0
        if ready>.02 then
            local melon=axis*at(0,h*(.858+.202*ready),0)*A(.42,0,1.2)
            put("RisingFruit",melon,2.08*ready,1.68*ready,1.68*ready,lime,0,"Striped")
        elseif set.slots.RisingFruit then set.slots.RisingFruit.p.Transparency=1 end
    else
        put("CrownEdge",cap,r+.16,.205,r+.16,dark,up<.04 and 1 or 0)
        put("CrownFlesh",cap*at(0,.071,0),r,.153,r,rgb(243,250,143),up<.05 and 1 or 0)
        put("OpenTop",cap*at(0,.10,0),r*.85,.15,r*.85,red,up<.06 and 1 or 0)
        put("Throat",cap*at(0,.147,0),r*.58,.084,r*.58,rgb(112,28,48),up<.1 and 1 or 0)
        for j=1,8 do
            local a=j*pi/4
            put("CrownSeed"..j,cap*A(0,a,0)*at(r*.355,.166,0),.139,.042,.08,ink,up<.28 and 1 or 0)
        end
    end
    -- A single pulse follows the release of a charged melon.
    local launch=age>=0 and fire>=0 and fire<.22 and up>.6
    local pulse=clip(fire/.22)
    for j=1,12 do
        local name="Spout"..j
        if launch then
            local a=j*pi/6
            local distance=.56+pulse*(Display.reduce and .46 or .94)
            local y=.2+.47*pulse+.17*(j%3)*pulse
            local cf=cap*A(0,a,0)*at(distance,y,0)*A(0,0,-.26)
            put(name,cf,j%2==0 and .13 or .22,.084+.177*(1-pulse),distance*.645,
                j%2==1 and rgb(255,117,127) or rgb(255,214,131),.13+.87*pulse)
        elseif set.slots[name] then set.slots[name].p.Transparency=1 end
    end
    -- The spring runs socket to socket, from the back of the gourd to
    -- the side of the rind. Keep its ends attached through the entire throw.
    local stowed=(1-up)*(defeat and .68 or 1)
    local snap=bump((.11-left)/.19)
    local lift=.174-.195*pull+1.18*recoil+.87*snap+.033*idle
    if sculpt then
        local weight=fire<.08 and 0 or ease((fire-.08)/.31)*(cut and .72 or 1)
        local settle=Display.reduce and 0 or sin(32*fire)*clip(1-fire/.41)
        lift=lift-.087*weight-.058*settle+.014*idle+.062*carried*weight
    end
    local joint=head*at((sculpt and -.974 or -.91)*w,.112*h,0)
    local span=(2.00+.19*pull-.21*recoil)*stowed
    local clearance=sculpt and math.max(0,.52*stowed-(.612*h+.237+span*sin(lift))) or 0
    local cup=joint*at(-span*cos(lift),span*sin(lift)+clearance,0)*A(0,0,-.06-.17*pull-.32*recoil)
    -- Carry the loaded basket through the flips, then drive it over the crown.
    -- Rotate the rear attachment up the rind so the spring stays outside it.
    local rim=stowed
    if dunk then
        local f,s=dunk.drive,dunk.swing
        local angle=pi*s
        local hinge=1.72*s
        local extension=2.53+.47*s+.46*dunk.wind
        local y=1.5+2.48*sin(angle)+.68*dunk.wind
        local target=base*at(-extension*cos(angle),y,0)*A(0,0,-angle-.058*(1-s))
        joint=head*at(-.974*w*cos(hinge),h*(.112*cos(hinge)+.466*sin(hinge)),0)
        cup=(cup*at(-.32*dunk.brace,.198*dunk.brace,0)):Lerp(target,f)
        rim=stowed*(1+.24*f*dunk.grow)
    end
    local tip=(cup*at(.922*rim,.025*rim,0)).Position
    local back=joint.Position
    local hideGear=stowed<.13
    local brass=sculpt and rgb(198,182,95) or rgb(214,181,81)
    if not hideGear then
        local axisSpring=CFrame.lookAt((back+tip)*.5,tip)
        local len=(back-tip).Magnitude/scale
        if set.court then
            local socket=axisSpring.Rotation
            put("HingeSocket",C(back)*socket*A(0,pi,0),.66*stowed,.61*stowed,.398*stowed,rgb(96,159,60),0,"Socket")
            put("CatchCollar",C(tip)*socket,.59*stowed,.56*stowed,.371*stowed,rgb(82,144,52),0,"Socket")
            put("HingeBand",C(back)*socket*at(0,0,-.093*stowed),.459*stowed,.463*stowed,.25*stowed,rgb(173,191,61))
            put("CatchBand",C(tip)*socket*at(0,0,.086*stowed),.414*stowed,.414*stowed,.215*stowed,rgb(205,191,101))
        end
        put("Hinge",joint,.34*stowed,.37*stowed,.37*stowed,brass)
        put("Catch",C(tip),.31*stowed,.32*stowed,.32*stowed,brass)
        if not put("Spring",axisSpring,.52*stowed,.52*stowed,len+.09*stowed,brass,0,"Coil") then
            -- Rounded fallback links for Studio accounts without dynamic meshes.
            set.slots.Spring.p.Transparency=1
            for j=0,32 do
                local f=j/32
                local rad=.19*stowed*min(1,f*12,(1-f)*12)
                local link=axisSpring*at(rad*cos(5*pi*f),rad*sin(5*pi*f),len*(f-.5))
                put("Link"..j,link,.164*stowed,.164*stowed,.164*stowed,brass)
            end
        elseif set.slots.Link0 then hide(set,"Link") end
        if not put("Cradle",cup,2.09*rim,.89*rim,2.09*rim,rgb(102,136,38),0,"Basket") then
            put("BowlLip",cup*at(0,.31*rim,0),1.99*rim,.23*rim,1.99*rim,rgb(255,240,155))
            put("BowlFlesh",cup*at(0,.34*rim,0),1.83*rim,.22*rim,1.83*rim,red)
        elseif set.slots.BowlLip then hide(set,"Bowl") end
    else
        for _,key in ipairs({"Spring","Link","Cradle","Bowl","Catch","Hinge"}) do hide(set,key) end
    end
    local remaining=b and b.sliceIndex and 4-b.sliceIndex or 3
    local size=stowed*(1+.095*pull)*(b and b.sliceAt and 1 or ease((fire-.07)/.32))
    size=size*(1-.94*rainRecoil)
    if dunk then
        size=dunk.age<0 and 1+.78*dunk.grow or ease((dunk.age-.392)/.226)
    end
    if defeat or age>=0 and lower<0 and up>.72 then size=0 end
    if cut then hide(set,"Loaded") else hide(set,"Wedge") end
    if size>.05 and cut then
        for j=1,3 do
            if j<=remaining then
                Rig.fruit(set,"slice",cup*at(0,.6*size,(j-2)*.37*size)*A((j-2)*.27,0,-.16),scale*1.61*size,"Wedge"..j)
            else hide(set,"Wedge"..j) end
        end
    elseif size>.05 then
        local level=dunk and dunk.grow*dunk.drive or 0
        Rig.fruit(set,"whole",cup*at(-.035*(1-level),.704*size,0)*A(0,0,-.81+.74*level),1.67*scale*size,"Loaded")
    else hide(set,"Loaded") hide(set,"Wedge") end
    local dizzy=u.stunned or defeat
    local strain=up>.1 or pull>.25 or recoil>.15 or (dunk and dunk.age<.13)
    local happy=win or cue and cue.intro and cue.intro>.9
    local tired=leftLife<=.24
    local blink=max(0,1-abs(t%3.58-.12)/.084)
    local shut=happy or hurt>.16 or (dunk and dunk.age>=0 and dunk.age<.097)
    local glance=b and u.targetAngle and .057*sin(u.targetAngle-u.facing) or 0
    -- Move the whole expression along the curved rind as it turns into
    -- profile. Share the same longitude with lids, catchlights and smile.
    local profile=sculpt and b and not cue and math.cos(u.facing or 0) or 0
    local yaw=.432*profile
    local function face(y,z)
        local ring=max(.01,1-(2*y/h)^2)
        if not sculpt then
            local rho=ring^.36
            local x=w*math.sqrt(max(.015,rho*rho-(z/depth)^2))
            return head*at(x+.025,y,z)*A(0,-z/depth*.86,0)
        end
        -- Specify longitude on the equator. As the head flattens the
        -- parallels shrink smoothly, even close to the top of the fruit.
        local rho=ring^.415
        local phi=math.asin(max(-.98,min(.98,z/depth)))+yaw
        local c,s=cos(phi),sin(phi)
        z=depth*rho*s
        local x=w*rho*c*(1-.071*y/h)+.024*sin(3*z/depth+4*y/h)
        local slope=math.atan(3.32*y*w*rho/(h*h*ring))
        return head*at(x,y,z)*A(0,-math.atan2(w*s,depth*c),slope)*at(.033,0,0)
    end
    -- Keep the expressive part of the face on the forward slope. Follow
    -- compression and the reveal of the open fruit instead of crossing its rim.
    local lift=sculpt and (.082+.035*profile^2)*(1-up)*clip(h/1.68) or 0
    local compress=sculpt and clip(h/1.73) or 1
    local eyeY=((sculpt and .196 or .025)+.164*up+lift)*compress
    for _,k in ipairs({-1,1}) do
        local z=k*((sculpt and .622 or .512)-.069*up)+glance
        local eye=face(eyeY,z)
        local open=max(.049,(strain and .347 or .451)*(1-blink))
        if sculpt then
            open=open*(1+.21*(1-blink))*(.37+.63*compress)
            local close=(dizzy or shut) and 1 or 0
            put("PupilRim"..k,eye*at(-.029,.012,0),.166,open+.055,.429,rgb(57,122,53),close)
            put("Iris"..k,eye*at(.065,-.112*open/.48,.014),.042,.064,.147,rgb(60,125,63),(close==1 or blink>.5) and 1 or 0)
            put("Glimmer"..k,eye*at(.079,-.033,.059),.031,.048,.042,rgb(216,248,157),(close==1 or blink>.5) and 1 or 0)
        end
        put("Pupil"..k,eye,sculpt and .156 or .146,open,sculpt and .367 or .282,ink,(dizzy or shut) and 1 or 0)
        put("Sparkle"..k,eye*at(.081,sculpt and .17*open or .066,-.032),.076,sculpt and .155 or .137,sculpt and .13 or .113,white,(dizzy or shut or blink>.51) and 1 or 0)
        -- Bend three overlapping strokes around ONE tangent frame so
        -- compression cannot fling the tip to a different meridian.
        local angle=k*(strain and -.56 or tired and .48 or -.09)
        local rise=(.361-.043*up+(happy and .026 or 0)-.038*pull)*compress
        local ridge=sculpt and face(eyeY+rise,z)*A(angle,0,0)
        for j=-1,1 do
            local brow
            if ridge then
                brow=ridge*at(-.009*j*j,-.037*j*j,.129*j)*A(.537*j,0,0)
            else
                brow=face(eyeY+.36-.047*j*j-.122*j*angle,z+.126*j)*A(.59*j+angle,0,0)
            end
            local outer=sculpt and j==k
            put("Brow"..k.."_"..j,brow,.107,j==0 and (sculpt and .153 or .136) or outer and .075 or .113,outer and .232 or .267,sculpt and rgb(32,86,48) or dark,dizzy and 1 or 0)
        end
        for s=-1,1,2 do
            local d=dizzy and 0 or s*.078
            put("Lid"..k.."_"..s,eye*at(.037,0,d)*A(s*(dizzy and .79 or happy and .54 or -.54),0,0),
                .109,.078,dizzy and .424 or .255,ink,(shut or dizzy) and 0 or 1)
        end
        put("Blush"..k,face(sculpt and -.026+lift or -.119,k*(sculpt and .882 or .708)),.115,.124,happy and .36 or (sculpt and .32 or .258),sculpt and (happy and rgb(249,146,94) or rgb(251,161,71)) or peach)
        put("Dew"..k,face(-.135+lift,k*.53),.111,.174,.132,rgb(96,205,250),tired and not dizzy and not happy and 0 or 1)
        put("Smile"..k,face(-.104+lift,k*.09)*A(k*((dizzy or tired) and .38 or -.38),0,0),.078,sculpt and .081 or .063,sculpt and .253 or .219,ink,
            (happy or strain) and 1 or 0)
    end
    local lip=face(-.118+lift,0)
    put("Mouth",lip,.112,happy and .30 or .177,happy and .45 or .185,rgb(87,43,30), (happy or strain) and 0 or 1)
    put("Tongue",lip*at(.053,-.059,0),.075,.13,.259,red,happy and 0 or 1)
    u.mood=dizzy and "dizzy" or happy and "cheer" or hurt>.16 and "hurt" or up>.1 and "launch"
        or strain and "charge" or tired and "grit" or "calm"
    u.nozzle=bloom and (axis*at(0,h*1.06,0)).Position or cap.Position
    u.cradle=(cup*at(0,.704,0)).Position
end

function Rig.model(court)
    local m=Instance.new("Model")
    m.Name="Melon"
    local root=Rig.part(m,"Root")
    root.Size,root.Transparency=V(.12,.12,.12),1
    m.PrimaryPart=root
    local set={root=m,slots={},scale=1,court=court}
    render(set,{life=1,phase=1.31},C(),0,false)
    return m
end
function Rig.sample(u,b,time)
    u.sample,u.clock,u.sync=b,time,os.clock()
end
function Rig.pose(u,cf,now,win)
    if not u.gourdParts then
        local set={root=u.model,slots={},scale=Rules.visualScale,court=true}
        for _,p in ipairs(u.model:GetChildren()) do
            if p.Name~="Root" then
                -- A match can start while the independent surfaces are
                -- baking. Preserve the actual key so a late bind upgrades
                -- an already cloned card mesh as soon as its court copy exists.
                local key=p:GetAttribute("CourtFinish")
                if not key and p:IsA("MeshPart") then key=p.Name=="Spring" and "Coil" or "Base" end
                set.slots[p.Name]={p=p,mesh=p:IsA("MeshPart"),key=key}
            end
        end
        u.gourdParts=set
    end
    render(u.gourdParts,u,cf,now,win)
    local age=now-(u.flashAt or -1)
    u.light.FillColor=u.chilled and rgb(98,181,255) or rgb(248,137,77)
    u.light.FillTransparency=u.chilled and .61 or 1-.57*Display.strength(u.flashHeavy)*clip(1-age/.135)
end
return Rig
