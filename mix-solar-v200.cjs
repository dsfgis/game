// Review mix, driven by the 60 Hz Studio capture, including repeated cues.
// The client plays its own pooled sources with distance and dynamic ducking.
const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path')
const ff=process.env.FFMPEG||path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const dir='work/FirePea200/'
const capture=fs.readFileSync(process.env.SOLAR_CAPTURE||dir+'final/solar.log','utf8')
const sounds=[...capture.matchAll(/^SUNCUE (\d+) (\w+) ([\d.]+) ([\d.]+) (\w+)(?: ([\d.eE+-]+))?/gm)]
const listen=process.argv.includes('--listen')
const isolated=process.argv.includes('--combo')
const args=['-hide_banner','-loglevel','error','-y','-i',dir+'silent.mp4']
if(listen||isolated)args.push('-f','lavfi','-i','color=black:s=16x16:d=11')
if(listen||isolated)args.splice(4,2)
const stack=[],sources=[],frames=328,samples=isolated?Math.round(11.46*44100):frames*1470
if(!sounds.length)throw Error('No captured sound cues')
for (const [i,[,tick,key,gain,pitch,slot,seek]] of sounds.entries()){
    const ver=key.startsWith("sun")?200:41
    const input='Audio-V'+ver+'/'+key+'.wav',out='[c'+i+']'
    if(!fs.existsSync(input))throw Error('Missing '+input)
    args.push('-i',input)
    sources.push(out)
    // Mirror the intake/jet fade used in CourtAudio on an early release.
    let fade=''
    const trim=+seek>0?',atrim=start_sample='+Math.round(+seek*44100)+',asetpts=PTS-STARTPTS':''
    if(key.startsWith('sunSpring')){
        const next=sounds.slice(i+1).find(s=>s[5]==='solarPing'||s[5]==='solarImpact')
        if(next)fade=',afade=t=out:st='+((next[1]-tick)/60)+':d=0.009'
    }
    if(['sunDraw','sunRush','sunLatch'].includes(key)){
        const next=sounds.slice(i+1).find(t=>['solarFire','solarReady','solarImpact','solarPing','solarIntake','solarSalvo'].includes(t[5]))
        if(next)fade=',afade=t=out:st='+((next[1]-tick)/60)+':d=0.016'
    }
    if(key.startsWith('sunBank')){
        const hit=sounds.slice(i+1).find(t=>t[2]==='sunHit3'||t[5]==='solarPing')
        if(hit)fade=',afade=t=out:st='+((hit[1]-tick)/60)+':d=0.012'
    }
    stack.push('['+(i+1)+':a]anull'+trim+',asetrate='+Math.round(pitch*44100)+',aresample=44100,volume='+gain+fade+
        ',adelay='+Math.round(44100*tick/60)+'S,apad=whole_len='+samples+out)
}
// Resample one continuously running loop per ID. The audio path is driven
// only by the frame gain and pitch values captured from FirePeaFX.
const air=fs.readFileSync('Audio-V200/sunFlight.wav')
const start=air.indexOf('data')+8,n=(air.length-start)/2
const bed=new Float32Array(samples),tracks=new Map()
const read=i=>air.readInt16LE(start+2*(i%n))/32768
for(const [,stamp,id,g,p] of capture.matchAll(/^SUNWIND (\d+) (\d+) ([^\s]+) ([^\s]+)/gm)){
  if(!tracks.has(id))tracks.set(id,[])
  tracks.get(id).push({offset:+stamp*735,gain:+g,pitch:+p})
}
if(!tracks.size)throw Error('No airborne projectiles recorded')
for(const track of tracks.values()){
  let phase=0
  const last=track.at(-1)
  track.push({...last,offset:last.offset+1470},{...last,gain:0,offset:last.offset+1470+970})
  for(let i=0;i+1<track.length;i++){
    const a=track[i],b=track[i+1],len=b.offset-a.offset
    for(let j=0;j<len&&a.offset+j<samples;j++){
      const k=j/len,d=Math.floor(phase),q=phase-d
      const val=read(d)*(1-q)+read(d+1)*q
      bed[a.offset+j]+=val*(a.gain+(b.gain-a.gain)*k)
      phase+=a.pitch+(b.pitch-a.pitch)*k
    }
  }
}
const srcBed=dir+'air.f32'
fs.writeFileSync(srcBed,Buffer.from(bed.buffer))
args.push('-f','f32le','-ar','44100','-ac','1','-i',srcBed)
sources.push('['+(sounds.length+1)+':a]')
console.log('Continuous flight tracks',tracks.size)
stack.push(sources.join('')+'amix=inputs='+sources.length+':duration=shortest:dropout_transition=0,volume='+sources.length+',alimiter=limit=0.92:attack=1:release=32,volume=0.89,atrim=end_sample='+samples+',afade=t=out:st='+(isolated?'11.416:d=0.044':'10.81:d=0.119')+'[a]')
if(listen||isolated)args.push('-filter_complex',stack.join(';'),'-map','[a]','-ss','8.56','-vn','-ar','44100',isolated?'FirePea-Impact-V200.wav':dir+'audition.wav')
else args.push('-filter_complex',stack.join(';'),'-map','0:v','-map','[a]','-c:v','copy','-c:a','aac','-b:a','160k','-movflags','+faststart','FirePea-V200.mp4')
cp.execFileSync(ff,args,{stdio:'inherit'})
console.log('Mixed',sources.length,'SFX cues for',frames,'frames')
