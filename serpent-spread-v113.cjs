// Exercise the packaged client on corner marks and missed snapshots,
// using the renderer tests' math shim. No desktop session required.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const get=require('./models-v88.cjs').placeSource(113)
const defs=['Combat','Harvest','EmberSerpent','SerpentFX','GardenSkin'].map(m=>'["src/'+m+'.luau"]=[====['+get(m)+']====]').join(',')
const types=fs.readFileSync('court-view.spec.lua','utf8').split('local objects,plays=')[0]
;(async()=>{
 const vm=await new LuaFactory().createEngine()
 try{
 await vm.doString('local defs={'+defs+'}\nfunction dofile(k) return assert(load(assert(defs[k]),k))() end\n'+types+`
    Vector3,Color3,CFrame={new=vec},{fromRGB=vec},{new=frame,Angles=angles}
    math.clamp=function(n,l,h) return math.min(h,math.max(l,n)) end
    local C=Combat
    local checked=0
    for _,b in ipairs(dofile("src/GardenSkin.luau").serpentFX()) do
        if b.name=="SerpentRim" or b.name=="SerpentWave" then
            local edges={}
            for _,v in ipairs(b.points) do
                assert(math.abs(v[1])+math.abs(v[2])+math.abs(v[3])<4)
                assert(math.abs(v[5]^2+v[6]^2+v[7]^2-1)<1e-5)
            end
            for _,f in ipairs(b.faces) do
                for i=1,3 do
                    local a,h=f[i],f[i%3+1]
                    assert(a~=h and b.points[a] and b.points[h])
                    local k=math.min(a,h)*#b.points+math.max(a,h)
                    edges[k]=(edges[k] or 0)+1
                end
            end
            assert(#b.faces>0)
            for _,n in pairs(edges) do assert(n==2,b.name.." open seam") end
            print("PASS",b.name,#b.points,#b.faces)
            checked=checked+1
        end
    end
    assert(checked==2)
    local field={x=335,y=7,z=284,scale=C.studsPerUnit}
    local function point(s,x,y,h)
        local u,v=C.toWorld(s.field,x,y)
        return vec(u,s.field.y+h,v)
    end
    local function dot(s,name,cf,size,c,fade)
        local p=s.seeds
        assert(fade>=0 and fade<=1.000001,name.." bad fade "..fade)
        assert(cf.Position.Magnitude<1000 and size.X>0 and size.Y>0 and size.Z>0,name)
        if name=="DragonCrater" or name=="PitHeart" then
            local center=p.emberEvents[1].route.strike
            assert(size.X==size.Z and math.abs(cf.Position.X-center.X)<1e-5 and math.abs(cf.Position.Z-center.Z)<1e-5,name)
        end
        assert(name~="DragonScorch" and name~="LavaFront","old ground trail")
        p.n=p.n+1
        p[name]=(p[name] or 0)+1
    end
    local function orb(s,name,v,r,c,fade) dot(s,name,frame(v),vec(r,r,r),c,fade) end
    local fx=dofile('src/SerpentFX.luau')(C,{},{peak=0,reduce=false},{},point,function() return false end,dot,orb)
    local count,worst=0,0
    for i=1,2 do
        for _,x in ipairs({C.radius,C.width/2,C.width-C.radius}) do
            for _,y in ipairs({C.radius,C.height/2,C.height-C.radius}) do
                for level=0,C.serpent.total do
                    local pool={n=0,used=0,light=level%2==0,cap=222,emit=function()end,v={result=i}}
                    local s={seeds=pool,field=field,received=0}
                    local e={x=x,y=y,id=count+1,seat=i,level=level,fx="SerpentCrash"}
                    assert(fx.event(s,e,0,false,nil))
                    local route=pool.emberEvents[1].route
                    assert((route.strike-point(s,x,y,.31)).Magnitude<1e-5)
                    for _,t in ipairs({0,.18,.36,.55,.92,1.5,2.46}) do
                        pool.n,pool.used,pool.cap,pool.DragonPulse,pool.DragonCrater,pool.PitHeart=0,0,222,0,0,0
                        fx.draw(s,t,15+t)
                        worst=math.max(worst,pool.n)
                        if t>2.45 then assert(pool.n==0 and not pool.emberEvents)
                        else
                            assert(pool.DragonCrater==1 and pool.PitHeart==1)
                            if t==.18 or t==.55 then assert(pool.DragonPulse>0)
                            elseif t==1.5 then assert(pool.DragonPulse==0) end
                        end
                    end
                    count=count+1
                end
            end
        end
    end
    print("PASS corner, rail and center landings, both seats, levels 0-5, no dive snapshot, KO, primitive shape fallback, cleanup",count,worst)
 `)
 }finally{vm.global.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
