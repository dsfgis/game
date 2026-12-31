// Render the actual transforms and cue times logged by studio-serpent-v115.spec.luau.
// Replay the 16:9 gameplay camera. Lighting, labels and turf are review aids.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {spawn,execFileSync}=require('node:child_process'),{once}=require('node:events')
module.exports=async function({templates,readPart,frame,save,W,H}){
  const frames=[],cues=[],stats=[],panels=[],index=new Map()
  const drake=process.argv.includes('--drake')
  const basename=drake?'studio-drake':'studio-serpent-visual'
  const log=fs.readFileSync(basename+'.v115.log','utf8').split(/\r?\n/)
  const charge=drake && log.find(x=>x.startsWith('DRAKE115 '))?.split(' ').slice(1,5).map(Number)
  if(drake)assert.ok(charge && charge[0]===5 && charge[3]>charge[2] && charge[2]>charge[1])
  for(const line of log){
    if(line.startsWith("SERPENTPASS 1 ")||line.startsWith("DRAKE115 "))break
    if(line.startsWith('CAST115 ')){
      const [,k,,,l,heals,heat,hp,target,on,cx,cy,cz,dist]=line.split(' ')
      const cam=[+cx,+cy,+cz,+dist,0,.726,.69]
      assert.ok(cam.every(Number.isFinite)&&cam[3]>0,'camera '+k)
      stats[+k]={cam}
      const label=drake?'强化攻击':k>=405?'焚天龙陨':l==5?'赤金追击  5/5':'炎龙逐珠  '+l+'/5'
      const sub=drake?(k>=charge[3]?'撞墙爆炎':k>=charge[2]?'龙首贯穿':k>=charge[1]?'收翼冲锋':heat==100?'展翼蓄力':'能量 '+heat+'%'):
        k>=524?'本场已用':k>=481?'火坑余烬':k>=462?'龙尾引爆':k>=450?'龙首破地':k>=438?'俯冲':k>=435?'翻身蓄力':k>=431?'落点锁定':k>=405?'环绕追猎':heals==3?'回复已用完':'回复 '+heals+'/3  ·  能量 '+heat+'%'
      const key=['EmberSerpent',0,label,sub,on==='true'?'66efb9':'ff9948',l==5?'ffda61':'fff1c7',Math.ceil((450-k)/450*12)].join('|')
      if(!index.has(key))index.set(key,index.size)
      panels[+k]=index.get(key)
    }
    const cue=/^CUE115 (\d+) Cue_(\S+) (\S+) (\S+)$/.exec(line)
    if(cue)cues.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const row=/^FIRE115 (\d+(?:\.5)?) (.+)$/.exec(line)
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
  assert.equal(frames.length,drake?396:529)
  assert.ok(log.some(x=>x.startsWith('SerpentCheck PASS ')))
  const dir=drake?'.v115-drake':'.v115-tools'
  fs.mkdirSync(dir,{recursive:true})
  fs.writeFileSync(dir+'/dragon.txt',[...index.keys()].join('\n'))
  execFileSync('pwsh.exe',['-NoProfile','-File','render-drone-controls.ps1','-Atlas',dir+'/dragon'],{windowsHide:true,stdio:'inherit'})
  const atlas=fs.readFileSync(dir+'/dragon.bgra')
  function render(k){
    const pixels=frame(templates,frames[k],stats[k].cam)
    for(let v=0;v<80;v++)for(let u=0;u<266;u++){
      const p=((v+H-95)*W+u+22)*3,b=((panels[k]*80+v)*266+u)*4,a=atlas[b+3]/255
      if(a)for(let n=0;n<3;n++)pixels[p+n]=Math.round(a*atlas[b+2-n]+(1-a)*pixels[p+n])
    }
    return pixels
  }
  if(drake){
    save('V115-Drake.png',render(charge[1]-6),W,H)
    save('V115-Strike.png',render(charge[2]+10),W,H)
  }else{
    save('V115-Orbit.png',render(426),W,H)
    save('V115-Impact.png',render(448),W,H)
    save('V115-Contact.png',render(453),W,H)
    save('V115-Spread.png',render(469),W,H)
    save('V115-Embers.png',render(486),W,H)
  }
  for(const k of drake?Array.from({length:30},(_,i)=>charge[1]-24+3*i):[298,304,308,311,313,315,318,322,327,331,336,341,346,352,405,409,412,416,419,422,425,428,430,432,434,435,436,437,438,439,441,443,446,449,450,453,456,459,461,463,465,467,469,471,474,478,490,504,528]){
    if(process.argv.includes('--preview')&&frames[k])save(dir+'/cast'+k+'.png',render(k),W,H)
  }
  if(process.argv.includes('--preview'))return
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const slow=drake||!frames[0]||process.argv.includes('--slow')
  const start=drake?198:slow?405:0,step=slow&&!drake ? .5 : 1,end=drake?396:slow?510:frames.length
  const target=drake?'V115-Drake-Slow.mp4':slow?'V115-Dragonfall-Slow.mp4':'V115-Serpent.mp4'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,'-framerate','30','-i','pipe:0']
  const filters=[],channels=[]
  for(const [k,name,rate,gain] of cues){
    if(slow&&(k<start||k>=end))continue
    const n=channels.length+1,bank=name.endsWith('Torch')?78:name==='crack'?45:41
    args.push('-i','Audio-V'+bank+'/'+name+'.wav')
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate*(slow ? .76 : 1))+
      ',aresample=44100,volume='+gain+',adelay='+Math.round(1000*(k-start)/(30*step))+',apad,atrim=duration=18[s'+n+']')
    channels.push('[s'+n+']')
  }
  assert(channels.length>=(slow?4:10))
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*.89)+',alimiter=limit=0.85:level=0[a]')
  args.push('-filter_complex',filters.join(';'),'-map','0:v','-map','[a]','-c:a','aac','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart',target)
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  for(let k=start;k<end;k+=step){
    assert(frames[k]&&stats[k],'missing frame '+k)
    if(!job.stdin.write(Buffer.from(render(k))))await once(job.stdin,'drain')
  }
  job.stdin.end()
  assert.equal((await done)[0],0)
  console.log("PASS encoded",target,(end-start)/step,"frames,",channels.length,"audio cues")
}
