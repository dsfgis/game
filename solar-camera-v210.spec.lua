do
    -- Exercise the same event routing, channel gate, camera sum and preference reset as the client.
    local function extract(file,a,b)
        local s=source[file]
        return s:sub(assert(s:find(a,1,true)),assert(s:find(b,1,true))-1)
    end
    local feedback=dofile("src/ImpactFeedback.luau")
    env.Feedback,env.Effects,env.Display=feedback,{feedback=feedback},Display
    local pulse=assert(load(extract("PlantEffects","local function pulseCamera(","-- Defer the presentation").."return pulseCamera","pulse","t",env))()
    local sample=assert(load(extract("CourtView","local function cameraKick(","-- Fit the outer edge").."return shakeOffset","offset","t",env))()
    local s={seat=1,actors={{solarPort=vec(0,0,0)},{}},field={scale=.2}}
    local function cue(kind,time,n)
        local hit=kind=="hit"
        local e={kind=kind,seat=hit and 2 or 1,fx="FirePea",stage=3,banks=n,nx=1,ny=0,inX=-1,inY=0,
            x=0,y=0,direct=hit,contact=hit and "pierce" or nil,duration=.24}
        FX.event(s,e,time,false,pulse,function()return{}end)
        return e
    end
    feedback.configure(s,1,0)
    for _,fps in ipairs({30,60,120}) do
        local worst=1
        for i=0,16 do
            cue("bank",0,1)
            local peak=0
            for k=0,fps do
                local v=sample(s,(k+i/16)/fps)
                if v then peak=math.max(peak,v.X) end
            end
            worst=math.min(worst,peak/.125)
        end
        print("PASS rail peak",fps,worst)
        assert(worst>.82)
    end
    cue("bloom",0,0);cue("bank",.014,1)
    local e=cue("hit",.028,3)
    assert(s.solarShotPulse and s.solarRailPulse and s.solarHitPulse)
    assert(sample(s,.029).Magnitude>0)
    -- Contact, interval, delayed pressure. The next blast wins over
    -- a preceding camera channel even when both events land together.
    for n,d in ipairs({.118,.145,.172}) do
        cue("bank",.5,n)
        assert(math.abs(s.solarRailPulse.duration-d)<1e-6)
        assert(sample(s,.5+.031).X>.075)
        assert(sample(s,.5+({.045,.065,.085})[n]+.03).X<-.102)
        for _,fps in ipairs({30,60,120}) do
            for phase=0,15 do
                cue("bank",.5,n)
                local hi,lo=0,0
                for f=0,math.ceil(d*fps) do
                    local v=sample(s,.5+(f+phase/16)/fps)
                    if v then hi,lo=math.max(hi,v.X),math.min(lo,v.X) end
                end
                assert(hi>.088 and lo<-.068,"missing rail pulse "..n.." at "..fps.." phase "..phase.." "..lo)
            end
        end
        assert(not sample(s,.501+d))
    end
    cue("hit",1,3)
    local fast=sample(s,1).X
    local dip=sample(s,1.044)
    local late=sample(s,1.098).X
    assert(fast>.345 and (not dip or dip.Magnitude<.06) and late<fast*.65 and late>fast*.44)
    assert(not sample(s,1.252))
    print("PASS 118/145/172ms both signs at 30/60/120 Hz, initial contact, valley and lower pressure tail",fast,late)
    feedback.reward(s,e,.028)
    assert(s.reward and s.reward.accent)
    cue("bank",.03,3)
    assert(sample(s,.093).Magnitude<=.520001)
    feedback.configure(s,0,0)
    assert(not sample(s,.031))
    feedback.configure(s,.5,0)
    Display.reduce=true;cue("bank",.2,1);assert(not sample(s,.21))
    Display.reduce=false;s.seat=nil;cue("hit",.3,3);assert(not sample(s,.31))
    s.seat=2;cue("hit",.4,3);assert(sample(s,.42).Magnitude>0 and not sample(s,.71))
    print("PASS separated near-wall shots, observer, victim, cap, reduced motion and camera off")

    -- Check that the old segment persists briefly at an L turn. No cross-court chord.
    local pts={}
    local function mark(_,key,cf,size,_,a)
        if key=="Plasma" and size.X==size.Z then
            pts[#pts+1]=cf.Position
        end
    end
    local fx=assert(loadfile("src/FirePeaFX.luau","t",env))()(Combat,Audio,Display,point,mark)
    for _,low in ipairs({false,true}) do
        local life=low and .30 or .48
        local scene={seeds={light=low},field={scale=.1333,y=0},actors={{},{}}}
        local v={balls={{},{}},buds={}}
        scene.solarTraces={[1]={at=1,id=314,leg=2,dist=24,path={
            {x=12,y=14,dx=1,dy=0,d=48,speed=250},{x=60,y=14,dx=0,dy=1,d=69,speed=275}}}}
        pts={}
        fx.draw(scene,v,1,0,1.016)
        local before,after=0,0
        for _,p in ipairs(pts) do
            local x,z=p.X/.1333,p.Z/.1333
            if math.abs(x-60)<.54 and z>14 and z<39 then after=after+1
            elseif math.abs(z-14)<.54 and x>=12 and x<=60 then before=before+1
            else error("chord between segments") end
        end
        assert(before>0 and after>0)
        pts={}
        fx.draw(scene,v,2,0,1+life+.001)
        assert(#pts==0 and not next(scene.solarTraces))
        print("PASS corner embers and cleanup",low,before,after)
    end
    -- Replay events on the same audio slot within a frame using the live audio code.
    local tape={Audio={},solarBank={},bank={},solarAliases={},levels={},sweet={},ace={},impactBank={},drillBank={},
        TweenInfo={new=function()return {}end}}
    setmetatable(tape,{__index=_G})
    local playCount=0
    tape.game={GetService=function()return {AddItem=function()end,Create=function(_,s)
        return {Play=function()s.faded=true end} end} end}
    for i=1,3 do
        local key="sunBank"..i
        tape.levels[key],tape.solarBank[key]=1,"wall"
        tape.bank[key]={sound={TimeLength=.2,Clone=function()
            return {Play=function()playCount=playCount+1 end} end}}
    end
    local play=assert(load(extract("CourtAudio","function Audio.play(","-- Each cannon").."return Audio.play","audio","t",tape))()
    local scene={root={}}
    local function bounce(n,at) return play(scene,"sunBank"..n,at,.5,1,"solarPing") end
    local first=bounce(1,0)
    assert(not bounce(1,.001))
    local second=bounce(2,.01)
    local last=bounce(3,.01)
    assert(playCount==3 and first.faded and second.faded and not last.faded)
    assert(playCount==3 and first.faded and second.faded and not last.faded)
    tape.solarBank.sunHit3,tape.levels.sunHit3,tape.bank.sunHit3="clash",1,tape.bank.sunBank3
    local impact=play(scene,"sunHit3",.028,.81,1,"solarImpact")
    assert(impact and last.faded and not scene.solarPingSound and scene.solarDirectUntil>.1)
    print("PASS prior rail tail ducked for heavy impact")

end

-- Hit, next corner or terminal cinder must cancel the right launch, even if
-- a complete substep sweep is delivered in a single render snapshot.
do
    local A={}
    local scene={seat=1,seeds={events={}},actors={{solarPort=vec(0,0,0)},{}},field={scale=.2}}
    function A.play(_,name,now,gain,rate,key,offset)
        if name:match("^sunSpring") then return {name=name,at=now,offset=offset,rate=rate} end
    end
    function A.endSpring(cue,t,delay)cue.canceled=t<=delay and "stop" or "fade" end
    local fx=assert(loadfile("src/FirePeaFX.luau","t",env))()(Combat,A,Display,point,function()end)
    local function cue(kind,num,n,d,now)
        local e={kind=kind,fx="FirePea",id=1,flareId=num,window=d,legSpan=d,seat=kind=="hit" and 2 or 1,
            nx=1,ny=0,inX=-1,inY=0,stage=3,banks=n,direct=kind=="hit",duration=.24,x=0,y=0}
        local item={e=e,at=now}
        fx.event(scene,e,now,true,function()end,function()
            table.insert(scene.seeds.events,item)
            return item
        end)
        return item
    end
    for n,full in ipairs({.180,.260,.340}) do
        for _,ms in ipairs({0,3,9,16,27,40,72,96,128,156,180,260,340}) do
            scene.seeds.events={}
            local d=math.min(ms*.001,full)
            local x=cue("bank",7,n,d,1)
            assert(math.abs(x.delay-d*.25)<1e-6)
            if d*.75>.004 then
                assert(x.spring.name=="sunSpring"..n and x.spring.rate==1)
                assert(math.abs(full*.25-x.spring.offset-d*.25)<1e-6)
            else assert(not x.spring) end
            local other=cue("bank",8,n,full,1)
            cue("hit",7,n,d,1)
            assert(x.capped and not other.capped and (not x.spring or x.spring.canceled=="stop"))
            cue("cinder",8,n,d,1+full*.25+.023)
            assert(other.capped and other.spring.canceled=="fade")
        end
    end
    local last=cue("bank",11,1,.096,2)
    local next=cue("bank",11,2,.128,2)
    assert(last.spring.canceled=="stop" and not next.capped)
    print("PASS 39 scaled window checks, overlapping IDs, same-frame hit, cinder and adjacent banks")
end

-- Feedback tests use the same dispatch used for real wall + body contacts.
do
    local order,voices={},{}
    local A={}
    function A.play(_,id,now,gain,pitch,slot)
        order[#order+1]=id
        voices[id]={gain=gain,pitch=pitch,slot=slot}
    end
    local fx=assert(loadfile("src/FirePeaFX.luau","t",env))()(Combat,A,Display,point,function()end)
    local state={seat=1,seeds={events={}},actors={{solarPort=vec(0,0,0)},{}},field={scale=.2}}
    local function hear(expected,kind,params,seat)
        state.seat=seat
        order={}
        local e={kind=kind,fx="FirePea",id=14,flareId=6,seat=kind=="hit" and 2 or 1,direct=kind=="hit",
            nx=1,ny=0,stage=3,banks=3,duration=.24,x=0,y=0,touchX=0,touchY=0}
        for key,value in pairs(params) do e[key]=value end
        fx.event(state,e,1,true,function()end,function()return {} end)
        assert(table.concat(order,",")==expected,expected.." / "..table.concat(order,","))
    end
    hear("sunGraze","hit",{direct=false,contact="graze"},1)
    local slot=voices.sunGraze.slot
    hear("sunHit3,sunBreach","hit",{contact="pierce"},1)
    assert(voices.sunHit3.slot~=slot)
    local gain=voices.sunHit3.gain
    hear("sunHit3,sunBreach","hit",{contact="pierce"},2)
    assert(voices.sunHit3.gain<gain)
    hear("sunGuard","hit",{blocked=true},1)
    hear("sunGuard","hit",{aegis=true},2)
    hear("sunGraze","hit",{direct=false,contact="wall"},1)
    hear("sunHit1","hit",{banks=0,stage=1},1)
    hear("sunHit2","hit",{banks=1,stage=2},1)
    hear("sunSeal","hit",{solar=true,rings=3},1)
    hear("","hit",{},nil)
    hear("sunFire1","bloom",{stage=1,banks=0},1)
    local p=voices.sunFire1.pitch
    hear("sunFire1","bloom",{stage=1,banks=0,flareId=7},1)
    assert(p~=voices.sunFire1.pitch and math.abs(p-1)<=.0151 and math.abs(voices.sunFire1.pitch-1)<=.0151)

    -- V210. A full charge without a rail or a mark must still deliver its
    -- second pressure front. The hit response must stay below a three-bank breach.
    hear("sunHit3,sunBreach","hit",{stage=3,banks=0,contact="body"},1)
    local body=voices.sunBreach.gain
    local tilt=state.actors[2].solarJolt.gain
    assert(tilt>.55 and tilt<.80 and body>.27 and body<.36)
    hear("sunHit3,sunBreach","hit",{stage=3,banks=0,contact="body"},2)
    assert(voices.sunBreach.gain<body and voices.sunBreach.slot=="solarIncoming")
    hear("sunHit3,sunBreach","hit",{stage=3,banks=1,contact="body"},1)
    assert(voices.sunBreach.gain>body)
    hear("sunHit3,sunBreach","hit",{stage=3,banks=3,contact="pierce"},1)
    assert(voices.sunBreach.gain>body and state.actors[2].solarJolt.gain>tilt)
    state.actors[2].solarJolt=nil
    hear("sunGuard","hit",{stage=3,banks=0,contact="body",blocked=true},1)
    assert(not state.actors[2].solarJolt)
    hear("sunGraze","hit",{stage=3,banks=0,contact="graze",direct=false},1)
    assert(not state.actors[2].solarJolt)
    print("PASS charged straight / banked / pierced / block and miss separation",body,tilt)
    print("PASS direct, defended, glancing, rings, seat, spectator, slot isolation and variation")
end
