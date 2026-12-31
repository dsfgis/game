// Reconstruct the sampled inventory using its own UI rectangles, cameras and plant surfaces.
// Run from the project directory after studio-bagview-v126.spec.luau.
const fs=require('node:fs'), {execFileSync}=require('node:child_process')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const read=p=>fs.readFileSync(p,'utf8').replace(/\r/g,'')
const sample=process.argv[2]||'studio-bagview-ready.v126.log'
const lines=read(sample).split('\n')
const review=read('review-v85.cjs')
// Use the same scene conversion and rasterizer as the other plant previews, with card meshes.
const a=review.indexOf('function sceneLua('),b=review.indexOf('let grass=decode(')
const c=review.indexOf('  function draw([id,m,alpha'),d=review.indexOf('  for(const d of scene)',c)
if(a<0||b<=a||c<0||d<=c)throw Error('Missing V85 helper')
const meshSource=review.slice(a,b).replace('shapes.build(k,0,true)','shapes.build(k)').replace('garden.build(k,true)','garden.build(k,false)')
    .replace('for _,k in ipairs({"Torch","Husk"})','add("Pea_CitronPea",shapes.build("Citron").CitronPea,false)\nadd("Pea_Cap",shapes.build("PeaCap").Cap,false)\nfor _,k in ipairs({"Torch","Husk"})')
const {sceneLua,finishMesh,oval}=Function('const shooters=false,spiralReview=false,serpentReview=false,version=85,stormReview=false,rainReview=false,squadReview=false,gardenView=false;\n'+meshSource+'\nreturn {sceneLua,finishMesh,oval}')()
// Transparent glow layers need their coverage preserved over the UI backdrop.
const layers=review.slice(c,d).replace('if(d<depth[pi])continue',
    'if(d<depth[pi])continue;coverage[pi]=1-alpha+coverage[pi]*alpha')
const draw=Function('args','const {assert,W,H,cx,cy,cz,eye,right,up,depth,rgb,coverage,outline,lens,templates,scene}=args,dist=0,skinMask=null,light=[.51,.79,.34],sat=v=>Math.min(1,Math.max(0,v));\n'+layers+'\nfor(const part of scene) draw(part);')
const imgs=[]
function render(templates,{w,h,cam,objs}){
    const W=w*2,H=h*2,N=W*H
    const [fov,cx,cy,cz,a,b,c,d,e,f,g,j,k]=cam
    const depth=new Float32Array(N).fill(-Infinity),rgb=new Float32Array(N*3),outline=new Uint8Array(N)
    const coverage=new Float32Array(N)
    draw({assert:require("node:assert/strict"),W,H,cx,cy,cz,templates,eye:[c,f,k],right:[a,d,g],up:[b,e,j],depth,rgb,coverage,outline,lens:H*.5/Math.tan(fov*Math.PI/360),scene:objs})
    const output=Buffer.alloc(N*4)
    for(let i=0;i<N;i++)if(coverage[i]){
        for(let channel=0;channel<3;channel++)output[i*4+2-channel]=Math.max(0,Math.min(255,rgb[i*3+channel]/coverage[i]))
        output[i*4+3]=Math.round(255*coverage[i])
    }
    imgs.push(output)
}
async function main(){
    const lua=await new LuaFactory().createEngine()
    const templates=JSON.parse(await lua.doString(sceneLua(k=>read('src/'+k+'.luau'))))
    lua.global.close()
    // Rigid badge triangles and canvas straps exported from the helmet.
    const corners=[[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5],[.5,.5,-.5],[-.5,.5,-.5]]
    function solid(faces,n) {
        const f=[]
        for (const face of faces) for(let i=1;i<face.length-1;i++)f.push([face[0],face[i],face[i+1]])
        return {v:corners.slice(0,n).map(v=>[...v,0xffffff]),f}
    }
    templates.WedgePart=solid([[0,1,2,3],[3,2,5,4],[0,3,4],[2,1,5],[0,4,5,1]],6)
    templates.Block=solid([[0,1,2,3],[3,2,5,4],[0,3,4,7],[2,1,6,5],[0,7,6,1],[4,5,6,7]],8)
    for(const m of Object.values(templates))finishMesh(m)
    templates.Oval=oval()
    let v
    for(const row of lines){
        if(row.startsWith('CASE126|View_')){
            if(v)render(templates,v)
            const [,id,,,w,h]=row.split('|')
            v={id:id.slice(5),w:Math.round(w),h:Math.round(h),objs:[]}
        }else if(row.startsWith('LENS126 '))v.cam=row.split(' ').slice(1).map(Number)
        else if(row.startsWith('PART126 ')){
            const [,type,name,hex,...rest]=row.split(' ')
            const [alpha,x,y,z,tx,ty,tz,a,b,c,d,e,f,g,h,i]=rest.map(Number)
            const key=v.id+'_'+({Gourd:'Rind',Spring:'Coil',Cradle:'Basket',Loaded:'Striped'}[name]||name)
            const id=type==='Part'?'Oval':type==='MeshPart'?key:type
            if(!templates[id])throw Error('Missing mesh '+id)
            const m=[a*x,b*y,c*z,tx,d*x,e*y,f*z,ty,g*x,h*y,i*z,tz]
            const col=parseInt(hex,16)
            v.objs.push([id,m,alpha,(name==="WhiteStar"||!sample.endsWith(".v129.log")&&/^(Citron|Lime)/.test(name))?1.15:1,(col>>16)/255,((col>>8)&255)/255,(col&255)/255])
        }
    }
    render(templates,v)
    if(imgs.length!==7||!lines.some(l=>l.startsWith('CASE126 END')))throw Error('Incomplete capture')
    const result=execFileSync('pwsh.exe',['-NoProfile','-File','render-bag-v126.ps1','-Sample',sample],
        {windowsHide:true,input:Buffer.concat(imgs),maxBuffer:1024*1024})
    console.log(result.toString())
}
main().catch(err=>{console.error(err);process.exitCode=1})
