// node review-v85.cjs --spiral118
// The camera, meshes, poses and audio cues come from the Studio capture.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {spawn,execFileSync}=require('node:child_process'),{once}=require('node:events')
module.exports=async function({templates,readPart,frame,save,W,H}){
  const frames=[],cam=[],sounds=[]
  const log=fs.readFileSync('studio-spiral-final.v118.log','utf8').split(/\r?\n/)
  for(const line of log){
    if(line.startsWith('CAM118 ')){
      const [,k,...pose]=line.split(' ')
      cam[+k]=[...pose.map(Number),0,.726,.69]
    }
    const cue=/^CUE118 (\d+) Cue_(\S+) (\S+) (\S+)$/.exec(line)
    if(cue)sounds.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const record=/^COLD118 (\d+) (.+)$/.exec(line)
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
  assert.equal(frames.length,223)
  assert.equal(cam.length,frames.length)
  assert(log.some(x=>x.startsWith('SpiralCheck PASS')))
  const render=k=>frame(templates,frames[k],cam[k])
  for(const [k,name] of [[61,'Wall'],[70,'Pull'],[76,'Lock'],[129,'Push'],[173,'Drill'],[182,'Break'],[212,'Scar']])
    save('V118-'+name+'.png',render(k),W,H)
  if(process.argv.includes('--preview'))return
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,'-framerate','30','-i','pipe:0']
  const filters=[],channels=[]
  for(const [k,key,rate,volume] of sounds){
    const n=channels.length+1
    const bank=[41,45,59,76].map(x=>'Audio-V'+x+'/'+key+'.wav').find(x=>fs.existsSync(x))
    assert(bank,key)
    args.push('-i',bank)
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate)+',aresample=44100,volume='+volume+',adelay='+Math.round(1000*k/30)+',apad,atrim=duration=7.434[s'+n+']')
    channels.push('[s'+n+']')
  }
  assert(channels.length>=12)
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*.87)+',alimiter=limit=0.85:level=0,afade=t=out:st=7.32:d=0.1[a]')
  const type="drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc'"
  let panel="drawbox=x=24:y=21:w=296:h=48:color=0x142b23@0.9:t=fill,drawbox=x=24:y=21:w=5:h=48:color=0xffbf69:t=fill,"+type+":text='椰子加农炮   /   螺旋破城炮':fontsize=21:fontcolor=0xfff5d6:x=40:y=44-text_h/2"
  for(const [a,b,txt] of [[0,63,'普通炮弹   ·   碎壳钉墙'],[64,74,'逆风牵引   ·   吸向中场'],[75,80,'锁定方向   ·   重炮出膛'],[81,102,'推进   ·   吸壳  1 / 5'],[103,123,'推进   ·   吸壳  2 / 5'],[124,145,'推进   ·   吸壳  3 / 5'],[146,155,'推进   ·   吸壳  4 / 5'],[156,167,'加速   ·   吸壳  4 / 5'],[168,174,'满层破城  5 / 5'],[175,222,'满层撞墙   −150']]){
    panel+=","+type+":text='"+txt+"':fontsize=22:fontcolor=0xfff6dc:box=1:boxcolor=0x132b1e@0.83:boxborderw=12:x=42:y=h-63:enable='between(n,"+a+","+b+")'"
  }
  const start=sounds.find(([k,id])=>k>78&&id==='wallNut')[0]
  const end=sounds.find(([k,id])=>k>78&&id==='popHusk')[0]
  assert.equal(start,81)
  assert.equal(end,175)
  for(let k=end-1;k>=start;k-=3){
    const remaining=Math.ceil((end-k)/3)/10
    panel+=","+type+":text='距撞墙  "+remaining.toFixed(1)+" 秒':fontsize=22:fontcolor=0xfff6dc:box=1:boxcolor=0x132b1e@0.83:boxborderw=12:x=w-tw-42:y=h-63:enable='between(n,"+Math.max(start,k-2)+","+k+")'"
  }
  filters.push('[0:v]'+panel+'[v]')
  args.push('-filter_complex',filters.join(';'),'-map','[v]','-map','[a]','-c:a','aac','-shortest','-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart','V118-Spiral.mp4')
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  for(let k=0;k<frames.length;k++){
    if(!job.stdin.write(Buffer.from(render(k))))await once(job.stdin,'drain')
  }
  job.stdin.end()
  assert.equal((await done)[0],0)
  execFileSync(ff,['-v','error','-i','V118-Spiral.mp4','-map','0:v','-map','0:a','-f','null','-'],{stdio:'inherit',windowsHide:true})
  console.log('PASS encoded and decoded',frames.length,'frames',channels.length,'existing cues')
}
