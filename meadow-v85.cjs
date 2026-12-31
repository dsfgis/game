// Decode the actual packed lawn texture, independent of Studio colour correction.
const fs=require('node:fs'),cp=require('node:child_process'),assert=require('node:assert/strict')
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
const W=896,H=640
function read(version){
  if(version==='trial') return fs.readFileSync('.v85-tools/trial.txt','utf8')
  const place=fs.readFileSync('PlantDuel-Highlands-V'+version+'.rbxlx','utf8')
  const offset=place.indexOf('<string name="Name">Meadow</string>')
  assert.ok(offset>0)
  function get(name){
    const idx=place.indexOf('<string name="Name">'+name+'</string>',offset)
    assert.ok(idx>0)
    return place.slice(idx,place.indexOf('</Properties>',idx)).match(/<string name="Value">([^<]*)<\/string>/)[1]
       .replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&amp;','&')
  }
  return get('Palette')+Array.from({length:10},(_,i)=>get('Band'+i)).join('')
}
function decode(version){
  const packed=read(version),ramp=packed.slice(0,-W*H),pix=packed.slice(-W*H)
  assert.match(ramp,/^(?:[0-9a-f]{6}){64,84}$/)
  const rgb=Buffer.alloc(W*H*3),colors=ramp.match(/.{6}/g).map(c=>parseInt(c,16))
  let sum=0,flowers=0
  for(let i=0;i<W*H;i++){
    const n=pix.charCodeAt(i)-42,c=colors[n]
    assert.ok(c)
    rgb.writeUIntBE(c,i*3,3)
    sum+=.2126*(c>>16)+.7152*(c>>8&255)+.0722*(c&255)
    if(n>=64)flowers++
  }
  console.log(version,'luma',(sum/(W*H)).toFixed(2), 'accent pixels',flowers)
  return rgb
}
function save(path,pixels,w=W,h=H){
  cp.execFileSync(ff,['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',w+'x'+h,'-i','pipe:0','-frames:v','1',path],{input:pixels})
}
if(require.main===module) {
  for(const v of process.argv.slice(2)) save(v==='trial'?'.v85-tools/trial.png':'V'+v+'-Meadow.png',decode(v))
}
module.exports={decode,save,read}
