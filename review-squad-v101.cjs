// node review-v85.cjs --squad101. Normal speed, a closer half-speed replay,
// then a separate gold KO using the production finale's camera samples.
const fs=require('node:fs'), assert=require('node:assert/strict')
const {spawn}=require('node:child_process'), {once}=require('node:events')
module.exports=async function({version=101,templates,readPart,frame,save,W,H}){
  const frames=[],cues=[],finale=[],cameraTrack=[],finishCues=[]
  const prefix='V'+version+'-'
  const lines=fs.readFileSync(version===115?'studio-squad.v115.log':'offline-squad.v101.log','utf8').split(/\r?\n/)
  if(version===115)assert(lines.some(s=>s.startsWith('SquadCheck PASS ')))
  for(const line of lines){
    if(line.startsWith('SquadCheck PASS '))break
    const cue=/^CUE101 (\d+) Cue_(\w+) (\S+) (\S+)$/.exec(line)
    if(cue)cues.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const fx=/^ENDCUE101 (\d+) Cue_(\w+) (\S+) (\S+)$/.exec(line)
    if(fx)finishCues.push([+fx[1],fx[2],+fx[3],+fx[4]])
    const cam=/^ENDCAM101 (\d+) (.+)$/.exec(line)
    if(cam)cameraTrack[+cam[1]]=cam[2].split(' ').map(Number)
    const row=/^(?:PEA|END)101 (\d+) (.+)$/.exec(line)
    if(!row)continue
    const track=line.startsWith('END')?finale:frames
    const list=track[+row[1]]??=[]
    for(const part of row[2].trim().split(';')){
      let [kind,name,color,...values]=part.split(' ')
      if(name==='LawnBlade'||name==='LeafBit'){kind='Turf';name='Leaf'}
      if(name==='JuiceDrop'||name==='PulpLobe'){kind='Turf';name='Pear'}
      list.push(readPart(kind,name,color,values))
    }
  }
  assert.equal(frames.length,91)
  assert.equal(finale.length,100)
  assert.equal(cameraTrack.length,100)
  assert(cues.length>20)
  for(const sample of frames)assert(sample?.length>0)
  const ease=x=>{const t=Math.max(0,Math.min(x,1));return t*t*(3-2*t)}
  function render(k,close){
    const t=close?ease((k-42)/24):0
    const camera=close?[.65+2.97*t,1.38+.70*t,.5+1.08*t,23.45-9*t,0,.69,Math.sqrt(1-.69**2)]:
      [.45,1.24,.4,25.6-1.5*ease(k/32),0,.726,Math.sqrt(1-.726**2)]
    return frame(templates,frames[k],camera)
  }
  save(prefix+'Squad.png',render(59,false),W,H)
  save(prefix+'Convergence.png',render(51,false),W,H)
  save(prefix+'Finale.png',frame(templates,finale[80],cameraTrack[80]),W,H)
  if(version===115)save(prefix+'SeedFan.png',render(68,true),W,H)
  if(process.argv.includes('--preview')){
    for(const i of [20,44,55,65,76])save('.v99-tools/finale101-'+i+'.png',frame(templates,finale[i],cameraTrack[i]),W,H)
    return
  }
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,
    '-framerate','30','-i','pipe:0']
  const filters=[],channels=[]
  for(const take of [0,1,2])for(const [k,name,rate,gain] of take===2?finishCues:cues){
    const time=take===2?frames.length+144+k:take===1?frames.length+2*(k-10):k
    const delay=Math.round(1000*time/30)
    const n=channels.length+1
    const bank=name==='melonLift'?59:name==='crack'?45:41
    args.push('-i','Audio-V'+bank+'/'+name+'.wav')
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate*(take===1?.81:1))+
      ',aresample=44100,volume='+(gain*(take===1?.77:1))+',adelay='+delay+',apad,atrim=duration=12[s'+n+']')
    channels.push('[s'+n+']')
  }
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*1.46)+',alimiter=limit=0.9[a]')
  args.push('-filter_complex',filters.join(';'),'-map','0:v','-map','[a]','-c:a','aac','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart',prefix+'Squad.mp4')
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  async function put(pixels){if(!job.stdin.write(pixels))await once(job.stdin,'drain')}
  for(let i=0;i<frames.length;i++)await put(Buffer.from(render(i,false)))
  for(let i=10;i<82;i++){const pixels=Buffer.from(render(i,true));await put(pixels);await put(pixels)}
  for(let i=0;i<finale.length;i++)await put(Buffer.from(frame(templates,finale[i],cameraTrack[i])))
  job.stdin.end()
  assert.equal((await done)[0],0)
  console.log('PASS V'+version+' Squad: 91 full-speed frames, 72 half-speed samples and a 100-frame gold KO')
}
