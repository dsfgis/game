// Reconstruct a sampled client frame, preserving the actual camera and widget rectangles.
const fs=require('fs'),assert=require('assert/strict'),{execFileSync}=require('child_process')
module.exports=function({templates,readPart,frame,save,W,H,hudFile,viewport}){
  const source=fs.readFileSync(hudFile,'utf8').split(/\r?\n/)
  assert(source.some(l=>l.startsWith('LayoutCapture PASS')))
  const scene=[]
  for(const line of source)if(line.startsWith('SCENE121 ')){
    let [,id,name,hex,...args]=line.trim().split(' ')
    if(name==='LawnBlade'||name==='LeafBit'){id='Turf';name='Leaf'}
    if(name==='JuiceDrop'||name==='PulpLobe'){id='Turf';name='Pear'}
    const obj=readPart(id,name,hex,args)
    assert(templates[obj[0]],obj[0])
    scene.push(obj)
  }
  assert(scene.length>80)
  const data=frame(templates,scene,viewport.slice(2))
  const base=process.argv.includes('--before')?'V121-HudBefore':'V121-Hud'
  const overlay=execFileSync('pwsh.exe',['-NoProfile','-File','render-layout-v121.ps1','-Sample',hudFile],{windowsHide:true,maxBuffer:16*W*H})
  assert.equal(overlay.length,W*H*4)
  for(let j=0;j<W*H;j++){
    const alpha=overlay[4*j+3]/255
    if(alpha)for(let i=0;i<3;i++)data[3*j+i]=Math.round(alpha*overlay[4*j+2-i]+(1-alpha)*data[3*j+i])
  }
  save(base+'.png',data,W,H)
  console.log('PASS',base,scene.length,source.filter(l=>l.startsWith('WIDGET121|')).length,'widgets',W,H)
}
