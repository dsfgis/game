-- Run the real client event and drawing code with the offline court services.
return function(env,storage,effects,display,objects)
    env.math.clamp=function(n,a,b) return math.max(a,math.min(n,b)) end
    env.task.defer=function() end -- force the non-MeshPart path
    local get=storage.WaitForChild
    local C=get(storage,"Combat")
    local dragon=dofile("src/Dragon.luau")
    storage.WaitForChild=function(s,id)
        if id=="SpiralFX" then return assert(loadfile("src/SpiralFX.luau","t",env))() end
        if id=="SerpentFX" then return assert(loadfile("src/SerpentFX.luau","t",env))() end
        if id=="Dragon" then return dragon end
        if id=="Coconut" then return dofile("src/Coconut.luau") end
        return get(s,id)
    end
    local fx=assert(loadfile("src/GardenFX.luau","t",env))()
    local F,V=env.CFrame.new,env.Vector3.new
    local D=dragon(F,env.CFrame.Angles)
    local field={x=0,y=0,z=0,scale=C.studsPerUnit}
    local function pose(age,left,reduced)
        return D.pose(F(0,0,0),1,age,true,nil,0,0,0,0,reduced,{},left)
    end
    local load,thrust,rest=pose(20,.017),pose(.076),pose(.53)
    assert(load.head.X<-.25 and thrust.head.X>.39 and rest.head.X==0)
    assert(thrust.jaw.r[4]<rest.jaw.r[4]-.45 and pose(0).jaw.r[4]<rest.jaw.r[4]-.04)
    assert(pose(.076,nil,true).head.X<thrust.head.X*.35)
    local u={kind="Torch",life=1,phase=0,now=V(0,0,0),opposite=V(7,0,0),cast={pose=function()end},
        rig={weight=0},footprint={},bar={}}
    local b={kind="Torch",hp=330,vx=0,vy=0,nextShot=.12}
    local function due()
        effects.sample(u,b,0)
        effects.pose(u,F(0,0,0),1)
        return u.breathDue
    end
    assert(due())
    b.manual=true
    assert(not due())
    b.pressed=true
    assert(due())
    b.pending="Wyrm"
    assert(not due())
    b.pending,b.manual,b.pressed=nil,false,false
    u.opposite=V(200,0,0)
    assert(not due())
    local function cues(s,id)
        local n,pitch=0,nil
        for _,p in ipairs(objects) do
            if p.Parent==s.root and p.Name=="Cue_"..id then n=n+1 pitch=p.PlaybackSpeed end
        end
        return n,pitch
    end
    local peak=0
    local function draw(s,now)
        fx.draw(s,now,false)
        effects.draw(s,now)
        local n=s.seeds.n
        assert(n<s.seeds.cap)
        peak=math.max(peak,n)
        local seen={}
        for j=1,n do
            local p=s.seeds[j]
            assert(p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0 and p.Transparency>=0 and p.Transparency<=1)
            seen[p.Name]=(seen[p.Name] or 0)+1
        end
        return seen
    end
    local function world(b)
        local x,z=C.toWorld(field,b.x,b.y)
        return V(x,field.y,z)
    end
    local function stage(seat,quiet,miss)
        display.sparse,display.reduce=quiet,quiet
        local t=C.new({"Torch","Pea"},{0,math.pi})
        local a,z=t.balls[1],t.balls[2]
        a.x,z.x,a.y,z.y=54,112,80,miss and 133 or 80
        a.vx,a.vy,z.vx,z.vy=0,0,0,0
        a.nextShot,z.nextShot=.05,math.huge
        local src={kind="Torch",now=world(a),snapshot=a}
        src.torchHead=F(src.now+V(.35,2.35,0))
        src.torchFins=src.torchHead
        src.torchLips=src.now+V(1.92,2.04,.09)
        local dst={kind="Pea",now=world(z),snapshot=z}
        local s={actors={src,dst},field=field,seat=seat,root=env.Instance.new("Test"),garden=fx,shots={}}
        local function advance(n)
            for i=1,n do C.step(t,1/60) end
            local now=1+t.time
            s.received=now
            fx.sync(s,t)
            effects.receive(s,t.events,now,seat~=nil,t.time)
            return now,draw(s,now)
        end
        local now,seen=advance(9)
        assert(seen.FlameHeart and seen.FlameCurl and seen.BreathStream and seen.SolarCrest)
        assert(not src.torchConfirm and not s.punch and not dst.press and #s.bursts==0)
        assert(cues(s,"budTorch")== (seat and 1 or 0) and cues(s,"popTorch")==0)
        if miss then
            advance(27)
            assert(a.heat==0 and not src.torchConfirm and not dst.press and not s.punch)
            assert(s.seeds.n==0 and #s.bursts==0 and cues(s,"hit")==0)
            return
        end
        now,seen=advance(11)
        assert(a.heat==20 and z.hp==286 and src.torchConfirm==now and dst.flashAt==now)
        assert(dst.shellReaction.fire and seen.FlameHeart>=2 and seen.FlameCurl>=4)
        local _,lean=effects.feedback.shellPose(dst,now)
        local _,back=effects.feedback.shellPose(dst,now+.11)
        assert(lean>.1 and back<0 and not effects.feedback.shellPose(dst,now+.21))
        assert(#s.bursts==1 and s.bursts[1].label.Text=="龙息  −14" and s.bursts[1].label.Name=="FlareDamage")
        assert(not s.bursts[1].spray and (s.juiceLoad or 0)==0)
        if seat and not quiet then
            assert(s.punch and math.abs(s.punch.strength-.156)<.00001 and s.punch.wave)
        else assert(not s.punch) end
        assert(cues(s,"popTorch")== (seat and 1 or 0) and cues(s,"hit")==0)
        effects.receive(s,t.events,now+.015,seat~=nil,t.time)
        draw(s,now+.04)
        assert(cues(s,"hit")== (seat and 1 or 0) and #s.bursts==1)
        assert(src.torchConfirm==now and not (s.juiceLoad and s.juiceLoad>0))
        local press,punch=dst.press,s.punch
        local dot={id=s.latest+1,t=t.time,fx="Ember",kind="hit",seat=2,amount=3,dot=true,x=z.x,y=z.y,nx=1,ny=0}
        effects.receive(s,{dot},now+.052,seat~=nil,t.time)
        draw(s,now+.07)
        assert(press==dst.press and punch==s.punch and dst.hit==now and dst.lastImpactAt==now)
        assert(dst.burnBeat==now+.052 and src.torchConfirm==now and dst.flashAt==now)
        local hit,tick=s.bursts[1],s.bursts[2]
        assert(tick.label.TextSize==15 and hit.label.TextSize>=23)
        assert(tick.gui.StudsOffsetWorldSpace.Y<hit.gui.StudsOffsetWorldSpace.Y-.96)
        dst.kind="Nut"
        local block={id=dot.id+1,t=t.time,fx="Flare",kind="hit",seat=2,amount=C.roundHP(14*.75),blocked=true,face="front",guard=25,x=z.x,y=z.y,nx=1,ny=0}
        effects.receive(s,{block},now+.8,seat~=nil,t.time)
        draw(s,now+.846)
        assert(dst.guardPulse.blocked and math.abs(dst.press.release-now-.834)<.00001)
        if seat and not quiet then assert(s.punch.strength==.093) end
        assert(cues(s,"hit")== (seat and 1 or 0) and #s.bursts==1)
        assert(s.bursts[1].label.Text:find("正面减伤 25%",1,true))
        local stale={id=block.id+1,t=t.time-.55,fx="Flare",kind="hit",seat=2,amount=14,x=z.x,y=z.y,nx=1,ny=0}
        effects.receive(s,{stale},now+1.2,seat~=nil,t.time)
        assert(src.torchConfirm==now+.8 and cues(s,"popTorch")== (seat and 2 or 0))
        fx.sync(s,{time=4,balls={{kind="Torch",heat=0},{kind="Nut",aim=0}}})
        draw(s,now+2)
        draw(s,now+2.5)
        assert(#s.bursts==0 and #s.seeds.events==0 and s.seeds.n==0)
    end
    -- Check the live attack and the same-frame HUD over the fallback renderer.
    -- Contact and wall are close enough to share a single camera response.
    local function wall(seat,quiet)
        display.sparse,display.reduce=quiet,quiet
        local t=C.new({"Torch","Pea"},{0,math.pi})
        local a,z=t.balls[1],t.balls[2]
        a.x,z.x,a.y,z.y=112,215,80,80
        a.vx,a.vy,z.vx,z.vy=0,0,0,0
        a.nextShot,z.nextShot=math.huge,math.huge
        a.manual,a.wind,a.pending,a.heat=true,0,"Wyrm",100
        local src={kind="Torch",snapshot=a,now=world(a)}
        local dst={kind="Pea",snapshot=z,now=world(z)}
        local s={actors={src,dst},field=field,seat=seat,root=env.Instance.new("Test"),garden=fx,shots={}}
        local last=0
        local function advance(frame)
            for i=last+1,frame do C.step(t,1/60) end
            last=frame
            local now=1+t.time
            dst.now,s.received=world(z),now
            fx.sync(s,t)
            effects.receive(s,t.events,now,seat~=nil,t.time)
            effects.receive(s,t.events,now,seat~=nil,t.time)
            return draw(s,now)
        end
        advance(1)
        local flight=advance(16)
        assert(flight.SunDrake and flight.DrakeClawR and flight.ScorchCoal)
        advance(27)
        local kick=s.punch
        if seat and not quiet then assert(kick and kick.strength==.489) else assert(not kick) end
        local hit=advance(34)
        assert(not hit.SunDrake and hit.ScorchBed and hit.ScorchCoal and hit.FireMote)
        assert(s.punch==kick and cues(s,"clash")== (seat and 1 or 0))
        local labels={}
        for _,v in ipairs(s.bursts) do labels[v.label.Text]=true end
        assert(labels["火龙重击  −110"] and labels["火痕  −3"] and labels["撞墙爆燃  −12"])
        advance(39)
        assert(cues(s,"wallNut")== (seat and 1 or 0) and s.punch==kick)
        local ash=advance(167)
        assert(ash.ScorchBed and not ash.ScorchCoal and not ash.FlameCurl)
        assert(a.heat==0 and z.hp==166)
        advance(255)
        assert(#s.bursts==0 and #s.seeds.events==0 and s.seeds.n==0)
    end
    -- The optional-mesh fallback must also read as a single stream of fire.
    if C.serpent then
        local t=C.new({"Torch","Pea"},{0,math.pi})
        local a,z=t.balls[1],t.balls[2]
        a.manual,z.manual=true,true
        a.vx,a.vy,z.vx,z.vy=0,0,0,0
        local src={kind="Torch",now=world(a),snapshot=a}
        local dst={kind="Pea",now=world(z),snapshot=z}
        local scene={actors={src,dst},field=field,seat=1,root=env.Instance.new("Test"),garden=fx,shots={}}
        assert(C.special(t,1,0))
        for k=1,190 do C.step(t,1/60) end
        scene.received=t.time
        for _,quiet in ipairs({false,true}) do
            display.sparse,display.reduce=quiet,quiet
            fx.sync(scene,t)
            effects.receive(scene,{},t.time,true,t.time)
            local seen=draw(scene,t.time+.034)
            assert(seen.FlameStream and seen.FireWake and seen.HotStream and seen.FlameTongue)
            assert(not (seen.Eyes or seen.Pupil or seen.Muzzle or seen.Jaw or seen.LongFace or seen.Antler))
        end
        print("PASS V109 faceless flame stream in both primitive display modes")
    end
    stage(1,false,true)
    for _,seat in ipairs({1,2,false}) do
        for _,quiet in ipairs({false,true}) do
            stage(seat or nil,quiet,false)
            wall(seat or nil,quiet)
        end
    end
    print("PASS V96 offline timing, tap, miss, contact, delayed sound, guard, concurrent burn, duplicate events, flight, wall, damage labels, merged kick, ash, both seats, spectator, reduced motion, fallback and cleanup. Peak",peak)
end
