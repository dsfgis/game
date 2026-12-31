// node review-v85.cjs --victory122
// The camera, meshes, poses and audio cues come from the Studio capture.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {spawn,execFileSync}=require('node:child_process'),{once}=require('node:events')
module.exports=async function({templates,readPart,frame,save,W,H}){
  const frames=[],cam=[],sounds=[]
  const log=fs.readFileSync(process.argv.includes('--draft')?'studio-victory.v122.log':'studio-victory-final.v122.log','utf8').split(/\r?\n/)
  for(const line of log){
    if(line.startsWith('CAM122 ')){
      const [,k,...pose]=line.split(' ')
      cam[+k]=pose.map(Number)
    }
    const cue=/^CUE122 (\d+) Cue_(\S+) (\S+) (\S+)$/.exec(line)
    if(cue)sounds.push([+cue[1],cue[2],+cue[3],+cue[4]])
    const record=/^COLD122 (\d+) (.+)$/.exec(line)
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
  assert.equal(frames.length,84)
  assert.equal(cam.length,frames.length)
  const render=k=>frame(templates,frames[k],cam[k])
  for(const [k,label] of [[24,'Charge'],[29,'Launch'],[34,'Shot'],[39,'Contact'],[44,'Split'],[48,'Scatter'],[65,'Win']])
    save('V122-'+label+'.png',render(k),W,H)
  if(process.argv.includes('--draft'))return
  assert(log.some(line=>line.startsWith('VictoryShot PASS')))
  assert.deepEqual(sounds.map(c=>c[1]),['drillCore','budHusk','drillGust','drillBreach','popHusk'])
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,'-framerate','30','-i','pipe:0']
  const filters=[],channels=[],takes=[[0,84,1,0],[15,63,2,84]]
  for(const [from,to,repeat,base] of takes)for(const [k,id,rate,gain] of sounds){
    if(k<from||k>=to)continue
    const bank=id==='drillGust'?120:id.startsWith('drill')?119:76
    const n=channels.length+1
    const delay=Math.round((base+(k-from)*repeat)*1000/30)
    args.push('-i','Audio-V'+bank+'/'+id+'.wav')
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate*(repeat===1?1:.84))+
        ',aresample=44100,volume='+gain+',adelay='+delay+',apad,atrim=duration=6[s'+n+']')
    channels.push('[s'+n+']')
  }
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*.86)+',alimiter=limit=0.83:level=0,afade=t=out:st=5.77:d=0.23[a]')
  const face="drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc':fontsize=21:fontcolor=0xfff3d6:x=40:y=45-text_h/2"
  const bar="drawbox=x=24:y=21:w=303:h=48:color=0x132b20@0.91:t=fill,drawbox=x=24:y=21:w=5:h=48:color=0xffb651:t=fill,"
  filters.push("[0:v]"+bar+face+":text='椰子加农炮   /   满层终击':enable='lt(n,84)',"+face+":text='螺旋破城炮   /   半速回放':enable='gte(n,84)'[v]")
  const target='V122-Victory.mp4'
  args.push('-filter_complex',filters.join(';'),'-map','[v]','-map','[a]','-c:a','aac','-b:a','160k','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart',target)
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  for(const [from,to,repeat] of takes)for(let k=from;k<to;k++){
    const sample=Buffer.from(render(k))
    for(let j=0;j<repeat;j++)if(!job.stdin.write(sample))await once(job.stdin,'drain')
  }
  job.stdin.end()
  assert.equal((await done)[0],0)
  execFileSync(ff,['-v','error','-i',target,'-map','0:v','-map','0:a','-f','null','-'],{stdio:'inherit',windowsHide:true})
  console.log('PASS 180 frames, original timed victory and half speed replay, five recorded cues per shot')
}
