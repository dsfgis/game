// Probe travel at 60 Hz including edge, corner and free starting positions.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
// There is also a garden decoration named Spiral. Match ModuleScripts only.
const place=require('node:fs').readFileSync('PlantDuel-Highlands-V117.rbxlx','utf8')
const library=new Map(Array.from(place.matchAll(/<Item class="ModuleScript">\s*<Properties>\s*<string name="Name">([^<]+)<\/string>\s*<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/g),m=>[m[1],m[2]]))
const source=k=>library.get(k).replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&')
const modules=['Combat','Harvest','EmberSerpent','Spiral','GardenBot']
const defs=modules.map(k=>'["src/'+k+'.luau"]=[====['+source(k)+']====]').join(',\n')
;(async()=>{const vm=await new LuaFactory().createEngine()
try{console.log(await vm.doString(`
 math.atan2=math.atan
 local src={${defs}}
 function dofile(k) return assert(load(src[k],k))() end
 local C=dofile("src/Combat.luau")
 math.randomseed(404811)
 local r,w,h=C.radius,C.width,C.height
 local s=C.new({"Husk","Pea"},{0,math.pi})
 local a,b=s.balls[1],s.balls[2]
 local function d(x,y) return math.sqrt(x*x+y*y) end
 local count,mind,minpush,jump=0,10000,10000,0
 for j=1,40000 do
   local ax,ay=r+(w-2*r)*math.random(),r+(h-2*r)*math.random()
   local bx,by=r+(w-2*r)*math.random(),r+(h-2*r)*math.random()
   if j%3==0 then bx=j%2==0 and r or w-r end
   if j%5==0 then by=j%2==0 and r or h-r end
   if d(ax-bx,ay-by)>2*r then
     s.events={}
     a.x,a.y,b.x,b.y,a.drillUsed,b.drawIn=ax,ay,bx,by,nil,nil
     C.special(s,1,math.atan2(by-ay,bx-ax))
     if b.drawIn then
      count=count+1
      local px,py=bx,by
      for k=1,24 do
       local x,y,dx,dy=C.drawPosition(b.drawIn,k/60)
       local ax,ay=dx or ax,dy or ay
       assert(ax>=r-.0001 and ax<=w-r+.0001 and ay>=r-.0001 and ay<=h-r+.0001)
       assert(x>=r-.0001 and x<=w-r+.0001 and y>=r-.0001 and y<=h-r+.0001)
       mind=math.min(mind,d(x-ax,y-ay))
       assert(mind>=2*r-.00001, "cannon overlap")
       jump=math.max(jump,d(x-px,y-py))
       px,py=x,y
      end
      assert(d(px-w/2,py-h/2)<=d(bx-w/2,by-h/2)+.001,"pulled out of midfield")
      minpush=math.min(minpush,math.min(px,w-px,py,h-py)-r)
     end
   end
 end
 assert(count>35000)
 return string.format("PASS 40000 poses, %d pulls sampled at 24 ticks, closest %.4f (diameter %.2f), min rail clearance %.2f, largest step %.2f, no outward pulls",count,mind,r*2,minpush,jump)
`))}finally{vm.global.close()}})().catch(e=>{console.error(e);process.exitCode=1})
