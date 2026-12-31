const fs=require('node:fs'),cp=require('node:child_process')
const prefix=fs.readFileSync('solar-render-v194.spec.lua','utf8').split('local function check(s)')[0]
const file='work/FirePea194/tests/solar-stress.lua'
fs.mkdirSync('work/FirePea194/tests',{recursive:true})
fs.writeFileSync(file,prefix+fs.readFileSync('solar-stress-v194.spec.lua','utf8'))
const result=cp.spawnSync(process.execPath,['.v99-tools/node_modules/fengari-node-cli/src/lua-cli.js',file],{encoding:'utf8'})
process.stdout.write(result.stdout)
if(result.status||result.stderr||!result.stdout.includes('contact')) throw Error(result.stderr||'missing test results')
