// Edit only the Studio-derived gameplay renders and their existing game SFX.
const {execFileSync}=require('node:child_process')
const fs=require('node:fs'),assert=require('node:assert/strict')
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
const shots=[
  ['Squad',0,90,'豌豆射手','万豆归一','ffdb6a',1],
  ['Drones',27,171,'双发射手','三相浮游炮','83ebfb',2],
  ['Drones',236,344,'双发射手','冰火爆裂','83ebfb',2],
  ['Rain',10,190,'西瓜投手','爆裂瓜雨','ff8988',3],
  ['Dragonfall-Slow',0,210,'火龙草','焚天龙陨  ·  半速','ffb24e',4]
]
const args=['-v','error','-y'], filters=[], pairs=[]
const type="drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc'"
let total=0
for(const [i,[source,start,stop,plant,move,color,chapter]] of shots.entries()){
  const file='V115-'+source+'.mp4'
  assert(fs.existsSync(file),file)
  args.push('-i',file)
  const duration=(stop-start)/30
  const width=chapter==4?344:chapter==2?310:292
  const label='0'+chapter+'   '+plant+'   /   '+move
  const strip='drawbox=x=22:y=20:w='+width+':h=48:color=0x10271f@0.84:t=fill,drawbox=x=22:y=20:w=5:h=48:color=0x'+color+':t=fill'
  filters.push('['+i+':v]trim=start_frame='+start+':end_frame='+stop+',setpts=PTS-STARTPTS,'+strip+','+type+
    ":text='"+label+"':fontsize=21:fontcolor=0xf6f8e9:x=39:y=44-text_h/2[v"+i+']')
  filters.push('['+i+':a]atrim=start='+start/30+':end='+stop/30+',asetpts=PTS-STARTPTS,aresample=44100,afade=t=in:d=0.022,afade=t=out:st='+(duration-.075).toFixed(3)+':d=0.075[a'+i+']')
  pairs.push('[v'+i+'][a'+i+']')
  console.log((total/30).toFixed(1)+'s',plant,move)
  total+=stop-start
}
filters.push(pairs.join('')+'concat=n='+shots.length+':v=1:a=1[v][a]')
args.push('-filter_complex',filters.join(';'),'-map','[v]','-map','[a]','-c:v','libx264','-crf','16','-threads','3','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart','V115-Ultimates.mp4')
execFileSync(ff,args,{windowsHide:true,stdio:'inherit'})
console.log('PASS',total,'frames',total/30,'seconds')
