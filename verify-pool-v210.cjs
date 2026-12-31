// Stress the live effect pool with a full crown, three rings and a travelling comet.
// Stub only the engine transforms, just as in the two-caster rendering test.
const fs=require('node:fs')
const prefix=fs.readFileSync('solar-render-v205.spec.lua','utf8').split('local function check(s)')[0]
const rig=fs.readFileSync('solar-stress-v198.spec.lua','utf8').split('local a=rig()')[0]
const file='work/FirePea210/tests/solar-pool.lua'
fs.mkdirSync('work/FirePea210/tests',{recursive:true})
fs.writeFileSync(file,prefix+rig+`
for _,thin in ipairs({false,true}) do
    local cap=thin and 16 or 46
    local s={field={scale=Combat.studsPerUnit,y=0},actors={{},{}},seeds={light=thin,root={}},phase="fight"}
    local base=frame(5,2.62,9)
    local crownRig=rig()
    s.actors[1]={solarHead=base,solarPort=base.Position,now=base.Position}
    s.actors[2]={now=frame(29,2.62,9).Position}
    local path=Combat.flarePath(30,80,1.22,3,false)
    local shot={k="FirePea",owner=1,stage=3,path=path,leg=4,id=11,along=17}
    local v={balls={{kind="FirePea"},{kind="Pea",sunRings=3,sunEnd=9}},buds={shot}}
    local total,capped,both,gold,wide=0,0,0,0,0
    for leg=2,4 do
        shot.leg=leg
        for i=1,24 do
            local t=3+i/30
            -- Exercise the fully opened tail on each leg, using the same
            -- elapsed-time field as live shots after the compression.
            local l=path[leg]
            shot.legTime=l.window*.47+i*.005
            shot.along=Combat.flareDistance(l,shot.legTime)
            s.actors[1].solarWicks=fire(crownRig,base,t,1,1/30)
            FX.draw(s,v,t,1/30,t)
            local n=s.seeds.sunN
            local keys={}
            for j=1,n do
                local beam=s.seeds.sunLines[j].beam
                assert(beam.Enabled and beam.Width0>0 and beam.Width1>0)
                keys[beam.Name]=(keys[beam.Name] or 0)+1
            end
            assert(n<=cap and keys.EmberSpear and keys.SunRibbon)
            total=total+1
            if keys.Afterburn then gold=gold+1 end
            if n==cap then capped=capped+1 end
            if keys.LaunchVein and keys.WakeShard then both=both+1 end
            if s.seeds.sunDetail then wide=wide+1 end
            FX.finish(s.seeds)
            assert(not s.seeds.sunDetail and not s.seeds.WakeShard and not s.seeds.LaunchVein)
            for k=n+1,#s.seeds.sunLines do assert(not s.seeds.sunLines[k].beam.Enabled) end
        end
    end
    FX.finish(s.seeds) -- no draw calls on the next frame
    for _,q in ipairs(s.seeds.sunLines) do assert(not q.beam.Enabled) end
    print("Pool",cap,"frames",total,"full",capped,"gold",gold,"glint pair",both,"reassigned",wide)
    assert(capped>0 and gold>total*.9)
    if thin then assert(wide==0) else assert(wide>0 and both>total*.75) end
end
print("PASS full crown, three rings, third-stage core, moving seams, effect limits and cleanup")
`)
