// A/B both at the recorded gain. Same camera and timing, no fresh normalization.
const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path'),assert=require('node:assert/strict')
const ff=path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const run=(...args)=>cp.execFileSync(ff,['-nostdin','-loglevel','error','-y',...args],{maxBuffer:8*1024*1024})
const args=[],chain=[]
for(const [i,v] of [203,204].entries()){
  const dir='work/FirePea'+v+'/'
  const capture=fs.readFileSync(dir+'final/solar-route.log','utf8')
  const timing=[...capture.matchAll(/^SUNCUE (\d+) (\w+) /gm)].filter(e=>+e[1]>=454&&/^sun(Draw|Latch|Fire3|Bank[123]|Hit3)$/.test(e[2]))
  assert.deepEqual(timing.map(t=>+t[1]),[454,524,530,550,584,614,626])
  args.push('-i',dir+'arena.mp4','-i','FirePea-V'+v+'.mp4')
  const ink=i?'0xffb451':'0xa2d3ed',font="fontfile='C\\:/Windows/Fonts/msyhbd.ttc'"
  let draw='['+(2*i)+':v]trim=end_frame=120,setpts=PTS-STARTPTS,setsar=1,pad=960:740:0:60:0x0b1a24'
  const label=(msg,x,y,size,c,cond)=>',drawtext='+font+':text=\''+msg+'\':x='+x+':y='+y+':fontsize='+size+':fontcolor='+c+(cond?":enable='"+cond+"'":'')
  draw+=label('V'+v,27,16,27,ink)+label('火焰豌豆射手  /  三次反弹与贯穿',149,19,21,'0xeaf4f7')+label(i?'新版音效':'原版音效','w-text_w-28',18,23,ink)
  for(const [j,name] of ['蓄力','发射','一折','二折','三折','贯穿'].entries()){
    const start=[0,57,67,84,99,105][j],end=[56,66,83,98,104,119][j],x=31+j*153
    const active='between(n,'+start+','+end+')'
    draw+=label(name,x+42,706,20,'0x7993a2')+label(name,x+42,706,20,ink,active)
    draw+=",drawbox=x="+x+":y=735:w=127:h=4:color="+ink+":t=fill:enable='"+active+"'"
  }
  chain.push(draw+'[v'+i+']')
  chain.push('['+(2*i+1)+':a]aresample=44100,atrim=start_sample=305760:end_sample=482160,asetpts=PTS-STARTPTS,afade=t=in:d=0.012[a'+i+']')
}
chain.push('[v0][a0][v1][a1]concat=n=2:v=1:a=1[v][a]')
const out='FirePea-AB-V204.mp4'
run(...args,'-filter_complex',chain.join(';'),'-map','[v]','-map','[a]','-c:v','libx264','-crf','15','-preset','veryfast','-pix_fmt','yuv420p','-c:a','aac','-b:a','176k','-movflags','+faststart',out)
run('-xerror','-i',out,'-map','0:v:0','-map','0:a:0','-f','null','-')
const raw=run('-i',out,'-vn','-ac','1','-ar','44100','-f','f32le','pipe:1')
assert(Math.abs(raw.length/176400-8)<.032)
console.log('PASS two 4s segments, matched events, full audio and video decode')
