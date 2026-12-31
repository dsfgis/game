// node review-v85.cjs --squad. Use the recorded 3D transforms twice, first
// at real speed and then in a tighter moving camera at half speed.
const fs=require('node:fs'), assert=require('node:assert/strict')
const {spawn}=require('node:child_process'), {once}=require('node:events')
module.exports=async function({templates,readPart,frame,save,W,H}){
  const frames=[]
  for(const line of fs.readFileSync('studio-squad.v99.log','utf8').split(/\r?\n/)){
    const row=/^PEA99 (\d+) (.+)$/.exec(line)
    if(!row)continue
    const list=frames[+row[1]]??=[]
    for(const part of row[2].trim().split(';')){
      let [kind,name,color,...values]=part.split(' ')
      if(name==='LawnBlade'||name==='LeafBit'){kind='Turf';name='Leaf'}
      if(name==='JuiceDrop'||name==='PulpLobe'){kind='Turf';name='Pear'}
      list.push(readPart(kind,name,color,values))
    }
  }
  assert.equal(frames.length,79)
  const ease=x=>{const t=Math.max(0,Math.min(x,1));return t*t*(3-2*t)}
  function render(k,close){
    const t=close?ease((k-26)/25):0
    const camera=close?[.65+3.93*t,1.38+.70*t,.5,23.45-9*t,0,.69,Math.sqrt(1-.69**2)]:
      [.45,1.24,.4,25.6-1.5*ease(k/32),0,.726,Math.sqrt(1-.726**2)]
    return frame(templates,frames[k],camera)
  }
  save('V99-Squad.png',render(32,false),W,H)
  if(process.argv.includes('--preview')){
    for(const i of [0,25,42,53])save('.v99-tools/take'+i+'.png',render(i,i>=25),W,H)
    return
  }
  const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
  const args=['-v','error','-y','-f','rawvideo','-pixel_format','rgb24','-s',W+'x'+H,
    '-framerate','30','-i','pipe:0']
  const cues=[[15,'leaf',1.24,.22],[24,'fire',1.187,.54],[27,'fire',1.274,.54],[30,'fire',1.361,.54],
    [33,'fire',1.448,.54],[35,'hit',1.13,.28],[37,'peaTick',1.24,.23],[39,'fire',.74,.86],[50,'hit',.86,.76]]
  const filters=[],channels=[]
  for(const take of [0,1])for(const [k,name,rate,gain] of cues){
    const delay=Math.round(1000*(take?79+2*(k-10):k)/30)
    const n=channels.length+1
    args.push('-i','Audio-V41/'+name+'.wav')
    filters.push('['+n+':a]aformat=channel_layouts=mono,aresample=44100,asetrate='+Math.round(44100*rate*(take?.81:1))+
      ',aresample=44100,volume='+(gain*(take?.77:1))+',adelay='+delay+',apad,atrim=duration=7[s'+n+']')
    channels.push('[s'+n+']')
  }
  filters.push(channels.join('')+'amix=inputs='+channels.length+',volume='+(channels.length*2.8)+',alimiter=limit=0.9[a]')
  args.push('-filter_complex',filters.join(';'),'-map','0:v','-map','[a]','-c:a','aac','-shortest',
    '-c:v','libx264','-threads','3','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart','V99-Squad.mp4')
  const job=spawn(ff,args,{stdio:['pipe','inherit','inherit'],windowsHide:true})
  const done=once(job,'exit')
  async function put(pixels){if(!job.stdin.write(pixels))await once(job.stdin,'drain')}
  for(let i=0;i<79;i++)await put(Buffer.from(render(i,false)))
  for(let i=10;i<70;i++){const pixels=Buffer.from(render(i,true));await put(pixels);await put(pixels)}
  job.stdin.end()
  assert.equal((await done)[0],0)
  console.log('PASS V99 Squad: 79 Studio frames and 60 close-ups rendered from the same take')
}
