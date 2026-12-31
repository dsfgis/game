-- Procedural expressions are attached to the animated head in its bind space.
-- No client choices, combat data or random sequence are modified.
local storage=game:GetService("ReplicatedStorage")
local Display=require(storage:WaitForChild("DisplaySettings"))
local Shape=require(storage:WaitForChild("PlantShape"))
local scale=require(storage:WaitForChild("Combat")).visualScale
local Face={}
local V,C,A,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local abs,min,max,sin,cos,pi=math.abs,math.min,math.max,math.sin,math.cos,math.pi
local ink,brown,green=rgb(19,44,24),rgb(78,40,22),rgb(37,85,29)
local blush,pink,cream,blue=rgb(245,158,111),rgb(249,110,86),rgb(255,243,198),rgb(94,203,247)
local features={Eye=true,Glint=true,Socket=true,Pupil=true,Brow=true,BrowTip=true,Freckle=true,
    Smile=true,Dimple=true,SmileCrease=true}
local sides={-1,1}
local wearMood={"alert","worry","strain","grit"}
local idle={prep=0,kick=0,open=0,seal=0,volley=0,cheek=0,compression=0,gaze=0}
local function bind(u)
    local f={parts={},eyes={},pool={},used=0,visible=0}
    for _,item in ipairs(u.parts) do
        local p=item.part
        local name=p.Name
        if features[name] then
            local mesh=p:FindFirstChildOfClass("SpecialMesh")
            if mesh then
                local cf=item.bind
                local side=cf.Z<0 and -1 or 1
                if name=="Eye" then f.eyes[side]=cf.Position end
                f.parts[#f.parts+1]={name=name,part=p,mesh=mesh,size=mesh.Scale,base=cf,side=side}
            end
        end
    end
    u.faceBits=f.pool
    u.face=f
    return f
end
local function clamp(x) return max(0,min(x,1)) end
local function pulse(x,d)
    local p=clamp(x/d)
    return 4*p*(1-p)
end
local function aim(u,now,stage,win,m)
    local p=u.showPose
    local nut=u.kind=="Nut"
    local pea=u.kind=="Pea"
    if u.life<=0 then return "dizzy" end
    if win then return "cheer" end
    if p and p.intro then
        local t=p.intro
        if nut then
            if t<.52 then return "surprise" end
            if t<.72 then return "land" end
            if t<1.36 then return "grin" end
        elseif pea then
            if t<.72 then return "surprise" end
            if t<.89 then return "land" end
            if t<1.25 then return "happy" end
        elseif t<.56 then return "land"
        elseif t<1.35 then return "focus" end
        return "alert"
    end
    if p and p.finale then
        local t=p.finale
        if t>=p.impact+.12 then return nut and "grin" or pea and "happy" or "proud" end
        if nut then return t<.8 and "focus" or "rush" end
        if pea and t<1.13 then return "volley" end
        if not pea and t<.55 then return "focus" end
        return t<p.impact-.16 and "charge" or "release"
    end
    if u.stunned then return "stunned" end
    if nut and now-(u.guardAt or -10)<.31 then return "grin" end
    local hurt=now-(u.expressAt or u.hit or -10)
    if hurt<.055 then return "shock" end
    if hurt<(u.heavyHit and .245 or .172) then return "hurt" end
    if nut and u.bowling then return "rush" end
    if nut and u.primed then return "focus" end
    if u.chilled then return "cold" end
    if not nut then
        if m.volley>.01 then return "volley" end
        if m.open>.3 or m.kick>.2 then return "release" end
        if u.secondDue or m.prep>.42 or m.seal>.28 then return "charge" end
        if u.delighted and now-(u.flourish or -1)<.235 then return pea and "happy" or "proud" end
    end
    return wearMood[stage] or (not nut and not pea and "ready" or "calm")
end
local function blend(a,b,fraction) return (a or b)+(b-(a or b))*fraction end
local function expression(f,u,m,now,stage,win)
    local t=now+(u.phase or 0)
    local dt=now-(f.previous or -1)
    local k=1-math.exp(-max(0,dt)*31)
    f.previous=now
    local mood=aim(u,now,stage,win,m)
    -- The expression belongs to the actor, even when the face is
    -- rebound halfway through that same blink, charge or impact.
    if u.mood~=mood or not u.moodAt then u.moodAt=now u.mood=mood end
    f.changed=u.moodAt
    local nut=u.kind=="Nut"
    local double=u.kind=="Double"
    local dizzy=mood=="dizzy" or mood=="stunned"
    local happy=mood=="happy" or mood=="grin" or mood=="cheer"
    local pain=mood=="hurt" or mood=="land"
    local alert=mood=="shock" or mood=="surprise" or mood=="release"
    local focus=mood=="charge" or mood=="focus" or mood=="rush" or mood=="volley"
    local weary=mood=="strain" or mood=="worry" or mood=="grit" or mood=="cold"
    local squint=pain and .97 or focus and (mood=="rush" and .39 or .28)
        or weary and (.075*stage+.05) or double and .1 or 0
    local brow=focus and 1 or pain and .76 or weary and -.86 or alert and -.48
        or happy and -.32 or mood=="proud" and .33 or double and .17 or 0
    local bounce=Display.reduce and 0 or pulse(now-f.changed,.205)
    local height=1-squint+(alert and .22 or 0)+m.open*.045
    f.focus=blend(f.focus,brow,k)
    f.height=blend(f.height,height,pain and 1 or k)
    f.joy=blend(f.joy,happy and 1 or 0,k)
    f.gaze=blend(f.gaze,m.gaze,k)
    f.wide=blend(f.wide,alert and 1 or 0,k)
    f.twinkle=Display.reduce and 0 or .06*sin(t*4.16)+.085*bounce
    f.squash=m.compression
    f.widen=m.cheek
    f.dizzy,f.happy,f.pain,f.weary=dizzy,happy,pain,weary
    f.arc=happy and not double
    -- Both the normal camera and the finishing shoulder favor positive world Z.
    -- Keep the selected eye through the entire wink, even on a quick turn.
    local view=cos(u.facing or u.angle or 0)
    if not f.near or abs(view)>.09 then f.near=view<0 and -1 or 1 end
    if double and (mood=="proud" or (win and ((now-f.changed)%3.7)<.56)) then
        f.wink=f.wink or f.near
    else f.wink=nil end
    f.wobble=not Display.reduce and (mood=="cold" and .014*sin(27*t) or .012*sin(t*2.1)) or 0
    local phase=(t+.18*sin(t*1.13))%(nut and 4.3 or double and 3.84 or 3.38)
    -- Lead with the upper lid and let it open more slowly. A contact or
    -- charge always owns the eyes, even in the middle of a blink.
    local blink=clamp(1-abs(phase-.15)/(phase<.15 and .064 or .123))
    f.blink=not (dizzy or pain or happy or focus or alert or f.wink)
        and blink*blink*(3-2*blink) or 0
    if mood=="charge" and (m.intake or 0)>.55 then
        -- Squeeze the lids through peak pressure. Reopen with the forward snap.
        local shut=clamp((m.intake-.55)/.43)
        f.blink=.97*shut*shut*(3-2*shut)
    end
    f.gazeUp=(u.showPose and u.showPose.finale and .043 or 0)+f.wobble
    f.mood=mood
end
-- Reuse a small set of ovals on this actor. In particular a rapid volley
-- does not rebuild the eye and mouth models on each change of expression.
local function oval(f,name,cf,w,h,d,color)
    local i=f.used+1
    f.used=i
    local p=f.pool[i]
    local size=V(w,h,d)*scale
    if not p then
        p=f.sphere(f.root,name,size,color)
        f.pool[i]=p
    end
    p.Name,p.Size,p.Color,p.Transparency=name,size,color,0
    p.CFrame=f.head*cf
end
local function at(x,y,z) return C(x*scale,y*scale,z*scale) end
-- Match the authored cheek and then carry the anchor through the exact
-- compression used by the rendered head. The eye, lid and reflections
-- share one moving tangent frame, including when the shooter is hit.
local function cheekFrame(f,x,y,side,offset)
    local z=Shape.cheek(f.double,x,y)
    local yaw=math.atan((z-Shape.cheek(f.double,x+.012,y))/.012)
    local slope=math.atan((z-Shape.cheek(f.double,x,y+.012))*cos(yaw)/.012)
    local atRest=V(x,y,z*side)*scale
    local pos=f.center+(atRest-f.center)*f.stretch
    return C(pos)*A(0,side*yaw,0)*A(-side*slope,0,0)*at(0,0,side*offset)
end
local function shootFace(f,u,high)
    f.double=u.kind=="Double"
    f.stretch=u.body.Size/u.bodySize
    f.center=u.bodyBind
    f.socket=f.socket or {}
    local double=f.double
    -- Slide up the cheek when the bell points towards the camera. Use the
    -- animated head normal so crossing the centre never switches eye sockets.
    local front=max(0,f.head.RightVector.Z)^2
    f.lift=.082*front-.043*f.blink
    for _,s in ipairs(sides) do
        local x=(double and .50 or .47)-.053*s*f.gaze+.084*front
        local y=(double and 2.794 or 2.866)+f.gazeUp+f.lift
        local eye=cheekFrame(f,x,y,s,.014)*A(0,0,double and -.142 or -.068)
        f.socket[s]=eye
        if not (f.arc or f.wink==s or f.pain or f.dizzy) then
            local height=high*(double and .636 or .704)
            oval(f,"EyeRim",eye*at(0,.018,-.018*s),double and .624 or .613,height+.062,.247,
                u.candyWear and u.candyWear.edge or double and rgb(43,110,54) or rgb(86,148,43))
            if high>.48 then
                oval(f,"Iris",eye*at(-.025,-height*.268,.124*s)*A(0,0,-.11),
                    .244,.088*high,.039,u.candyWear and u.candyWear.lime or double and rgb(40,125,103) or rgb(87,132,42))
            end
        end
    end
end
local function eyes(f,u)
    local nut=u.kind=="Nut"
    local double=u.kind=="Double"
    local mouth=f.mood=="calm" or f.mood=="ready"
    local high=max(.05,f.height*(1-.94*f.blink))
    f.nutLids=nut and not (f.dizzy or f.arc) and (f.pain or high<.21)
    local gaze=f.gaze
    local squash=f.squash
    local sculpt=not nut and u.bodyBind and u.rig and u.rig.spine
    if sculpt then shootFace(f,u,high) end
    for _,o in ipairs(f.parts) do
        local p,mesh,base,n,side=o.part,o.mesh,o.base,o.name,o.side
        local closed=f.arc or f.wink==side
        local pupil=n=="Pupil" or n=="Glint"
        local brow=n=="Brow" or n=="BrowTip"
        local neutral=n=="Smile" or n=="Dimple" or n=="SmileCrease"
        local hidden=neutral and not mouth or pupil and (f.dizzy or high<.32)
            or n=="Freckle" and (f.happy or f.wink)
            or f.nutLids and (pupil or n=="Eye" or n=="Socket")
            or f.pain and not nut and (pupil or n=="Eye")
            or (closed or (not nut and f.dizzy)) and (pupil or n=="Eye" or n=="Socket")
        p.Transparency=hidden and 1 or 0
        if not hidden then
            local x,y,z=base.X,base.Y,base.Z
            local a,b,d=1,1,1
            local rot=base.Rotation
            local anchor=f.eyes[side] or base.Position
            local h=f.dizzy and 1 or high
            local socket
            if sculpt then
                local eye=f.socket[side]
                if n=="Glint" then
                    local main=p.Size.X>.10
                    local shine=(main and 1.16 or 1.10)+f.twinkle+.079*f.wide
                    socket=eye*at(main and -.065 or .086,(main and .117 or -.042)*h,(main and .144 or .154)*side)
                    a,b,d=shine,shine*min(h,1.16),shine*.78
                elseif n=="Eye" then
                    socket=eye
                    a,b,d=double and 1.366 or 1.332,h*(double and 1.342 or 1.306),1.04
                elseif brow then
                    local tip=n=="BrowTip"
                    local bx=.429-.017*f.focus
                    local by=3.105+.038*f.wide+.051*f.joy-.046*f.focus+(f.wink==side and .042 or 0)
                    socket=cheekFrame(f,bx,by+.54*f.lift,side,.029)*A(0,0,-.255-.245*f.focus)
                    if tip then
                        socket=socket*at(-.268,.025,-.018*side)*A(0,.18*side,.166)
                    end
                    a,b,d=tip and 1.06 or .99,tip and .71 or 1.04,tip and .69 or .70
                elseif n=="Freckle" then
                    socket=cheekFrame(f,x/scale,y/scale,side,.014)
                    a,b,d=1.35,1.19,.83
                end
            elseif nut then
                -- The kernel expands forward as the shell is flattened.
                x=x*(1+.53*squash)
                y=1.57+(y-1.57)*(1-squash)
                z=z*(1+.46*squash)
                if brow then
                    local tilt=f.focus
                    local outer=n=="BrowTip" and 1 or 0
                    y=y+.067*f.wide+.089*f.joy-.087*tilt+outer*.076*tilt
                    z=z-side*.035*tilt
                    x=x+.027*tilt-.028*f.wide
                    rot=A(-side*.44*tilt,0,0)*rot
                    a,b,d=1.21,outer==1 and 1.34 or 1.63,1.14
                elseif n=="Socket" or n=="Eye" then
                    a,b,d=1.02,h,1.035
                elseif pupil then
                    local glint=n=="Glint"
                    local sideShift=.089*gaze+.011*side
                    z=z+sideShift
                    x=x-.4*side*sideShift
                    y=1.57+(anchor.Y-1.57)*(1-squash)+(base.Y-anchor.Y)*h+.021*f.wide+f.gazeUp
                    local magnify=glint and 2.15+f.twinkle or 1.76+.14*f.wide
                    a,b,d=1.08,magnify*h,magnify
                end
                if u.bodyBind and (pupil or brow or n=="Socket" or n=="Eye") then
                    y=y+.082*(1-squash)
                    z=z+.062*side
                    x=x-.047
                elseif u.bodyBind and neutral and n~="SmileCrease" then
                    a,b,d=1.13,n=="Smile" and 1.64 or 1.13,1.12
                    x=x+.006
                end
            else
                local shift=gaze*(double and .054 or .073)
                x=x-.72*side*shift+.24*squash
                z=z+.71*shift+side*(.42*f.widen+.19*squash)
                y=y-.41*squash
                if brow then
                    local tilt=f.focus
                    y=y+.042-.068*tilt+.058*f.wide+.092*f.joy
                    if n=="BrowTip" then y=y+.085*tilt end
                    if f.wink==side then y=y+.069 end
                    rot=rot*A(0,0,-.26*tilt+(f.wink==side and .25 or 0))
                    b=1.08
                elseif n=="Freckle" then
                    a,b,d=1.12,1.09,1.12
                else
                    x=x+.011
                    y=y+f.gazeUp
                    z=z+side*.018
                    if n=="Glint" then
                        local gleam=1.13+f.twinkle+.084*f.wide
                        y=y+(base.Y-anchor.Y)*(h-1)
                        -- Seat the highlight in the eye even in profile.
                        a,b,d=gleam,gleam*min(h,1.16),gleam*.85
                        x=x+.004
                        z=z+side*.004
                    else
                        a,b,d=1.14,h*(double and 1.10 or 1.115),1.105
                    end
                end
            end
            p.CFrame=f.head*(socket or C(x,y,z)*rot)
            mesh.Scale=V(o.size.X*a,o.size.Y*b,o.size.Z*d)
        end
    end
end

local function shooterEye(f,side)
    if f.socket then return f.socket[side]*at(0,0,.067*side) end
    local o=f.eyes[side]
    local x,y,z=.676,2.827,.618*side
    if o then x,y,z=o.X/scale,o.Y/scale,o.Z/scale end
    return at(x+.059+.24*f.squash,y-.41*f.squash,z+side*(.076+.42*f.widen+.19*f.squash))*A(0,side*.80,0)
end
local function lids(f,nut,side,line)
    local center
    if nut then
        center=at(1.093+f.squash*.56,1.855-.24*f.squash,(.531+.21*f.squash)*side)*A(0,-side*.405,0)
    else
        center=shooterEye(f,side)
    end
    -- Three overlapping cushions read as a rounded crescent at court scale.
    for j=-1,1 do
        local closing=nut and f.nutLids
        local arch=closing and -1 or 1
        local y=(.059-.054*abs(j))*arch
        local localFrame=nut and at(-.013*abs(j),y,.149*j)*A(arch*.61*j,0,0)
            or at(.13*j,y,.012*side)*A(0,0,-.6*j)
        oval(f,closing and "SqueezeLid" or "JoyLid",center*localFrame,nut and .124 or .236,.096,nut and .281 or .113,nut and brown or line or ink)
    end
end
local function shooter(f,u)
    local pea=u.kind=="Pea"
    local line=u.candyWear and u.candyWear.ink or ink
    for _,side in ipairs(sides) do
        local closed=f.arc or f.wink==side
        if closed then lids(f,false,side,line)
        elseif f.pain then
            local center=shooterEye(f,side)
            for j=-1,1,2 do
                oval(f,"SqueezeLid",center*at(0,j*.064,0)*A(0,0,-j*.38),.429,.095,.126,line)
            end
        elseif f.dizzy then
            local atEye=shooterEye(f,side)
            for j=-1,1,2 do
                oval(f,"DazedEye",atEye*A(0,0,j*.83),.51,.09,.138,line)
            end
        elseif pea and (abs(f.focus)>.14 or f.weary) then
            local tilt=f.focus
            -- As the eyebrows lift, move inward with the curve of the forehead.
            local cf=at(.514+.04*tilt+.24*f.squash,3.106-.063*tilt-.68*f.squash,
                side*(.476+.03*tilt+.22*f.squash+.42*f.widen))
            if f.socket then
                cf=cheekFrame(f,.481,3.173+.58*f.lift-.074*tilt,side,.035)*A(0,-.78*side,0)
            end
            oval(f,"LeafBrow",cf*A(0,.78*side,-.45*tilt),.54,.126,.139,u.candyWear and u.candyWear.brow or green)
        end
        if f.happy or f.wink then
            local cf=at(.444,2.45-.32*f.squash,side*((pea and .939 or 1.008)+.23*f.squash))
            local cheek=f.socket and cheekFrame(f,.414,2.421,side,.016) or cf*A(0,side*.47,.18)
            oval(f,"PeachCheek",cheek,.374,.168,.104,blush)
        elseif (f.weary or f.mood=="shock") and side==f.near then
            local cf=at(.236,2.51-.29*f.squash,side*((pea and 1.079 or 1.14)+.21*f.squash))
            local dew=f.socket and cheekFrame(f,.324,2.53,side,.035) or cf
            oval(f,"DewTear",dew*A(0,0,-.23),.117,.225,.105,blue)
        end
    end
end
local function walnut(f,u,now)
    local mood=f.mood
    if u.bodyBind and not (f.arc or f.dizzy or f.height*(1-f.blink)<.39) then
        for _,item in ipairs(f.parts) do
            if item.name=="Pupil" and item.part.Transparency<.5 then
                local cf=f.head:ToObjectSpace(item.part.CFrame)
                oval(f,"HoneyIris",cf*at(.026,-.048,-.02),.035,.046,.091,rgb(145,78,33))
                oval(f,"PinLight",cf*at(.041,-.02,.04),.019,.028,.029,cream)
            end
        end
    end
    local x=1.2+.625*f.squash
    local y=1.273+.22*f.squash
    if mood=="grin" then
        -- A lopsided, closed smile for a block. Save the open laugh for victory.
        for j=-2,2 do
            local arc=.024*j*j+.017*j
            oval(f,"Smirk",at(x-.006*j*j,y+arc,.108*j)*A(-.39*j-.13,0,0),.1,.082,.19,brown)
        end
    elseif f.happy then
        oval(f,"Laugh",at(x,y,0),.101,.343,.516,brown)
        oval(f,"Tongue",at(x+.045,y-.071,0),.056,.147,.317,pink)
        for _,side in ipairs(sides) do
            oval(f,"SmileCorner",at(x-.017,y+.096,.215*side)*A(-side*.58,0,0),.086,.077,.208,brown)
        end
    elseif mood=="rush" or mood=="focus" or mood=="grit" then
        oval(f,"Gasp",at(x,y,0),.097,.219,.496,brown)
        oval(f,"Teeth",at(x+.039,y+.017,0),.059,.117,.381,cream)
    elseif mood=="shock" or mood=="surprise" or mood=="hurt" or mood=="land" then
        oval(f,"Gasp",at(x,y,0),.112,f.pain and .141 or .363,.321,brown)
    elseif mood=="alert" then
        oval(f,"Alert",at(x,y,0),.084,.077,.361,brown)
    elseif mood~="calm" then
        for _,side in ipairs(sides) do
            oval(f,"Expression",at(x,y,.114*side)*A(.36*side,0,0),.084,.079,.293,brown)
        end
    end
    for _,side in ipairs(sides) do
        if f.nutLids then
            lids(f,true,side)
        elseif f.arc then
            lids(f,true,side)
            oval(f,"PeachCheek",at(.967+f.squash*.51,1.503,.724*side)*A(0,-side*.61,0),.137,.172,.341,blush)
        elseif mood=="strain" and side==f.near then
            oval(f,"Sweat",at(.71,2.06,.95*side)*A(-.22*side,0,0),.16,.26,.16,blue)
        elseif mood=="grit" then
            oval(f,"Tear",at(1.115,1.51,.719*side)*A(.23*side,0,0),.13,.22,.153,blue)
            oval(f,"TearShine",at(1.16,1.564,.741*side),.054,.072,.067,cream)
        elseif f.dizzy then
            for j=1,13 do
                local a=j*.69+(Display.reduce and 0 or now*2.8)
                local r=.017*j
                local z=.45*side+cos(a)*r
                oval(f,"Spiral",at(1.247+.58*f.squash-(abs(z)-.45)*.42,1.76+sin(a)*r,z)*A(-a,0,0),
                    .052,.057,.058+.011*j,ink)
            end
        end
    end
    if f.dizzy and not Display.reduce then
        for i=1,3 do
            local a=now*4.2+i*2*pi/3
            local cf=at(.93*cos(a),3.035+.13*sin(a*2),.93*sin(a))*A(0,-a,0)
            for j=0,1 do oval(f,"DizzyStar",cf*A(j*pi/2,0,0),.11,.39,.11,rgb(255,220,65)) end
        end
    end
end

function Face.draw(u,head,now,stage,win,sphere)
    local f=u.face or bind(u)
    if u.kind=="Nut" and u.bodyBind and not u.bowling and not u.showPose then
        -- Bias the expression around the shell towards the high camera.
        -- Never steer the shell, shield arcs or roll axis with the face.
        local profile=math.cos(u.facing or 0)
        head=head*A(0,-.296*profile,0)
    end
    f.head,f.root,f.sphere,f.used=head,u.root,sphere,0
    expression(f,u,u.expressionInput or idle,now,stage,win)
    eyes(f,u)
    if u.kind=="Nut" then walnut(f,u,now) else shooter(f,u) end
    for i=f.used+1,f.visible do f.pool[i].Transparency=1 end
    f.visible=f.used
end
return Face
