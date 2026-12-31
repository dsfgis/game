// node review-v85.cjs --drones102 [--preview]
const fs=require('node:fs'),assert=require('node:assert/strict')
const {spawn,execFileSync}=require('node:child_process'),{once}=require('node:events')
module.exports=async function({version=102,templates,readPart,frame,save,W,H}){
  const frames=[],cues=[],panels=[],index=new Map(),kicks=[],labels=[]
  const prefix='V'+version+'-'
  const offline=version===115?[]:fs.readFileSync('offline-drones.v'+version+'.log','utf8').split(/\r?\n/)
  let sample=offline
  if(version===115||version>=103&&process.argv.includes('--studio')){
    const studio=fs.readFileSync('studio-drones.v'+version+'.log','utf8').split(/\r?\n/)
    const start=studio.indexOf('KICK103 0 0 0'),end=studio.indexOf('DRONEPASS 1 local')
    assert(start>=0&&end>start&&studio.some(line=>line.startsWith('DroneCheck PASS')))
    // Studio can mirror client output in the server log. Use one pass only.
    sample=studio.slice(start,end).concat(offline.filter(line=>line.startsWith('CUE101 ')))
  }
  for(const line of sample){
    const kick=/^KICK103 (\d+) (\S+) (\S+)$/.exec(line)
    if(kick)kicks[+kick[1]]=[+kick[2],+kick[3]]
    const caption=/^TEXT104 (\d+) (.+)$/.exec(line)
    if(caption){
      const [text,color,font,alpha,x,y,z,dx,dy]=caption[2].split('|')
      const key=['Billboard',font,text,'',color].join('|')
      if(!index.has(key))index.set(key,index.size)
      const list=labels[+caption[1]]??=[]
      list.push([index.get(key),1-Number(alpha),+x,+y,+z,+dx,+dy])
    }
    const button=/^BAR102 (\d+) (.+)$/.exec(line)
    if(button){
      const k=+button[1],row=button[2]
      if(!index.has(row))index.set(row,index.size)
      const list=panels[k]??=[]
      list.push([Math.round(W*Number(row.split('|')[1]))-2,index.get(row)])
    }
    const cue=/^CUE101 (\d+) Cue_(\w+) (\S+) (\S+)$/.exec(line)
    if(cue)cues.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const row=/^POD102 (\d+) (.+)$/.exec(line)
    if(!row)continue
    const list=frames[+row[1]]??=[]
    for(const part of row[2].trim().split(';')){
      let [kind,name,color,...values]=part.split(' ')
      if(name==='LawnBlade'||name==='LeafBit'){kind='Turf';name='Leaf'}
      if(name==='JuiceDrop'||name==='PulpLobe'){kind='Turf';name='Pear'}
      list.push(readPart(kind,name,color,values))
    }
  }
  assert.equal(frames.length,version>=105?331:247)
  if(version>=103)assert.equal(kicks.length,frames.length)
  for(const sample of frames)assert(sample?.length>0)
  assert(cues.length>=18)
  if(version>=104)assert.ok(labels.filter(Boolean).length>=60)
  fs.writeFileSync('.v99-tools/dials102.txt',Array.from(index.keys()).join('\n'))
  execFileSync('pwsh.exe',['-NoProfile','-File','render-drone-controls.ps1'],{windowsHide:true,stdio:'inherit'})
  const atlas=fs.readFileSync('.v99-tools/dials102.bgra')
  assert.equal(atlas.length,index.size*266*80*4)
  function render(k,close=false){
    const [x,z]=version>=103?kicks[k]:[0,0]
    const camera=close?[.23+x,4.27,1.41+z,24.8,0,.53,Math.sqrt(1-.53**2)]:
      [.29+x,3.75,1.35+z,27.2,0,.69,Math.sqrt(1-.69**2)]
    const pixels=frame(templates,frames[k],camera)
    assert.equal(panels[k].length,k<9?1:3)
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
  save(prefix+'Flight.png',render(32),W,H)
  save(prefix+'Ice.png',render(84),W,H)
  save(prefix+'Airstrike.png',render(version>=104?128:version===103?131:129),W,H)
  save(prefix+'Blast.png',render(version>=104?137:139),W,H)
  save(prefix+'Combo.png',render(version>=105?280:version===104?216:version===103?187:184),W,H)
  if(version>=105)save(prefix+'Cooldown.png',render(105),W,H)
  if(version>=104){
    save(prefix+'IceFire.png',render(version>=105?259:193),W,H)
    save(prefix+'Freeze.png',render(101),W,H)
    save(prefix+(version===115?'BlastGround.png':'Ground.png'),render(version>=105?194:171),W,H)
  }
  if(process.argv.includes('--preview')){
    for(const i of [21,67,71,75,76,77,80,121,127,132,133,134,136,139,184,193,199,205])save('.v99-tools/pod'+version+'-'+i+'.png',render(i),W,H)
    if(version>=103)for(const i of [67,74,83,122,130,138])save('.v99-tools/dive'+version+'-'+i+'.png',render(i,true),W,H)
    return
  }
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,
    '-framerate','30','-i','pipe:0']
  // Hold the opening control briefly so its E binding can be read.
  const intro=27,filters=[],channels=[],takes=[[0,frames.length,1,intro]]
  let count=frames.length+intro
  if(version>=103)for(const [first,last] of (version>=105?[[68,112],[123,161],[248,306]]:version===104?[[69,113],[119,151],[184,233]]:[[55,96],[108,155]])){
    takes.push([first,last,2,count])
    count+=2*(last-first)
  }
  for(const [first,last,repeat,start] of takes)for(const [k,name,rate,gain] of cues){
    if(k<first||k>=last)continue
    const n=channels.length+1,bank=name.startsWith('drone')?105:name.startsWith('melon')?59:name==='crack'?45:41
    args.push('-i','Audio-V'+bank+'/'+name+'.wav')
    const at=start+(k-first)*repeat
    const speed=repeat===2 && version<105 ? .84 : 1
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate*speed)+
      ',aresample=44100,volume='+gain+',adelay='+Math.round(1000*at/30)+',apad,atrim=duration='+(1+count/30)+'[s'+n+']')
    channels.push('[s'+n+']')
  }
  const gain=version>=105?1:1.48
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*gain)+',alimiter=limit=0.82:level=0[a]')
  args.push('-filter_complex',filters.join(';'),'-map','0:v','-map','[a]','-c:a','aac','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart',prefix+'Drones.mp4')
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
  console.log('PASS V'+version+' drones',count,'frames,',channels.length,'audio cues')
}
