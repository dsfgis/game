// Keep playback at the same gain as the captured events. The dry demonstration
// deliberately omits every wall, flight and delayed breach cue.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const run=(...args)=>cp.execFileSync(ff,['-hide_banner','-loglevel','error','-y',...args],{maxBuffer:4*1024*1024})
const logs=fs.readFileSync('work/FirePea203/final/solar-route.log','utf8').split(/\r?\n/)
assert(logs.some(l=>l.startsWith('SOLAR SERVER PASS')))
assert(logs.includes('SOLAR 3 short-rail seeks and immediate cancellations passed'))
const exec=(...args)=>cp.execFileSync(process.execPath,args,{stdio:'inherit',env:{...process.env,SOLAR_CAPTURE:'work/FirePea203/final/solar-route.log'}})
exec('mix-solar-v203.cjs')
exec('mix-solar-v203.cjs','--combo')
const old='FirePea-Impact-V198.wav',heavy='FirePea-Impact-V202.wav',current='FirePea-Impact-V203.wav'
run('-i',current,'-c:a','libmp3lame','-q:a','2','FirePea-Impact-V203.mp3')
run('-i',old,'-i',heavy,'-i',current,'-filter_complex','[0:a]apad=pad_len=15435[a];[1:a]apad=pad_len=15435[b2];[a][b2][2:a]concat=n=3:v=0:a=1[b]','-map','[b]','FirePea-Compare-V203.wav')
const sounds=logs.filter(s=>s.startsWith('SUNCUE ')).map(s=>s.split(' '))
const inputs=[],chain=[],out=[]
for(let k=1;k<=3;k++){
  const start=.045+(k-1)*.925
  const stamp=sounds.find(s=>s[2]==='sunFire'+k)[1]
  const shot=sounds.filter(s=>s[1]===stamp&&['sunFire'+k,'sunRush'].includes(s[2]))
  const hit=sounds.find(s=>s[2]==='sunHit'+k)
  for(const [,,id,gain,rate] of [...shot,hit]){
    const i=out.length,at=start+(id.startsWith('sunHit')?.34:0)
    inputs.push('-i','Audio-V203/'+id+'.wav')
    const name='[c'+i+']'
    chain.push('['+i+':a]asetrate='+Math.round(44100*rate)+',aresample=44100,volume='+gain+',adelay='+Math.round(at*44100)+'S,apad=whole_len=127890'+name)
    out.push(name)
  }
}
assert.equal(out.length,8)
chain.push(out.join('')+'amix=inputs=8:duration=shortest:dropout_transition=0,volume=8,alimiter=limit=0.92:attack=1:release=32,volume=0.89,atrim=end_sample=127890[a]')
run(...inputs,'-filter_complex',chain.join(';'),'-map','[a]','FirePea-Direct-V203.wav')
for(const [file,seconds] of [[current,2.9],['FirePea-Compare-V203.wav',9.4],['FirePea-Direct-V203.wav',2.90],['FirePea-Impact-V203.mp3',2.9],['FirePea-V203.mp4',328/30]]){
  const data=run('-i',file,'-vn','-ar','44100','-ac','1','-f','f32le','pipe:1')
  const audio=new Float32Array(data.buffer,data.byteOffset,data.length/4)
  const p=audio.reduce((x,y)=>Math.max(x,Math.abs(y)),0)
  console.log(file,'peak',p.toFixed(4),'duration',(audio.length/44100).toFixed(3))
  assert(p>.45&&p<1&&Math.abs(audio.length/44100-seconds)<.035,file)
}
run('-i','FirePea-V203.mp4','-v','error','-xerror','-f','null','-')
console.log('PASS media and matching V203 strike, three versions and dry shots')
