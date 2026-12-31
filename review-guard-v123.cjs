// node review-v85.cjs --guard123
// The camera, meshes, poses and audio cues come from the Studio capture.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {spawn,execFileSync}=require('node:child_process'),{once}=require('node:events')
module.exports=async function({templates,readPart,frame,save,W,H}){
  const frames=[],cam=[],sounds=[]
  const log=fs.readFileSync('studio-nutfx.v123.log','utf8').split(/\r?\n/)
  for(const line of log){
    if(line.startsWith('CAM123 ')){
      const [,k,...pose]=line.split(' ')
      cam[+k]=pose.map(Number)
    }
    const cue=/^CUE123 (\d+) Cue_(\S+) (\S+) (\S+)$/.exec(line)
    if(cue)sounds.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const record=/^COLD123 (\d+) (.+)$/.exec(line)
    if(!record)continue
    const group=frames[+record[1]]??=[]
    for(const segment of record[2].trim().split(';')){
      let [id,name,color,...args]=segment.split(' ')
      if(name==='LawnBlade'||name==='LeafBit'){id='Turf';name='Leaf'}
      if(name==='JuiceDrop'||name==='PulpLobe'){id='Turf';name='Pear'}
      const call=readPart(id,name,color,args)
      assert(templates[call[0]],call[0])
      group.push(call)
    }
  }
  assert.equal(frames.length,174)
  assert.equal(cam.length,frames.length)
  const render=(k,close=false)=>{
    const pose=cam[k].slice()
    if(close){
      pose[0]+=k<90?9.25:k<130?9:3.6
      pose[1]=1.65
      pose[2]+=k<90?-.08:k<130?-.76:-.28
      pose[3]*=k<90?.486:k<130?.428:.523
    }
    return frame(templates,frames[k],pose)
  }
  for(const [k,label] of [[16,'Start'],[34,'Orbit'],[60,'Roll'],[70,'Thunder'],[73,'Arc'],[116,'Ice'],[149,'Flame']])
    save('V123-'+label+'.png',render(k),W,H)
  for(const [k,label] of [[72,'雷震'],[117,'霜击'],[151,'炎爆']])save('V123-'+label+'.png',render(k,true),W,H)
  if(process.argv.includes('--draft'))return
  assert(log.some(line=>line.startsWith('GuardShot PASS')))
  for(const id of ['roll','clash','thunder','burn','freeze'])assert(sounds.some(s=>s[1]===id))
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,'-framerate','30','-i','pipe:0']
  const filters=[],channels=[],takes=[[0,174,1,0],[62,82,2,174],[105,125,2,214],[140,162,2,254]]
  for(const [from,to,repeat,base] of takes)for(const [k,id,rate,gain] of sounds){
    if(k<from||k>=to)continue
    const bank=41
    const n=channels.length+1
    const delay=Math.round((base+(k-from)*repeat)*1000/30)
    args.push('-i','Audio-V'+bank+'/'+id+'.wav')
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate*(repeat===1?1:.84))+
        ',aresample=44100,volume='+gain+',adelay='+delay+',apad,atrim=duration=9.934[s'+n+']')
    channels.push('[s'+n+']')
  }
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*.86)+',alimiter=limit=0.83:level=0,afade=t=out:st=9.53:d=0.4[a]')
  const labels=[[0,17,'坚果墙    /    三相护体','0xfdd490'],[18,41,'三球展开    /    免疫软控','0xbfadff'],[42,69,'受伤蓄力    /    下一击强化','0xffdc88'],[70,96,'雷震    /    麻痹与击退','0xd4acff'],[97,114,'翻滚追击    /    再次蓄力','0xffd893'],[115,147,'霜击    /    移速减半','0x75dbff'],[148,173,'炎爆    /    重击终结','0xff9e61']]
  labels.push([174,213,'雷震   /   半速   ·   39.7 伤害','0xd4acff'],[214,253,'霜击   /   半速   ·   32.6 伤害','0x75dbff'],[254,297,'炎爆   /   半速   ·   45.6 伤害','0xff9e61'])
  const tracks=[]
  for(const [from,to,label,tint] of labels) {
    const when=":enable='between(n,"+from+","+to+")'"
    tracks.push("drawbox=x=25:y=19:w=320:h=50:color=0x112e26@0.93:t=fill"+when,
      "drawbox=x=25:y=19:w=5:h=50:color="+tint+":t=fill"+when,
      "drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc':fontsize=22:fontcolor=0xfff4de:x=46:y=44-text_h/2:text='"+label+"'"+when)
  }
  filters.push('[0:v]'+tracks.join(',')+'[v]')
  const target='V123-Aegis.mp4'
  args.push('-filter_complex',filters.join(';'),'-map','[v]','-map','[a]','-c:a','aac','-b:a','160k','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart',target)
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  for(const [from,to,repeat] of takes)for(let k=from;k<to;k++){
    const sample=Buffer.from(render(k,repeat>1))
    for(let j=0;j<repeat;j++)if(!job.stdin.write(sample))await once(job.stdin,'drain')
  }
  job.stdin.end()
  assert.equal((await done)[0],0)
  execFileSync(ff,['-v','error','-i',target,'-map','0:v','-map','0:a','-f','null','-'],{stdio:'inherit',windowsHide:true})
  console.log('PASS 298 frames, three guard reactions and '+channels.length+' synchronized game cues')
}
