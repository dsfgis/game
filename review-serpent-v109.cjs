// Render the actual transforms and cue times logged by studio-serpent.spec.luau.
// The inset, lighting, labels and ground projection are local review aids.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {spawn,execFileSync}=require('node:child_process'),{once}=require('node:events')
module.exports=async function({templates,readPart,frame,save,W,H}){
  const frames=[],cues=[],stats=[],panels=[],index=new Map()
  const log=fs.readFileSync('studio-serpent-visual.v109.log','utf8').split(/\r?\n/)
  for(const line of log){
    if(line.startsWith("SERPENTPASS 1 "))break
    if(line.startsWith('CAST109 ')){
      const [,k,x,z,l,heals,heat,hp,target,on]=line.split(' ')
      stats[+k]={x:+x,z:+z,l:+l,heals:+heals,heat:+heat,hp:+hp,target:+target}
      const label=l<0?'炎龙离场':l==5?'赤金炎龙  5/5':'炎龙逐珠  '+l+'/5'
      const sub=l<0?'本场已用':heals==3?'回复已用完':'回复 '+heals+'/3  ·  能量 '+heat+'%'
      const key=['EmberSerpent',0,label,sub,on==='true'?'66efb9':'ff9948',l==5?'ffda61':'fff1c7',Math.ceil((450-k)/450*12)].join('|')
      if(!index.has(key))index.set(key,index.size)
      panels[+k]=index.get(key)
    }
    const cue=/^CUE109 (\d+) Cue_(\S+) (\S+) (\S+)$/.exec(line)
    if(cue)cues.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const row=/^FIRE109 (\d+) (.+)$/.exec(line)
    if(!row)continue
    const list=frames[+row[1]]??=[]
    for(const part of row[2].trim().split(';')){
      let [kind,name,color,...values]=part.split(' ')
      if(name==='LawnBlade'||name==='LeafBit'){kind='Turf';name='Leaf'}
      if(name==='JuiceDrop'||name==='PulpLobe'){kind='Turf';name='Pear'}
      const call=readPart(kind,name,color,values)
      if(/(Flame|FireMote|SerpentPearl|SerpentCurrent)/.test(name))call[3]=1.18
      list.push(call)
    }
  }
  assert.equal(frames.length,508)
  assert.ok(log.some(x=>x.startsWith('SerpentCheck PASS ')))
  const dir='.v109-tools'
  fs.mkdirSync(dir,{recursive:true})
  fs.writeFileSync(dir+'/dragon.txt',[...index.keys()].join('\n'))
  execFileSync('pwsh.exe',['-NoProfile','-File','render-drone-controls.ps1','-Atlas',dir+'/dragon'],{windowsHide:true,stdio:'inherit'})
  const atlas=fs.readFileSync(dir+'/dragon.bgra')
  const head=k=>frames[k].find(([id])=>id==='Torch_SerpentBlaze')?.[1]
  function render(k,portrait=false){
    const {x,z}=stats[k]
    const m=head(k)
    const cam=portrait&&m?[m[3]+1.13+x,1.79,m[11]-1.25+z,18.4,0,.74,Math.sqrt(1-.74**2)]:[x,1.66,1.83+z,33.9,0,.80,.60]
    const pixels=frame(templates,frames[k],cam)
    if(!portrait){
      for(let v=0;v<80;v++)for(let u=0;u<266;u++){
        const p=((v+H-95)*W+u+22)*3,b=((panels[k]*80+v)*266+u)*4,a=atlas[b+3]/255
        if(a)for(let n=0;n<3;n++)pixels[p+n]=Math.round(a*atlas[b+2-n]+(1-a)*pixels[p+n])
      }
    }
    return pixels
  }
  save('V109-Serpent.png',render(275),W,H)
  save('V109-Twin.png',render(356),W,H)
  save('V109-Golden.png',render(438,true),W,H)
  for(const k of [45,73,89,113,125,148,171,182,196,199,217,254,275,291,315,347,356,375,389,397,405,417,426,438]){
    if(process.argv.includes('--preview'))save(dir+'/cast'+k+'.png',render(k),W,H)
  }
  if(process.argv.includes('--preview'))return
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,'-framerate','30','-i','pipe:0']
  const filters=[],channels=[]
  for(const [k,name,rate,gain] of cues){
    const n=channels.length+1,bank=name.endsWith('Torch')?78:41
    args.push('-i','Audio-V'+bank+'/'+name+'.wav')
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate)+
      ',aresample=44100,volume='+gain+',adelay='+Math.round(1000*k/30)+',apad,atrim=duration=17[s'+n+']')
    channels.push('[s'+n+']')
  }
  assert(channels.length>=10)
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*.89)+',alimiter=limit=0.85:level=0[a]')
  args.push('-filter_complex',filters.join(';'),'-map','0:v','-map','[a]','-c:a','aac','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart','V109-Serpent.mp4')
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  for(let k=0;k<frames.length;k++){
    if(!job.stdin.write(Buffer.from(render(k))))await once(job.stdin,'drain')
  }
  job.stdin.end()
  assert.equal((await done)[0],0)
  console.log("PASS encoded",frames.length,"frames,",channels.length,"audio cues")
}
