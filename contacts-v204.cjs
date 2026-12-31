// Isolated outcomes at representative local-listener gain. One event of each
// kind, without flight noise, so protected and normal contacts can be heard.
const cp=require('node:child_process'),path=require('node:path'),assert=require('node:assert/strict')
const ff=path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const args=[],mix=[],labels=[]
const takes=[['Graze',.06,.303,1.045],['Guard',.68,.545,.959],['Hit3',1.34,.86,1],['Hit3',2.34,.92,1],['Breach',2.34,.415,1]]
for(const [i,[name,at,gain,speed]] of takes.entries()){
 args.push('-i','Audio-V204/sun'+name+'.wav')
 labels.push('[s'+i+']')
 mix.push('['+i+':a]asetrate='+Math.round(speed*44100)+',aresample=44100,volume='+gain+',adelay='+Math.round(at*44100)+'S,apad=whole_len=154350'+labels[i])
}
mix.push(labels.join('')+'amix=inputs=5:duration=shortest,volume=5,alimiter=limit=.92:attack=1:release=32,volume=.89,atrim=end_sample=154350[out]')
const output='FirePea-Contacts-V204.wav'
cp.execFileSync(ff,['-nostdin','-loglevel','error','-y',...args,'-filter_complex',mix.join(';'),'-map','[out]','-c:a','pcm_s16le',output])
const raw=cp.execFileSync(ff,['-v','error','-i',output,'-vn','-f','f32le','-'])
const data=new Float32Array(raw.buffer,raw.byteOffset,raw.length/4)
assert.equal(data.length,154350)
let last=0
for (const [name,at] of takes.slice(0,4)){
 const window=data.slice(Math.round(at*44100),Math.round((at+.11)*44100))
 const p=Math.sqrt(window.reduce((s,v)=>s+v*v,0)/window.length)
 assert(p>last && p<1,name)
 last=p
 console.log(name,at,(20*Math.log10(p)).toFixed(2),'dBFS')
}
console.log('PASS graze, guard, direct and breach examples')
