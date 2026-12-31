const fs=require('node:fs'),cp=require('node:child_process')
const read=name=>fs.readFileSync(name,'utf8')
const dir='work/FirePea222/checks/'
fs.mkdirSync(dir,{recursive:true})
const prefix=process.env.SOLAR_SRC||'src/'
const code=read(prefix+'CourtAudio.luau')
const init=read('solar-render-v205.spec.lua').split('local counts,beamNames')[0]
const section=code.slice(code.indexOf("function Audio.solarTake("),code.indexOf("-- Each cannon"))
const f=dir+'solar-contact-v222.lua'
const lua=init+'local mixer=[====['+section+']====]\n'+read('solar-contact-v222.spec.lua').replace('src/FirePeaFX.luau',prefix+'FirePeaFX.luau')
fs.writeFileSync(f,lua)
const r=cp.spawnSync(process.execPath,['.v99-tools/node_modules/fengari-node-cli/src/lua-cli.js',f],{encoding:'utf8'})
process.stdout.write(r.stdout)
if(r.stderr)process.stderr.write(r.stderr)
if(r.status!==0||r.stderr||!r.stdout.includes('PASS spatial lifetime'))process.exitCode=1
