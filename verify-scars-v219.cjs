const fs=require('node:fs'),cp=require('node:child_process')
const fixture=fs.readFileSync('solar-render-v205.spec.lua','utf8').split('local counts,beamNames')[0]
const file='work/FirePea219/tests/scars.lua'
fs.mkdirSync(require('node:path').dirname(file),{recursive:true})
fs.writeFileSync(file,fixture+fs.readFileSync('solar-scars-v219.spec.lua','utf8'))
const run=cp.spawnSync(process.execPath,['.v99-tools/node_modules/fengari-node-cli/src/lua-cli.js',file],{encoding:'utf8'})
process.stdout.write(run.stdout)
if(run.stderr)process.stderr.write(run.stderr)
if(run.status!==0||run.stderr||!run.stdout.includes('PASS V219 scorch tests'))process.exitCode=1
