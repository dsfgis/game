// Exercise the actual packaged bake path with only the two optional eyes
// refused. A full mesh failure is covered separately by the Studio suite.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const {placeSource}=require('./models-v88.cjs')
const assert=require('node:assert/strict')
async function check(){
  const get=placeSource(91), cast=get('GardenCast')
  const begin=cast.indexOf('local baked='),end=cast.indexOf('local function prepare()')
  assert.ok(begin>0&&end>begin)
  const engine=await new LuaFactory().createEngine()
  try {
    console.log(await engine.doString(`
      local Skin=(function() ${get('GardenSkin')} end)()
      local storage={WaitForChild=function(_,k) return k end}
      local Enum={Material={SmoothPlastic="smooth"}}
      local function warn(...) error(table.concat({...}," ")) end
      local refused,count=false,0
      local function surface(batch,name)
        if refused and batch.portrait then count=count+1 error("portrait budget") end
        return nil,{Name=name,SetAttribute=function(self,k,v) self[k]=v end}
      end
      local function require(k)
        if k=="PlantModels" then return {surface=surface} end
        assert(k=="GardenFX")
        return {prepare=function() end}
      end
      ${cast.slice(begin,end)}
      for _,id in ipairs({"Husk","Torch"}) do
        bake(id,false)
        local card=baked[id]
        for _,fail in ipairs({false,true}) do
          refused=fail
          bake(id,true)
          local court=baked[id.."Court"]
          assert(court~=card and #card==#court,id.." discarded court")
          local eyes,head=0,0
          for i,b in ipairs(court) do
            if b.joint=="eyes" then
              eyes=eyes+1
              assert((card[i]==b)==fail)
              assert(not card[i].part.CourtEyes and (b.part.CourtEyes==true)==(not fail))
            elseif b.joint=="head" then
              head=head+1
              assert(card[i]~=b,id.." lost sculpted head")
            elseif b.joint=="brow" then assert(card[i]==b,id.." duplicated brow") end
          end
          assert(eyes==1 and head==1,id.." missing anchor")
        end
      end
      assert(count==2)
      return "PASS Husk and Torch use court eyes, retain sculpted heads when only portrait allocation fails"
    `))
  } finally {engine.global.close()}
}
check().catch(e=>{console.error(e);process.exitCode=1})
