// Replay identical inputs with the dependency trees saved before and after V212.
// Compare gameplay, excluding the presentation-only wall event and event ids.
const fs=require("fs")
const {LuaFactory}=require("./.v74-tools/node_modules/wasmoon")
;(async()=>{
 const lua=await new LuaFactory().createEngine()
 try{
 lua.global.set('readModule',(root,name)=>{
    if(!/^src\/[\w.]+\.luau$/.test(name))throw Error(name)
    return fs.readFileSync(root+name,'utf8')
 })
 const result=await lua.doString(`
 math.atan2=math.atan2 or math.atan
 local function engine(root)
    local env=setmetatable({},{__index=_G})
    function env.dofile(file)
       return assert(load(readModule(root,file),"@"..root..file,"t",env))()
    end
    return env.dofile("src/Combat.luau")
 end
 local before,after=engine("work/Frost212/baseline/"),engine("")
 local frames,cases=0,0
 local function run(C,kind,bean,range,reference)
   math.randomseed(211+range)
   local s=C.startDuel({"Frost",kind},{0,math.pi},nil,{bean,true})
   local a,b=table.unpack(s.balls)
   a.x,a.y,b.x,b.y=12,80,12+range,80
   a.vx,a.vy,b.vx,b.vy=0,0,0,0
   a.nextShot,b.nextShot=0,(kind=="Nut" or kind=="Pea") and math.huge or .43
   local out={}
   for k=1,900 do
     if C.canFrost(a) and k>=380 then C.special(s,1,0) end
     if k>=444 and k%12==0 and C.canSwap(a,s.time,b) then C.swap(s,1) end
     a.aim=math.atan2(b.y-a.y,b.x-a.x)
     b.aim=math.atan2(a.y-b.y,a.x-b.x)
     C.step(s,1/60)
     local p={#s.shots,s.time,s.result or 0}
     for _,u in ipairs(s.balls) do
       for _,key in ipairs({"x","y","vx","vy","hp","nextShot","series","frost","frostStep","frostReady","frostUsed","swapAt","swapped","fireStage","sunUsed","sunRings","frostImages"}) do
          p[#p+1]=tostring(u[key])
       end
       for _,key in ipairs({"mirror","echo"}) do
          local q=u[key]
          p[#p+1]=q and tostring(q.x).."/"..tostring(q.y) or "-"
       end
     end
     for _,q in ipairs(s.shots) do
       p[#p+1]=q.k..":"..q.x.."/"..q.y
     end
     out[k]=table.concat(p,"|")
     if reference then assert(out[k]==reference[k],kind.." "..range.." diverged at "..k) end
     if s.result then break end
   end
   return out
 end
 for _,name in ipairs({"Pea","FirePea","Nut","Frost"}) do
    for _,bean in ipairs({true,false}) do
       for _,range in ipairs({60,120,150}) do
          local old=run(before,name,bean,range)
          local current=run(after,name,bean,range,old)
          assert(#old==#current)
          frames=frames+#current cases=cases+1
       end
    end
 end
 return "PASS V211 vs V212: "..cases.." paired duels, "..frames.." ticks, both bean profiles, Pea/FirePea/Nut/Frost"
 `)
 console.log(result)
 }finally{lua.global.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
