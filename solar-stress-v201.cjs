const fs=require('node:fs')
const prefix=fs.readFileSync('solar-render-v198.spec.lua','utf8').split('local function check(s)')[0]
const file='work/FirePea201/tests/solar-stress.lua'
fs.mkdirSync('work/FirePea201/tests',{recursive:true})
fs.writeFileSync(file,prefix+fs.readFileSync('solar-stress-v198.spec.lua','utf8'))
