-- Replay real packets in the offline court renderer, including the no-mesh path.
return function(env,storage,effects,display,objects)
    env.math.clamp=function(n,a,b) return math.max(a,math.min(n,b)) end
    env.task.defer=function() end
    local get=storage.WaitForChild
    local C=get(storage,"Combat")
    local coconut=dofile("src/Coconut.luau")
    local dragon=dofile("src/Dragon.luau")
    storage.WaitForChild=function(s,id)
        if id=="SpiralFX" then return assert(loadfile("src/SpiralFX.luau","t",env))() end
        if id=="SerpentFX" then return assert(loadfile("src/SerpentFX.luau","t",env))() end
        if id=="Coconut" then return coconut end
        if id=="Dragon" then return dragon end
        return get(s,id)
    end
    local fx=assert(loadfile("src/GardenFX.luau","t",env))()
    local field={x=0,y=0,z=0,scale=C.studsPerUnit}
    local function new(seat)
        return {actors={{kind="Husk"},{kind="Pea"}},field=field,seat=seat,root=env.Instance.new("Test"),
            garden=fx,shots={},received=1}
    end
    local function cues(s,id)
        local n=0
        for _,p in ipairs(objects) do
            if p.Parent==s.root and p.Name=="Cue_"..id then n=n+1 end
        end
        return n
    end
    local battle=C.new({"Husk","Pea"},{0,math.pi})
    local a,z=battle.balls[1],battle.balls[2]
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
    a.x,z.x,a.nextShot,z.nextShot=61,215,.05,math.huge
    for i=1,57 do C.step(battle,1/60) end
    local wire=battle.rindWire
    C.step(battle,1/60)
    local pair={}
    for _,e in ipairs(battle.events) do
        if e.fx=="Shard" then pair[#pair+1]=e end
    end
    assert(#pair==2 and pair[1].t==pair[2].t)
    for _,seat in ipairs({1,2,false}) do
        for _,quiet in ipairs({false,true}) do
            display.sparse,display.reduce=quiet,quiet
            local s=new(seat or nil)
            fx.sync(s,{balls=battle.balls,time=battle.time-1/60,rindWire=wire})
            fx.draw(s,1,false)
            local n=0
            for _,item in pairs(s.seeds.rinds) do
                assert(item.band and item.shell.Anchored and not item.shell.CanCollide)
                n=n+1
            end
            assert(n==5)
            fx.sync(s,{balls=battle.balls,time=battle.time,rindWire=battle.rindWire})
            effects.receive(s,pair,1,not not seat,battle.time)
            effects.receive(s,pair,1,not not seat,battle.time)
            effects.draw(s,1.04)
            fx.draw(s,1.04,false)
            local live=0
            for _,b in ipairs(s.bursts) do
                if b.gui.Enabled then
                    live=live+1
                    assert(b.label.Name=="ShardDamage" and b.label.Text=="碎片 ×2  −16")
                end
            end
            assert(live==1 and #s.bursts==2)
            assert(cues(s,"crack")== (seat and 1 or 0) and cues(s,"hit")== (seat and 1 or 0))
            if seat and not quiet then
                assert(s.shardPulse and s.shardPulse.strength>=.136 and s.shardPulse.strength<=.19)
            else assert(not s.shardPulse) end
            local bits=0
            local px,pz=C.toWorld(field,pair[1].x,pair[1].y)
            for i=1,s.seeds.n do
                local piece=s.seeds[i]
                if piece.Name=="Pith" or piece.Name=="CoconutMilk" then bits=bits+1 end
                if quiet then assert(piece.Name~="RindEcho" and piece.Name~="Aura") end
                if piece.Name=="Pith" then
                    local any=false
                    for _,e in ipairs(pair) do
                        if (piece.CFrame.X-px)*e.nx+(piece.CFrame.Z-pz)*e.ny < -.95 then any=true end
                    end
                    assert(any,"shell is hidden in target")
                end
            end
            assert(bits==(quiet and 8 or 13))
            fx.sync(s,{balls=battle.balls,time=3,rindWire=battle.rindWire})
            fx.draw(s,2,false)
            effects.draw(s,2)
            local pins=0
            for _,item in pairs(s.seeds.rinds) do
                assert(item.fixed)
                pins=pins+1
            end
            assert(pins==3 and #s.bursts==0 and #s.seeds.events==0 and s.seeds.n==0)
            fx.sync(s,{balls=battle.balls,time=4,rindWire=""})
            assert(not next(s.seeds.rinds))
            -- A later, low wall trap has its own cue and a fresh single label.
            local e={fx="Shard",kind="hit",id=pair[2].id+10,t=4,x=112,y=C.radius,
                nx=0,ny=1,pinned=true,banks=2,seat=2,amount=8}
            effects.receive(s,{e},4,not not seat,4)
            effects.draw(s,4.035)
            fx.draw(s,4.035,false)
            assert(#s.bursts==1 and s.bursts[1].label.Text=="钉壳  −8")
            if seat and not quiet then assert(s.shardPulse.strength==.134) end
            assert(cues(s,"crack")== (seat and 2 or 0) and cues(s,"hit")== (seat and 2 or 0))
            for i=1,s.seeds.n do
                local p=s.seeds[i]
                if p.Name=="Pith" then assert(p.CFrame.Z<(-C.height*.5)*field.scale+.25) end
            end
            effects.draw(s,4.6)
            fx.draw(s,4.6,false)
            assert(#s.bursts==0 and #s.seeds.events==0 and s.seeds.n==0)
        end
    end
    print("PASS V94 offline, both seats and observer, 5 moving shards, two confirmed hits, single 16 caption, one snap and one low layer, camera limit, quiet mode, pins and cleanup")
end
