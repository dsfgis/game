// Offline renderer for a deterministic 60 Hz stress pass. Uses the recorded
// Studio rig for registration and plays the actual V198 crown, simulation
// and FX. Does not need Studio, cloud assets, or a live place.
const fs=require('node:fs'),path=require('node:path')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const read=f=>fs.readFileSync(f,'utf8')
const out='work/FirePea198/'
const rows=[],poses={},sample={}
for (const line of read('work/FirePea189/solar.log').split(/\r?\n/)){
    const m=line.match(/^SUN(POSE|SHOT) (\d+) (\w+) (.+)$/)
    if(!m)continue
    const [,kind,id,name,v]=m,i=+id
    if(i>=2000){ rows.push(line);continue }
    if(kind!=='POSE')continue
    const a=v.trim().split(/[,\s]+/).map(Number)
    if(i===0)sample[name]=a
    if(i>=1000)(poses[id]??={})[name]=a
}
const calibration={}
for(const line of read('work/FirePea190/solar.log').split(/\r?\n/)){
    const m=line.match(/^SUNPOSE ([0-4]) (\w+) (.+)$/)
    if(!m)continue
    rows.push(line)
    if(m[1]==='0')calibration[m[2]]=m[3].trim().split(/[,\s]+/).map(Number)
}
const local=(a,p)=>[0,1,2].map(i=>p.reduce((s,v,j)=>s+v*a[6+i+j*3],0))
const world=(a,p)=>[0,1,2].map(i=>p.reduce((s,v,j)=>s+v*a[6+3*i+j],0))
const head={}
for(const [id,group] of Object.entries(poses)){
    const index=+id
    for(const [key,a] of Object.entries(group)){
        if(key.startsWith('Hearth'))continue
        if(key.startsWith('SolarFrostLea')){
            const old=sample[key],fresh=calibration[key]
            const d=world(a,local(old,[3,4,5].map(i=>fresh[i]-old[i])))
            for(let i=0;i<3;i++){ a[i]=fresh[i];a[3+i]+=d[i] }
        }
        if(/^SolarIce(Pod|Breathe|Breath|RoundFace|Full|Fill|Cheeks)$/.test(key)){
            const d=world(a,[.227*a[0]/2.338,0,0])
            head[id]=[...[3,4,5].map((n,i)=>a[n]+d[i]),...a.slice(6,15)]
        }
        rows.push('SUNPOSE '+index+' '+key+' '+a.join(' '))
    }
    if(!head[id])throw Error('Head basis: '+index)
}
;(async()=>{
    const lua=await new LuaFactory().createEngine()
    try{
        const env={}
        for(const f of fs.readdirSync('src')) if(/\.luau?$/.test(f)&&fs.statSync('src/'+f).size<1000000)env['src/'+f]=read('src/'+f)
        lua.global.set('srcText',env)
        lua.global.set('headData',head)
        const init=read('solar-render-v198.spec.lua').split('local counts,beamNames')[0]
        const demo=read('studio-solar-v198.spec.luau')
        const block=demo.slice(demo.indexOf('        local s=C.startDuel'),demo.indexOf('            if frame%2==0 then'))
        const script=`function loadfile(f,mode,environment)
    return load(assert(srcText[f],f),f,mode,environment or _G)
end
function dofile(f)return assert(loadfile(f))()end
`+init+`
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
    local Audio={play=function(s,id,now,g,p,slot) log("SUNCUE",stamp,id,g,p,slot) end}
    Audio.flight=function(s,id,tick,g,p)log("SUNWIND",stamp,id,g,p)end
    local FX=assert(loadfile("src/FirePeaFX.luau","t",env))()(C,Audio,{peak=1,trail=1},point,place)
    local Crown=assert(loadfile("src/FlameCrown.luau","t",env))()
    local Skin=dofile("src/GardenSkin.luau")
    local groups=Skin.build("FirePea",true)
    local r={groups={}}
    for _,g in ipairs(groups) do
        if g.joint:sub(1,5)=="solar" then
            local lo,hi={99,99,99},{-99,-99,-99}
            for _,p in ipairs(g.points) do
                for i=1,3 do lo[i]=math.min(lo[i],p[i]);hi[i]=math.max(hi[i],p[i]) end
            end
            local m,n=vec(table.unpack(lo)),vec(table.unpack(hi))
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
                local charge=a.sunAt and 1 or a.fireSince and math.min(1,(s.time-a.fireSince)/1.2) or 0
                Crown.motion(r,joints,h,now,age,charge,a.fireSince,a,1/30,false)
                actor.firePlume,actor.solarWicks=r.plume,r.wicks
                for k,group in pairs(r.groups) do
                    local part=group[1]
                    log("SUNPOSE",1000+stamp,part.name,xyz(part.p.Size),cf(joints[k]*part.cf+(-offset)),part.p.Transparency or 0)
                end
                FX.draw(view,s,s.time,0,now)
                for i=#effects,1,-1 do
                    local item=effects[i]
                    if now-item.at<item.life then FX.burst(view,item,now-item.at) else table.remove(effects,i) end
                end
                for j=1,view.seeds.sunN or 0 do
                    local q=view.seeds.sunLines[j]
                    local beam=q.beam
                    local start=q.p.CFrame.Position-offset
                    local endAt=q.z.CFrame.Position-offset
                    log("SUNBEAM",1000+stamp,beam.Name,xyz(start),xyz(start+q.p.CFrame.XVector*beam.CurveSize0),
                        xyz(endAt-q.z.CFrame.XVector*beam.CurveSize1),xyz(endAt),beam.Width0,beam.Width1,
                        col(beam.Color[1]),col(beam.Color[2]),beam.Transparency[1][2][2])
                end
                log("SUNROOT",1000+stamp,xyz(other-offset),b.hp)
                FX.finish(view.seeds)
            end
        end
        assert(a.contacts==7 and math.abs(b.hp-664.8)<.001)
end
capture()
return table.concat(results,"\\n")
`
        fs.writeFileSync(out+'tests/capture.lua',script)
        const text=await lua.doString(script)
        fs.writeFileSync(out+'offline.log',rows.join('\n')+'\n'+text+'\n')
        console.log('Captured 328 frames',text.length)
    }finally{lua.global.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
