const fs=require('node:fs'), cp=require('node:child_process'),assert=require('node:assert/strict')
const dir='work/FirePea222/checks'
fs.mkdirSync(dir,{recursive:true})
const file=dir+'/mix.lua'
fs.writeFileSync(file,'local sourceText=[==['+fs.readFileSync('src/CourtAudio.luau','utf8')+']==]\n'+fs.readFileSync('solar-mix-v222.spec.lua','utf8'))
const result=cp.spawnSync(process.execPath,['.v99-tools/node_modules/fengari-node-cli/src/lua-cli.js',file],{encoding:'utf8'})
if(result.stderr)console.log(result.stderr)
assert(!result.status && !result.stderr && result.stdout.startsWith('PASS'),result.stdout)
console.log(result.stdout.trim())