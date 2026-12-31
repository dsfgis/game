// The two rehearsals use the same input at frame 15 and the same 30 Hz timebase.
// Keep the original focus and camera kick of each release. Play the newer mix once.
const {execFileSync}=require('node:child_process')
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
function text(s,x,size,color){
  return "drawtext=fontfile='C\\:/Windows/Fonts/msyhbd.ttc':text='"+s+
    "':x="+x+":y=39-text_h/2:fontcolor=0x"+color+":fontsize="+size
}
const filter=[
  '[0:v]scale=960:540:flags=lanczos[left]',
  '[1:v]scale=960:540:flags=lanczos[right]',
  '[left][right]hstack=inputs=2:shortest=1,pad=1920:632:0:78:color=0x112c2b,'+
  ['drawbox=x=958:y=0:w=4:h=632:color=0x112c2b:t=fill',
   'drawbox=x=0:y=73:w=958:h=5:color=0x7daaa3:t=fill',
   'drawbox=x=962:y=73:w=958:h=5:color=0xbee85f:t=fill',
   text('V106',30,30,'91c2b6'),text('初版瓜雨',142,31,'edf5ed'),
   text('V107',992,30,'cbf479'),text('爆裂瓜雨',1104,31,'fff4cf'),
   text('下坠 · 碎瓜 · 余震',1604,25,'cbdfce')].join(',')+'[v]'
].join(';')
execFileSync(ff,['-hide_banner','-nostats','-loglevel','error','-y','-i','V106-Rain.mp4','-i','V107-Rain.mp4',
  '-filter_complex',filter,'-map','[v]','-map','1:a:0','-c:v','libx264','-crf','16','-threads','3','-pix_fmt','yuv420p',
  '-c:a','copy','-movflags','+faststart','V107-Compare.mp4'],{stdio:'inherit',windowsHide:true})
