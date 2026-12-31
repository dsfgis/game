// Load the actual private event gate and camera curves in the same transform doubles.
const fs=require('node:fs')
const read=p=>fs.readFileSync(p,'utf8')
const src=['PlantEffects','CourtView','CourtAudio'].map(k=>k+'=[====['+read('src/'+k+'.luau')+']====]')
const test=read('solar-render-v196.spec.lua').split('local function check(s)')[0]
const dst='work/FirePea196/tests/solar-camera.lua'
fs.mkdirSync('work/FirePea196/tests',{recursive:true})
fs.writeFileSync(dst,test+'local source={'+src.join(',')+'}\n'+read('solar-camera-v196.spec.lua'))
