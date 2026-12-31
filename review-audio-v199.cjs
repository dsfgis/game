// Keep playback at the same gain as the captured events. The dry demonstration
// deliberately omits every wall, flight and delayed breach cue.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const run=(...args)=>cp.execFileSync(ff,['-hide_banner','-loglevel','error','-y',...args],{maxBuffer:4*1024*1024})
const versions=[198,199], logs=versions.map(v=>fs.readFileSync('work/FirePea'+v+'/final/solar.log','utf8').split(/\r?\n/))
assert(logs[1].some(s=>s.startsWith('SOLAR SERVER PASS')))
assert(logs[1].includes('SOLAR local clips 16, fallback impacts 12'))
for(const [tag,num] of Object.entries({SUNROOT:328,SUNSHAKE:328,SUNCUE:36,SUNWIND:117})){
  const [a,b]=logs.map(lines=>lines.filter(s=>s.startsWith(tag+' ')))
  assert.equal(a.length,num)
  assert.equal(a.length,b.length)
  for(let i=0;i<a.length;i++)assert.equal(a[i],b[i],tag+' sample '+i)
  console.log('PASS same',tag,a.length)
}
// Reuse the previous offline image track. Only the audio bank changed.
fs.copyFileSync('work/FirePea198/silent.mp4','work/FirePea199/silent.mp4')
const exec=(...args)=>cp.execFileSync(process.execPath,args,{stdio:'inherit',env:{...process.env,SOLAR_CAPTURE:'work/FirePea199/final/solar.log'}})
exec('mix-solar-v199.cjs')
exec('mix-solar-v199.cjs','--combo')
const old='FirePea-Impact-V198.wav',current='FirePea-Impact-V199.wav'
run('-i',current,'-c:a','libmp3lame','-q:a','2','FirePea-Impact-V199.mp3')
run('-i',old,'-i',current,'-filter_complex','[0:a]apad=pad_len=15435[a];[a][1:a]concat=n=2:v=0:a=1[b]','-map','[b]','FirePea-Compare-V199.wav')
const sounds=logs[1].filter(s=>s.startsWith('SUNCUE ')).map(s=>s.split(' '))
const inputs=[],chain=[],out=[]
for(let k=1;k<=3;k++){
  const start=.045+(k-1)*.925
  const stamp=sounds.find(s=>s[2]==='sunFire'+k)[1]
  const shot=sounds.filter(s=>s[1]===stamp&&['sunFire'+k,'sunRush'].includes(s[2]))
  const hit=sounds.find(s=>s[2]==='sunHit'+k)
  for(const [,,id,gain,rate] of [...shot,hit]){
    const i=out.length,at=start+(id.startsWith('sunHit')?.34:0)
    inputs.push('-i','Audio-V199/'+id+'.wav')
    const name='[c'+i+']'
    chain.push('['+i+':a]asetrate='+Math.round(44100*rate)+',aresample=44100,volume='+gain+',adelay='+Math.round(at*44100)+'S,apad=whole_len=127890'+name)
    out.push(name)
  }
}
assert.equal(out.length,8)
chain.push(out.join('')+'amix=inputs=8:duration=shortest:dropout_transition=0,volume=8,alimiter=limit=0.92:attack=1:release=32,volume=0.89,atrim=end_sample=127890[a]')
run(...inputs,'-filter_complex',chain.join(';'),'-map','[a]','FirePea-Direct-V199.wav')
for(const [file,seconds] of [[current,2.9],['FirePea-Compare-V199.wav',6.15],['FirePea-Direct-V199.wav',2.90],['FirePea-Impact-V199.mp3',2.9],['FirePea-V199.mp4',328/30]]){
  const data=run('-i',file,'-vn','-ar','44100','-ac','1','-f','f32le','pipe:1')
  const audio=new Float32Array(data.buffer,data.byteOffset,data.length/4)
  const p=audio.reduce((x,y)=>Math.max(x,Math.abs(y)),0)
  console.log(file,'peak',p.toFixed(4),'duration',(audio.length/44100).toFixed(3))
  assert(p>.45&&p<1&&Math.abs(audio.length/44100-seconds)<.035,file)
}
run('-i','FirePea-V199.mp4','-v','error','-xerror','-f','null','-')
console.log('PASS media and matching V198 and V199 input timelines')
