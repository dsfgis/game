// node review-v85.cjs --rain107 [--preview]
// Project the sampled court rigs, fruit, puddles and HUD from the same Studio pass.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {spawn,execFileSync}=require('node:child_process'),{once}=require('node:events')
module.exports=async function({version=107,templates,readPart,frame,save,W,H}){
  const frames=[],cues=[],panels=[],index=new Map(),kicks=[],labels=[]
  const prefix='V'+version+'-'
  const skies=[]
  const studio=fs.readFileSync('studio-rain.v'+version+'.log','utf8').split(/\r?\n/)
  const start=studio.indexOf('KICK107 0 0 0'),end=studio.findIndex(line=>line.startsWith('RAINPASS 1 local'))
  assert(start>=0&&end>start&&studio.some(line=>line.startsWith('RainCheck PASS')))
  const sample=studio.slice(start,end)
  for(const line of sample){
    if(line.startsWith('SKY107 ')){
      const [,k,grade,pull]=line.split(' ')
      skies[+k]=[+grade,+pull]
    }
    const kick=/^KICK107 (\d+) (\S+) (\S+)$/.exec(line)
    if(kick)kicks[+kick[1]]=[+kick[2],+kick[3]]
    const caption=/^TEXT107 (\d+) (.+)$/.exec(line)
    if(caption){
      const [text,color,font,alpha,x,y,z,dx,dy]=caption[2].split('|')
      const key=['Billboard',font,text,'',color].join('|')
      if(!index.has(key))index.set(key,index.size)
      const list=labels[+caption[1]]??=[]
      list.push([index.get(key),1-Number(alpha),+x,+y,+z,+dx,+dy])
    }
    const button=/^BAR107 (\d+) (.+)$/.exec(line)
    if(button){
      const k=+button[1],row=button[2]
      if(!index.has(row))index.set(row,index.size)
      const list=panels[k]??=[]
      list.push([Math.round(W*Number(row.split('|')[1]))-2,index.get(row)])
    }
    const cue=/^CUE107 (\d+) Cue_(\w+) (\S+) (\S+)$/.exec(line)
    if(cue)cues.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const row=/^RAIN107 (\d+) (.+)$/.exec(line)
    if(!row)continue
    const list=frames[+row[1]]??=[]
    for(const part of row[2].trim().split(';')){
      let [kind,name,color,...values]=part.split(' ')
      if(name==='LawnBlade'||name==='LeafBit'){kind='Turf';name='Leaf'}
      if(name==='JuiceDrop'||name==='PulpLobe'){kind='Turf';name='Pear'}
      if(/^Skid\d+$/.test(name))name='Shard'
      const drawCall=readPart(kind,name,color,values)
      if(['Ripple','Plume','Arc','Star'].includes(name))drawCall[3]=1.18
      list.push(drawCall)
    }
  }

  assert.equal(frames.length,191)
  for(const sample of frames)assert(sample?.length>0)
  assert.equal(cues.filter(row=>row[1]==='melonSmash').length,11)
  assert.ok(labels.filter(Boolean).length>=60)
  fs.mkdirSync('.v107-tools',{recursive:true})
  fs.writeFileSync('.v107-tools/rain.txt',Array.from(index.keys()).join('\n'))
  execFileSync('pwsh.exe',['-NoProfile','-File','render-drone-controls.ps1','-Atlas','.v107-tools/rain'],{windowsHide:true,stdio:'inherit'})
  const atlas=fs.readFileSync('.v107-tools/rain.bgra')
  assert.equal(atlas.length,index.size*266*80*4)
  function render(k,close=false){
    const [x,z]=kicks[k]
    const u=Math.max(0,Math.min(1,(k-115)/29)),plunge=u*u*(3-2*u)
    const camera=close?[7.32+plunge+x,5.26-3.76*plunge,3.4+z,22.55-2.73*plunge,0,.73,Math.sqrt(1-.73**2)]:
      [.86+x,3.18,2.83+z,27.45,0,.724,Math.sqrt(1-.724**2)]
    const [grade,pull]=skies[k]
    camera[3]*=1+pull
    const pixels=frame(templates,frames[k],camera)
    // Approximate the camera-local correction logged by Studio, before HUD.
    if(grade>0){
      const scale=[205,218,245].map(c=>1+(c/255-1)*grade)
      for(let i=0;i<pixels.length;i++){
        const v=((pixels[i]-127)*(1+.13*grade)+127-17.34*grade)*scale[i%3]
        pixels[i]=Math.max(0,Math.min(255,v))
      }
    }
    assert.equal(panels[k].length,1)
    function stamp(x,y,id,opacity){
      for(let v=0;v<80;v++)for(let u=0;u<266;u++){
        if(y+v<0||y+v>=H||x+u<0||x+u>=W)continue
        const p=((y+v)*W+x+u)*3,b=((id*80+v)*266+u)*4,a=atlas[b+3]*opacity/255
        if(a)for(let n=0;n<3;n++)pixels[p+n]=Math.round(a*atlas[b+2-n]+(1-a)*pixels[p+n])
      }
    }
    // Same eye, lens and up vector as frame(). SizeOffset is in GUI units.
    for(const [id,alpha,px,py,pz,dx,dy] of labels[k]||[]){
      const [cx,cy,cz,dist,,ey,ez]=camera
      const f=H*.5/Math.tan(Math.PI*.1)/Math.max(1,dist-(py-cy)*ey-(pz-cz)*ez)
      const left=Math.round(W*.5+(px-cx)*f+dx-133)
      const top=Math.round(H*.5-((py-cy)*ez-(pz-cz)*ey)*f-dy-40)
      stamp(left,top,id,alpha)
    }
    for(const [x,id] of panels[k])stamp(x,621,id,1)
    return pixels
  }
  save(prefix+'Shower.png',render(63),W,H)
  save(prefix+'King.png',render(130,true),W,H)
  save(prefix+'Splash.png',render(141,true),W,H)
  save(prefix+'Launch.png',render(21),W,H)
  save(prefix+'Break.png',render(135,true),W,H)
  save(prefix+'Heavy.png',render(91),W,H)
  save(prefix+'Ground.png',render(164,true),W,H)
  if(process.argv.includes('--preview')){
    for(const k of [0,19,39,45,49,63,72,82,88,109,126,130,137,144,158])save('.v107-tools/rain'+k+'.png',render(k),W,H)
    return
  }
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,
    '-framerate','30','-i','pipe:0']
  const intro=10,filters=[],channels=[],takes=[[0,frames.length,1,intro],[108,175,2,frames.length+intro]]
  const count=frames.length+intro+2*(175-108)
  for(const [first,last,repeat,start] of takes)for(const [k,name,rate,gain] of cues){
    if(k<first||k>=last)continue
    const n=channels.length+1,bank=name.startsWith('drone')?105:name.startsWith('melon')?59:name==='crack'?45:41
    args.push('-i','Audio-V'+bank+'/'+name+'.wav')
    const at=start+(k-first)*repeat
    const speed=repeat===2 ? .91 : 1
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate*speed)+
      ',aresample=44100,volume='+gain+',adelay='+Math.round(1000*at/30)+',apad,atrim=duration='+(1+count/30)+'[s'+n+']')
    channels.push('[s'+n+']')
  }

  const gain=.92
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*gain)+',alimiter=limit=0.82:level=0[a]')
  args.push('-filter_complex',filters.join(';'),'-map','0:v','-map','[a]','-c:a','aac','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart',prefix+'Rain.mp4')
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  for(const [first,last,repeat] of takes)for(let i=first;i<last;i++){
    const pixels=Buffer.from(render(i,repeat===2))
    for(let j=0;j<(i===0?1+intro:repeat);j++){
      if(!job.stdin.write(pixels))await once(job.stdin,'drain')
    }
  }
  job.stdin.end()
  assert.equal((await done)[0],0)
  console.log('PASS V'+version+' rain',count,'frames,',channels.length,'audio cues')
}
