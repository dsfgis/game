// Audition the two unchanged V141 hand sounds and the shortened suit accents
// at the real V146 pitches. No music, level normalization or extra transients.
const {lua,lauxlib:l,lualib,to_luastring:str,to_jsstring:js}=require('./.v99-tools/node_modules/fengari')
const fs=require('node:fs')
const L=l.luaL_newstate()
lualib.luaL_openlibs(L)
const source=fs.readFileSync(__dirname+'/src/AceStrike.luau','utf8')
const sampler=`
local Strike,Sound={},{}
local takes={}
function Sound.play(_,name,now,gain,speed,slot,offset)
    local cue={name=name,t=now,offset=offset or 0,gain=gain,rate=speed,slot=slot,Parent=true,Volume=gain,levels={}}
    function cue:Stop() self.Volume=0 end
    table.insert(takes,cue)
    return cue
end
math.clamp=function(t,a,b) return math.max(a,math.min(t,b)) end
${source.slice(source.indexOf('local accents='),source.indexOf('local function rim('))}
local function hit(t,air,id,second)
    local k={id=id,air=air,high=true}
    local q={k=k,stamp=t,scene={},combo=second}
    local s={audible=true,second=second}
    Strike.sound(q.scene,{doubleIndex=second and 2 or 1,boosted=second},t,k)
    for frame=0,15 do
        accent(q,s,frame/60)
        if s.chip then table.insert(s.chip.levels,s.chip.Volume) end
    end
end
for row=0,1 do
    for j,id in ipairs({"plain","flame","ice","blue"}) do
        hit(.12+row*2.34+(j-1)*.51,row==1,id,false)
    end
end
local lines={}
for _,v in ipairs(takes) do
    table.insert(lines,table.concat({v.name,v.t,v.gain,v.rate,v.offset,table.concat(v.levels,",")},"|"))
end
return table.concat(lines,"\\n")
`
if(l.luaL_dostring(L,str(sampler))) throw Error(js(lua.lua_tostring(L,-1)))
const takes=js(lua.lua_tostring(L,-1)).split('\n')
if(takes.length!==24)throw Error('missing cue')
const rate=44100
const mix=new Float64Array(Math.round(rate*4.51))
let header
for(const take of takes){
  const [name,when,gain,pitch,offset,levels]=take.split('|')
  if(!/^ace(Club|Heart|Diamond|Spade|Cut|Deal)$/.test(name))throw Error(name)
  const wav=fs.readFileSync(__dirname+'/Audio-V141/'+name+'.wav')
  header=wav.subarray(0,44)
  if(header.readUInt32LE(24)!==rate||header.readUInt16LE(22)!==1)throw Error('unexpected sample format')
  const start=Math.round(when*rate)
  const env=levels?levels.split(',').map(Number):null
  const skip=Math.round(Number(offset)*rate)
  for(let n=0;skip+Math.ceil(n*pitch)<(wav.length-44)/2-1;n++){
    const area=skip+n*pitch,i=Math.floor(area),u=area-i
    const v=wav.readInt16LE(44+2*i)*(1-u)+wav.readInt16LE(46+2*i)*u
    const volume=env?env[Math.floor(n/rate*60)]||0:Number(gain)
    mix[n+start]+=v*volume
  }
}
const output=Buffer.alloc(2*mix.length+44)
header.copy(output)
output.writeUInt32LE(output.length-8,4)
output.writeUInt32LE(output.length-44,40)
let peak=0
for(let i=0;i<mix.length;i++){
  const p=Math.round(mix[i])
  peak=Math.max(peak,Math.abs(p))
  output.writeInt16LE(p,44+i*2)
}
if(peak<2500||peak>32767)throw Error('levels '+peak)
fs.writeFileSync(__dirname+'/V146-hits.wav',output)
console.log('PASS',takes.length,'layers, peak',20*Math.log10(peak/32768),'dBFS')
