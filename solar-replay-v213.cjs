// Render the actual V213 physics, crown, flame, burst and colour sequences.
// Register the shot to the existing V210 Studio actor poses and camera capture.
// The skeleton, shot controls and timing are unchanged. No Studio pass is inferred.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const src=process.env.SOLAR_SRC||'src/'
const read=f=>fs.readFileSync(f.startsWith('src/')?src+f.slice(4):f,'utf8')
const out='work/FirePea213/', rows=[],head={},oldHealth=[],aud=[]
const rig=read('work/FirePea210/shipped/solar-route.log')
for(const row of rig.split(/\r?\n/)){
    if(/^SUN(SHAKE|TINT) /.test(row))rows.push(row)
    if(row.startsWith('SUNROOT '))oldHealth.push(+row.trim().split(/\s+/).pop())
    if(row.startsWith('SUNCUE ')){
        if(/ solar(Intake|Step|Ready|Sustain) /.test(row))rows.push(row)
        else aud.push(row.split(' ').slice(1,3).join(' '))
    }
    const m=row.match(/^SUNPOSE (\d+) (\w+) (.+)$/)
    if(!m)continue
    const [,id,key,v]=m,i=+id
    if((i>=1000&&i<2000||i>=6000)&&key.startsWith('Hearth'))continue
    rows.push(row)
    if(i>=1000&&i<2000&&/^SolarIce(Pod|Breathe|Breath|RoundFace|Full|Fill|Cheeks)/.test(key)){
        const a=v.trim().split(/[,\s]+/).map(Number)
        head[id]=[...[3,4,5].map((n,k)=>a[n]+.227*a[0]/2.338*a[6+3*k]),...a.slice(6,15)]
    }
}
assert.equal(Object.keys(head).length,366)
fs.mkdirSync(out+'tests',{recursive:true})
;(async()=>{
    const lua=await new LuaFactory().createEngine()
    try{
        const env={}
        for(const f of fs.readdirSync('src')) if(/\.luau?$/.test(f)&&fs.statSync('src/'+f).size<1000000)env['src/'+f]=read('src/'+f)
        lua.global.set('srcText',env)
        lua.global.set('headData',head)
        const init=read('solar-render-v205.spec.lua').split('local counts,beamNames')[0]
            .replace('if k=="XVector"','if k=="YVector" then return vec(a.r[2],a.r[5],a.r[8]) elseif k=="XVector"')
        const demo=read('studio-solar-v213.spec.luau')
        const block=demo.slice(demo.indexOf('        local s=C.startDuel'),demo.indexOf('            if frame%2==0 then'))
        const script=`function loadfile(f,mode,environment)
    return load(assert(srcText[f],f),f,mode,environment or _G)
end
function dofile(f)return assert(loadfile(f))()end
`+init+`
env.ColorSequenceKeypoint=signal
env.CFrame.fromMatrix=function(p,x,y,z)return basis(p,x,y,z or x:Cross(y))end
local results={}
local function log(...) results[#results+1]=table.concat({...}," ") end
local function xyz(v)return string.format("%.6f %.6f %.6f",v.X,v.Y,v.Z) end
local function col(v) return xyz(v*(1/255)) end
local function cf(f)return xyz(f.Position).." "..table.concat(f.r," ")end
local C=Combat
local function capture()
    local mode=1
    local Field={scale=C.studsPerUnit,y=0}
    local actor={now=vec(0,0,0)}
    local view={phase="fight",seat=1,field=Field,seeds={root={},light=false},actors={actor,{}}}
    local stamp,offset=0
    local function place(s,key,c,size,tone,a,block)
        a=a or 0
        if a>=1 or s.seeds.n>=535 then return end
        s.seeds.n=s.seeds.n+1
        assert(valid(c.Position) and valid(size) and valid(tone))
        log("SUNSHOT",1000+stamp,(block and "Block_" or "Ball_")..key,xyz(size),cf(c+(-offset)),col(tone),math.max(0,a))
    end
    local FX
    local function flush()
        assert((view.seeds.sunN or 0)<=46)
        for j=1,view.seeds.sunN or 0 do
            local q=view.seeds.sunLines[j]
            local beam=q.beam
            local start=q.p.CFrame.Position-offset
            local endAt=q.z.CFrame.Position-offset
            local c=beam.Color
            local alpha=beam.Transparency[1][2][2]
            local shade
            if #c==1 then
                c=c[1]
                assert(#c==4)
                shade=col(c[1][2]).." "..col(c[4][2]).." "..alpha.." "..col(c[2][2]).." "..col(c[3][2])
            else
                shade=col(c[1]).." "..col(c[2]).." "..alpha
            end
            log("SUNBEAM",1000+stamp,beam.Name,xyz(start),xyz(start+q.p.CFrame.XVector*beam.CurveSize0),
                xyz(endAt-q.z.CFrame.XVector*beam.CurveSize1),xyz(endAt),beam.Width0,beam.Width1,shade)
        end
        FX.finish(view.seeds)
    end
    local Audio={play=function(s,id,now,g,p,slot,seek)
        if slot and (slot:sub(1,5)=="solar" or slot=="heavy" or slot=="hit") then
            log("SUNCUE",stamp,id,g or 1,p or 1,slot,seek or 0)
        end
    end}
    Audio.flight=function(s,id,tick,g,p)log("SUNWIND",stamp,id,g,p)end
    FX=assert(loadfile("src/FirePeaFX.luau","t",env))()(C,Audio,{peak=1,trail=1},point,place)
    local Crown=assert(loadfile("src/FlameCrown.luau","t",env))()
    local Skin=dofile("src/GardenSkin.luau")
    local groups=Skin.build("FirePea",true)
    local r={groups={}}
    local order={}
    for _,g in ipairs(groups) do
        if g.joint:sub(1,5)=="solar" then
            local lo,hi={99,99,99},{-99,-99,-99}
            for _,p in ipairs(g.points) do
                for i=1,3 do lo[i]=math.min(lo[i],p[i]);hi[i]=math.max(hi[i],p[i]) end
            end
            local m,n=vec(table.unpack(lo)),vec(table.unpack(hi))
            table.insert(order,g.joint)
            r.groups[g.joint]={{cf=frame((m+n)*.5),p={Size=n-m},name=g.name}}
        end
    end
    local effects,marked={},{}
    local function shell(s,e,t,d)
        local it={e=e,at=t,life=d};effects[#effects+1]=it;return it
    end
`+block+`
            if frame%2==0 then
                stamp=frame
                local now=135+s.time
                offset=point(view,a.x,a.y,0)
                local other=point(view,b.x,b.y,0)
                actor.now=offset
                view.actors[2].now=other
                view.seeds.n=0
                local x=headData[tostring(1000+stamp)]
                local h=basis(offset+vec(x[1],x[2],x[3]),vec(x[4],x[7],x[10]),vec(x[5],x[8],x[11]),vec(x[6],x[9],x[12]))
                actor.solarHead=h
                actor.solarPort=h:PointToWorldSpace(vec(1.594,-.04,0))
                for _,e in ipairs(s.events) do
                    if e.fx=="FirePea" and not marked[e.id] then
                        marked[e.id]=true
                        FX.event(view,e,now,true,function()end,shell)
                    end
                end
                local joints={}
                local age=actor.fire and now-actor.fire or 20
                local charge=a.sunAt and 1 or a.fireSince and math.min(1,(s.time-a.fireSince)/C.firePea.hold[3]) or 0
                Crown.motion(r,joints,h,now,age,charge,a.fireSince or a.sunAt,a,1/30,false)
                actor.firePlume,actor.solarWicks=r.plume,r.wicks
                for _,k in ipairs(order) do
                    local part=r.groups[k][1]
                    log("SUNPOSE",1000+stamp,part.name,xyz(part.p.Size),cf(joints[k]*part.cf+(-offset)),part.p.Transparency or 0)
                end
                FX.draw(view,s,s.time,0,now)
                for i=#effects,1,-1 do
                    local item=effects[i]
                    if now-item.at<item.life then FX.burst(view,item,now-item.at) else table.remove(effects,i) end
                end
                log("SUNROOT",1000+stamp,xyz(other-offset),b.hp)
                flush()
            end
        end
        offset=vec(0,0,0)
        local show={a=vec(-100*C.studsPerUnit,0,0),b=offset,axis=vec(1,0,0),
            sunAt=1.24,sunMode={mode="pierce",rings=3},emberTongues={}}
        for i=1,6 do show.emberTongues[i]={Name="Hearth"..i,Transparency=1} end
        for frame=0,65 do
            stamp=3000+frame
            show.t=frame/30
            view.seeds.n=0
            FX.finale(view,show)
            log("PYRE",frame,show.t,math.min(1,math.max(0,(show.t-1.44)/.16)),1,0,0,view.seeds.sunN or 0)
            for _,p in ipairs(show.emberTongues) do
                if p.Transparency<.998 then log("SUNPOSE",6000+frame,p.Name,xyz(p.Size),cf(p.CFrame),p.Transparency) end
            end
            flush()
        end
end
capture()
return table.concat(results,"\\n")
`
        fs.writeFileSync(out+'tests/capture.lua',script)
        const text=await lua.doString(script)
        const captures=text.split('\n')
        const hp=captures.filter(r=>r.startsWith('SUNROOT ')).map(l=>+l.split(' ').pop())
        const timed=captures.filter(r=>r.startsWith('SUNCUE ')).map(l=>l.split(' ').slice(1,3).join(' '))
        console.log('Comparison frames',hp.length,'audio',timed.length,aud.length)
        assert.equal(hp.length,366)
        assert(hp.every((v,i)=>Math.abs(v-oldHealth[i])<.0001),'battle regression')
        assert.deepEqual(timed,aud)
        const log=rows.join('\n')+'\n'+text+'\n'
        const cues=[...log.matchAll(/^SUNCUE .*$/gm)].map(a=>a[0]).sort((a,b)=>+a.split(' ')[1]-b.split(' ')[1])
        fs.writeFileSync(out+'offline.log',log.replace(/^SUNCUE .*\n/gm,'')+cues.join('\n')+'\n')
        console.log('PASS offline route, unchanged damage and contact times, 366+66 frames, gradients:',captures.filter(l=>l.startsWith('SUNBEAM ')&&l.split(' ').length===30).length)
    }finally{lua.global.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
