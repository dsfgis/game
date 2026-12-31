// Deterministic local playback when Studio cannot start a Play session.
// Use the shipped combat, motion and effects code and the Studio test inputs.
const fs=require('node:fs'), assert=require('node:assert/strict')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const read=file=>fs.readFileSync(file,'utf8').replace(/\r/g,'')
const version=process.argv.includes('--drones105')?105:process.argv.includes('--drones104')?104:process.argv.includes('--drones103')?103:process.argv.includes('--drones102')?102:101
const drones=version>=102
const moduleSource=process.argv.includes('--working')?name=>read('src/'+name+'.luau'):require('./models-v88.cjs').placeSource(version)
const quote=s=>'[======['+s+']======]'
function ornaments(id){
  const rows=[]
  for(const [,props] of read('PlantDuel-V'+version+'-'+id+'.rbxmx').matchAll(/<Item class="Part">\s*<Properties>([\s\S]*?)<\/Properties>/g)){
    const name=props.match(/name="Name">([^<]+)/)[1]
    const values=[...props.matchAll(/<(?:[XYZ]|R\d\d)>([^<]+)<\//g)].map(row=>+row[1])
    const color=+props.match(/name="Color3uint8">(\d+)/)[1]
    assert.equal(values.length,15)
    rows.push('{'+[JSON.stringify(name),color>>16&255,color>>8&255,color&255,...values].join(',')+'}')
  }
  return '{'+rows.join(',')+'}'
}
async function capture(){
  const lua=await new LuaFactory().createEngine()
  try{
    const spec=read('court-view.spec.lua')
    const studio=read(version>=103?'studio-drones-v'+version+'.spec.luau':drones?'studio-drones.spec.luau':'studio-squad-v101.spec.luau')
    const get=(s,a,b)=>{const i=s.indexOf(a),j=s.indexOf(b,i);assert(i>=0&&j>i,a);return s.slice(i,j)}
    const globals=get(spec,'math.atan2=','local function object(')
      .replace('math.atan2=','local inverse,components,hex\nmath.atan2=')
      .replace('function p:Lerp','p.ToHex=hex\n    function p:Lerp')
      .replace('__unm=function(a)', '__div=function(a,b) if type(b)=="number" then return a*(1/b) end return vec(a.X/b.X,a.Y/b.Y,a.Z/b.Z) end, __unm=function(a)')
      .replace('function cf:PointToObjectSpace','cf.Inverse,cf.GetComponents=inverse,components\n    function cf:PointToObjectSpace')
      .replace('if k=="Rotation"', 'if k=="ZVector" then return vec(a.r[3],a.r[6],a.r[9]) elseif k=="RightVector" then return vec(a.r[1],a.r[4],a.r[7]) elseif k=="Rotation"')
    const services=get(spec,'local orbs,feedback','servicesAudio=assert')
      .replace('return {clone=object,seed=function()return nil end}','return models')
    const modules=get(spec,'servicesAudio=assert','if arg and arg[1]=="--shard-feedback"')+
      get(spec,'showFX=assert','-- Export the actual local aiming')
    const definitions=['Combat','Harvest','PlantShape','ShowTiming','SprayShapes','DuelHud',
      ...Array.from(modules.matchAll(/src\/(\w+)\.luau/g),m=>m[1]).filter(name=>drones||name!=='DoubleDrones')]
    const sources=definitions.map(name=>{
      let source=moduleSource(name)
      if(name==='CourtView')source=source.replace(/return View\s*$/,get(studio,'function View.capture','return View\n]=]')+'return View')
      return '["src/'+name+'.luau"]='+quote(source)
    }).join(',\n')
    const test=get(studio,'    local function dump(','\nend\nlocal ok,msg=pcall(run)')
      .replace(/(\w+)\+=1/g,'$1=$1+1')
      .replace('require(storage.PlantShow).camera','show.camera')
    const code=[
      'local src={'+sources+'}\nlocal function loadfile(k,m,e) return load(assert(src[k],k),"@"..k,m,e or _G) end',
      'local function dofile(k) return assert(loadfile(k))() end _G.dofile=dofile',
      'local Combat=dofile("src/Combat.luau")',
      'local authored={Pea='+ornaments('Pea')+',Double='+ornaments('Double')+'}',
      globals,read('offline-rig-v101.lua').replace('clock<104',version>=105?'clock<111.1':'clock<110').replace(/local function (inverse|components|hex)\(/g,'function $1('),services,
      'env.Vector2={new=vec} env.UDim.new=vec env.ColorSequence={new=function()return {}end}',
      'env.CFrame.lookAt=lookAt env.CFrame.fromMatrix=matrix env.workspace.GetServerTimeNow=function() return clock end',
      modules,
      'local C,View,Instance,Vector3,CFrame,workspace=Combat,view,env.Instance,env.Vector3,env.CFrame,env.workspace',
      'local hud=assert(loadfile("src/DuelHud.luau","t",env))()',
      'local overlay=object("Frame") local reward=object("TextLabel",overlay)',
      drones?'':'local readout=hud.squad(overlay,reward)',
      'local task={wait=function() end} local setter={SetAttribute=function(_,_,now) clock=now end}',
      'local storage={CourtView=setter,PlantEffects=setter,PlantShow=setter}',
      'local function play()\n'+test+'\nend\nlocal success=play()',
      'return "OFFLINE V'+version+' "..success.."\\n"..table.concat(lines,"\\n")'
    ].join('\n')
    const take=await lua.doString(code)
    assert.ok(take.startsWith('OFFLINE V'+version+' PASS'))
    fs.writeFileSync(drones?'offline-drones.v'+version+'.log':'offline-squad.v101.log',take+'\n')
    console.log(take.split('\n').filter(s=>/^(OFFLINE|SQUADPASS|GOLDKO|DRONEPASS)/.test(s)).join('\n'))
  }finally{lua.global.close()}
}
capture().catch(e=>{console.error(e);process.exitCode=1})
