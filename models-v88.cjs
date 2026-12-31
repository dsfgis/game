// Read the actual embedded source, not a mutable working copy.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
function placeSource(version){
  const place=fs.readFileSync('PlantDuel-Highlands-V'+version+'.rbxlx','utf8')
  return n=>{
    const k=place.indexOf('<string name="Name">'+n+'</string>')
    assert.ok(k>=0,n)
    return place.slice(k,place.indexOf('</Properties>',k)).match(/<ProtectedString name="Source">([\s\S]*?)<\/ProtectedString>/)[1]
      .replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&quot;','"').replaceAll('&apos;',"'").replaceAll('&amp;','&')
  }
}
module.exports={placeSource}
async function check(){
  const engine=await new LuaFactory().createEngine()
  try {
    const offset=process.argv.includes('--v107')?19:process.argv.includes('--v106')?18:process.argv.includes('--v105')?17:process.argv.includes('--v104')?16:process.argv.includes('--v103')?15:process.argv.includes('--v102')?14:process.argv.includes('--v101')?13:process.argv.includes('--v100')?12:process.argv.includes('--v99')?11:process.argv.includes('--v98')?10:process.argv.includes('--v97')?9:process.argv.includes('--v96')?8:process.argv.includes('--v95')?7:process.argv.includes('--v94')?6:process.argv.includes('--v93')?5:process.argv.includes('--v92')?4:process.argv.includes('--v91')?3:process.argv.includes('--v90')?2:process.argv.includes('--v89')?1:0
    for(const version of [87,88]){
      const source=placeSource(version+offset)
      for(const name of ['PlantShape','GardenSkin','MelonSkin'])
        await engine.doString(name+version+'=(function()\n'+source(name)+'\nend)()')
    }
    console.log(await engine.doString(`
      local function same(a,b)
        if a==b then return true end
        if type(a)~="table" or type(b)~="table" then return false end
        for k,v in pairs(a) do if not same(v,b[k]) then return false end end
        for k in pairs(b) do if a[k]==nil then return false end end
        return true
      end
      local results={}
      local function inspect(id,batch)
        local edges={}
        local n=#batch.faces
        assert(n>0 and n<10000,id.." geometry budget")
        for _,p in ipairs(batch.points) do
          for _,v in ipairs(p) do assert(v==v and math.abs(v)<math.huge,id.." invalid vertex") end
          assert(p[4]>=0 and p[4]<=0xffffff,id.." invalid colour")
          if p[5] then assert(math.abs(p[5]^2+p[6]^2+p[7]^2-1)<.001,id.." normal") end
        end
        for _,f in ipairs(batch.faces) do
          for i=1,3 do
            local a,b=f[i],f[i%3+1]
            assert(a~=b and batch.points[a] and batch.points[b],id.." vertex index")
            local k=math.min(a,b)*100000+math.max(a,b)
            local s=a<b and 1 or -1
            if edges[k] then
              assert(edges[k]==-s,id.." duplicate or reversed edge")
              edges[k]=0
            else edges[k]=s end
          end
        end
        for _,v in pairs(edges) do assert(v==0,id.." open edge") end
        return n
      end
      local function checkRepaint(id,wear,court)
        local old=PlantShape87.build(id,wear,court)
        local new=PlantShape88.build(id,wear,court)
        for name,m in pairs(new) do
          local a=assert(old[name])
          if name~="Cap" then
            assert(#a.points==#m.points,id.." vertex count")
            for j,p in ipairs(m.points) do
              assert(p[4]>=0 and p[4]<=0xffffff,id.." colour")
              p[4]=a.points[j][4]
            end
            m.tint,m.source=a.tint,a.source
          end
        end
        assert(same(old,new),id.." geometry, normals or pivots changed")
      end
      for _,id in ipairs({"Pea","PeaCap","Double","Nut","Seed"}) do
        local report=" picker identical, court "
        if ${offset}==9 and id~="Nut" and id~="Seed" then
          checkRepaint(id,0,false)
          checkRepaint(id,0,true)
          checkRepaint(id,1,true)
          report=" recoloured with unchanged card, court and damaged geometry, court "
        else
          assert(same(PlantShape87.build(id),PlantShape88.build(id)),id.." card")
        end
        local total=0
        for name,b in pairs(PlantShape88.build(id,0,true)) do total=total+inspect(id..name,b) end
        assert(total<10000,id.." budget")
        results[#results+1]="PASS "..id..report..total.." triangles"
      end
      -- The brim rises with local X. Compare the contact band to the
      -- shipped fit rather than comparing two versions of the same card.
      local old,new=PlantShape87.build("PeaCap",0,true),PlantShape88.build("PeaCap",0,true)
      assert(same(old.Cap,new.Cap) and not new.CrownLeaf,"unexpected cap or second crown")
      local count,worst=0,0
      for i,p in ipairs(new.Pod.points) do
        local q=old.Pod.points[i]
        if p[2]>=2.846+.137*(p[1]+.22)/.992-.05 then
          assert(p[1]==q[1] and p[2]==q[2],"cap seat moved")
          count=count+1
          worst=math.max(worst,math.abs(p[3]-q[3]))
        end
      end
      assert(count>100 and worst<.025,"cap clearance")
      results[#results+1]=string.format("PASS cap seat %d vertices, largest lateral change %.5f stud",count,worst)
      for _,id in ipairs({"Husk","Torch"}) do
        local card=GardenSkin87.build(id)
        assert(same(card,GardenSkin88.build(id)),id.." card")
        local total,max=0,0
        for i,b in ipairs(GardenSkin88.build(id,true)) do
          assert(card[i].joint==b.joint and card[i].name==b.name)
          if b.portrait then
            assert(b.joint=="eyes" and (b.name=="CoconutEyes" or b.name=="DragonEye"),"unknown portrait")
            assert(#card[i].points==#b.points and same(card[i].faces,b.faces),id.." portrait topology")
            assert(not same(card[i].points,b.points),id.." missing portrait")
          elseif not b.botanical then
            assert(same(card[i].points,b.points) and same(card[i].faces,b.faces),b.name.." changed shared joint")
          end
          local n=inspect(id..b.name,b)
          total=total+n
          max=math.max(max,n)
        end
        results[#results+1]="PASS "..id.." picker identical, court "..total.." triangles, largest joint "..max
      end
      for _,name in ipairs({"Rind","Striped","Crescent","Basket","Coil","Shard","Blade"}) do
        assert(same(MelonSkin87(name),MelonSkin88(name)),name.." card")
      end
      for _,name in ipairs({"Blade","Socket","Rind","Striped","Basket","Crescent","Bloom"}) do
        assert(inspect(name,MelonSkin88(name,true))<4000,name.." budget")
      end
      results[#results+1]="PASS Melon picker identical, 7 closed court surfaces including the vine sockets"
      return table.concat(results,"\\n")
    `))
  } finally {engine.global.close()}
}
if(require.main===module)check().catch(e=>{console.error(e);process.exitCode=1})
