const fs=require('fs'),read=f=>fs.readFileSync(f,'utf8'),write=(f,data)=>fs.writeFileSync(f,data)
const src=read('preview-show.luau')
const seq=src.slice(src.indexOf('local frame=math.floor(pack.time*60+.5)',src.indexOf('while not pack.result and pack.time+1/60<=age do\n            if take=="Nut"')>-1?src.indexOf('while not pack.result and pack.time+1/60<=age do\n            if take=="Nut"'):src.indexOf('if take=="FirePea" then\r\n                local frame=')),src.indexOf('elseif take=="Frost" then',src.indexOf('frame==378 then rules.special')))
if(!seq.includes('frame==378')||seq.length>1750)throw Error('no route '+seq.length)
const t=`math.atan2=math.atan2 or math.atan
local rules=dofile("src/Combat.luau")
local pack=rules.new({"FirePea","Pea"},{0,math.pi})
local a,b=table.unpack(pack.balls)
a.vx,a.vy,b.vx,b.vy=0,-rules.speed,0,0
a.x,a.y,b.x,a.nextShot,b.nextShot=47,134,171,.41,math.huge
b.hp=${src.match(/{FirePea=(\d+),Loop/)[1]}
rules.fireControl(pack,1,"manual")
local n,last,hit=0,0,0
local expected={20,75.6,126,12,12,12,180}
for i=1,745 do
  ${seq}
  rules.step(pack,1/60)
  for _,e in ipairs(pack.events) do
   if e.id>last and e.fx=="FirePea" then
    if e.kind=="hit" then
     hit=hit+1
     print("hit",frame,e.stage,e.banks,e.contact,e.amount,b.hp)
     if expected[hit]==e.amount then n=n+1 end
    elseif e.kind=="bloom" then print("shot",frame,e.stage,e.solar,a.x,a.y) end
   end
  end
  last=pack.eventId
  if pack.result then break end
end
assert(pack.result==1 and n==7 and hit==7 and a.fireFinish.mode=="pierce" and a.fireFinish.banks==3)
print("PASS showcase charge, single/double rebound, three ultimate hits and final 180")
`
write('work/FirePea205/preview.lua',t)
const {LuaFactory}=require("./.v74-tools/node_modules/wasmoon")
;(async()=>{const lua=await new LuaFactory().createEngine();try{lua.global.set("readFile",read);await lua.doString("function dofile(n) return assert(load(readFile(n),n))() end\n"+t)}finally{lua.global.close()}})()