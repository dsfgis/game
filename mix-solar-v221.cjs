// Review mix driven by the 60 Hz route (Studio or offline), including repeated cues.
// The client plays its own pooled sources with distance and dynamic ducking.
const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path')
const ff=process.env.FFMPEG||path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const dir='work/FirePea221/'
const extended=process.argv.includes('--hold')
const focus=process.argv.includes('--charge-219')?219:process.argv.includes('--charge-221')?221:null
const version=focus||221
const raw=fs.readFileSync(focus?'work/FirePea'+version+'/studio-frames.log':process.env.SOLAR_CAPTURE||dir+'studio-frames.log','utf8')
const pressure=version===219?'.855+.086*cos(2*PI*t/.48)+.046*sin(t*4.83)+.013*sin(t*13.21)':'.882+.062*cos(t*3.77)+.038*sin(t*5.43)+.013*sin(t*9.76)'
// Solo the first complete charge and let both versions hold for an extra
// 246 simulation steps. Leave the two thresholds and their real seeks intact.
function solo(src){
 const voices=src.split(/\r?\n/).filter(s=>/^SUNCUE (202|260|320|324) /.test(s))
 if(voices.length!==6)throw Error('Unexpected charge sequence')
 return voices.map(s=>s.replace(/^SUNCUE (\d+)/,(_,t)=>'SUNCUE '+(+t-196+(+t===324?246:0)))).join('\n')
}
// For the optional audio-only hold demonstration keep the final charge for
// another 4.1 s. Move the shot and all its flight samples by the same amount.
const capture=focus?solo(raw):extended ? raw.replace(/^(SUNCUE|SUNWIND) ([0-9]+) /gm,
    (line,key,t)=>+t<598?line:key+' '+(+t+246)+' ') : raw
const sounds=[...capture.matchAll(/^SUNCUE (\d+) (\w+) ([\d.]+) ([\d.]+) (\w+)(?: ([\d.eE+-]+))?/gm)]
const listen=!!focus||extended||process.argv.includes('--listen')
const isolated=process.argv.includes('--combo')
const args=['-hide_banner','-loglevel','error','-y','-i','work/FirePea217/silent.mp4']
if(listen||isolated)args.push('-f','lavfi','-i','color=black:s=16x16:d=11')
if(listen||isolated)args.splice(4,2)
const stack=[],sources=[],frames=focus?198:extended?489:366,samples=focus?frames*1470:frames*1470+(listen||isolated?26460:0)
if(!sounds.length)throw Error('No captured sound cues')
for (const [i,[,tick,key,gain,pitch,slot,seek]] of sounds.entries()){
    const ver=key.startsWith("sun")?version:41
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
    if(['sunDraw','sunHold','sunStep','sunRush','sunLatch'].includes(key)){
        const next=sounds.slice(i+1).find(t=>['solarFire','solarReady','solarImpact','solarPing','solarIntake','solarSalvo'].includes(t[5]))
        if(next)fade=',afade=t=out:st='+Math.max((key==='sunStep'||key==='sunLatch')?.048:0,(next[1]-tick)/60)+':d='+(key==='sunHold'?.010:key==='sunRush'?.016:.012)
        if(key==='sunHold'){
            const length=Math.ceil(44100*((next?next[1]:samples/735)-tick)/60)+441
            const hold=fs.readFileSync(input),period=hold.readUInt32LE(hold.indexOf('data')+4)/2
            fade=",aloop=loop="+Math.ceil(length/period)+":size="+period+",atrim=end_sample="+length+",aeval='val(0)*("+pressure+")*min(1,t/0.095)^2*(3-2*min(1,t/0.095))':c=mono"+fade
        }
    }
    if(slot==='solarFire'){
    const stop=sounds.slice(i+1).find(s=>s[5]==='solarPing'||s[5]==='solarImpact')
    if(stop&&stop[1]-tick<8)fade=",aeval='val(0)*(1-0.88*clip((t-"+((stop[1]-tick)/60)+")/0.018,0,1))':c=mono"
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
const air=fs.readFileSync('Audio-V'+version+'/sunFlight.wav')
const start=air.indexOf('data')+8,n=(air.length-start)/2
const bed=new Float32Array(samples),tracks=new Map()
const read=i=>air.readInt16LE(start+2*(i%n))/32768
for(const [,stamp,id,g,p] of capture.matchAll(/^SUNWIND (\d+) (\d+) ([^\s]+) ([^\s]+)/gm)){
  if(!tracks.has(id))tracks.set(id,[])
  tracks.get(id).push({offset:+stamp*735,gain:+g,pitch:+p})
}
if(!tracks.size&&!focus)throw Error('No airborne projectiles recorded')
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
const srcBed=dir+(focus?'charge-'+version+'.f32':extended?'hold-air.f32':'air.f32')
fs.writeFileSync(srcBed,Buffer.from(bed.buffer))
args.push('-f','f32le','-ar','44100','-ac','1','-i',srcBed)
sources.push('['+(sounds.length+1)+':a]')
console.log('Continuous flight tracks',tracks.size)
stack.push(sources.join('')+'amix=inputs='+sources.length+':duration=shortest:dropout_transition=0,volume='+sources.length+',alimiter=limit=0.92:attack=1:release=32,volume=0.89,atrim=end_sample='+samples+',afade=t=out:st='+((samples/44100-.124).toFixed(3)+':d=0.119')+'[a]')
if(listen||isolated)args.push('-filter_complex',stack.join(';'),'-map','[a]','-ss',isolated?'9.8':'0','-vn','-ar','44100',focus?dir+'solo-'+version+'.wav':isolated?'FirePea-Impact-V221.wav':extended?'FirePea-Hold-V221.wav':'FirePea-Charge-V221.wav')
else args.push('-filter_complex',stack.join(';'),'-map','0:v','-map','[a]','-c:v','copy','-c:a','aac','-b:a','160k','-movflags','+faststart','FirePea-V221.mp4')
cp.execFileSync(ff,args,{stdio:'inherit'})
console.log('Mixed',sources.length,'SFX cues for',frames,'frames')
