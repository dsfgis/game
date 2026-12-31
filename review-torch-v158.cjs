// Reproject actual Studio poses with the project's offline garden renderer.
// These close-ups use inspection lighting. They are not Roblox screenshots.
const fs=require('node:fs')
module.exports=function({templates,readPart,frame,save,W,H,version}){
    const frames=new Map(),missing=new Set(),threads=[]
    // Keep angular crater debris distinct from the ellipsoidal light flares.
    const block=templates.Turf_Block={v:[],f:[]}
    for (let axis=0;axis<3;axis++) for(const sign of [-1,1]){
        const start=block.v.length,normal=[0,0,0]
        normal[axis]=sign
        for (const [u,v] of [[-1,-1],[1,-1],[1,1],[-1,1]]){
            const p=normal.slice()
            p[(axis+1)%3]=u
            p[(axis+2)%3]=v*sign
            block.v.push([...p.map(t=>t/2),0xffffff,...normal])
        }
        block.f.push([start,start+1,start+2],[start,start+2,start+3])
    }
    // Convert Studio's measured attachment axes, control lengths and live
    // beam widths into camera-facing triangles in the same inspection view.
    function beam(frameId,knots){
        const scene=frames.get(frameId)
        if (!scene||knots.length!==7)throw Error('missing thread data '+frameId)
        for(let i=1;i<knots.length;i++){
            const a=knots[i-1],b=knots[i]
            const path=t=>[0,1,2].map(k=>{
                const v=1-t
                return a[k]*v*v*v+3*(a[k]+a[3+k])*v*v*t+3*(b[k]-b[3+k])*v*t*t+b[k]*t*t*t
            })
            for (let layer=0;layer<2;layer++){
                const id='Current'+scene.length+'_'+frameId+'_'+layer, v=[],f=[]
                for (let j=0;j<=9;j++){
                    const t=j/9, p=path(t), q=path(t+.001)
                    const axis=[(q[1]-p[1])*.69-(q[2]-p[2])*.726,-(q[0]-p[0])*.69,(q[0]-p[0])*.726]
                    const width=(a[6+layer]*(1-t)+b[6+layer]*t)*.5/(Math.hypot(...axis)||1)
                    const color=layer?0xa3f2ff:0x1900ff+(Math.round(82+125*(t+i-1)/6)<<8)
                    for(const s of [-1,1]){
                        v.push([...p.map((z,k)=>z+s*width*axis[k]),color,0,.726,.69])
                    }
                    if(j){
                        const k=2*j
                        f.push([k-2,k-1,k],[k,k-1,k+1],[k-2,k,k-1],[k,k+1,k-1])
                    }
                }
                templates[id]={v,f}
                scene.push([id,[1,0,0,0,0,1,0,0,0,0,1,0],Math.max(.1,b[8+layer]),1,1,1,1])
            }
        }
    }
    const before=version===157
    const log=before?'studio-before.v158.log':'studio-torch.v158.log'
    const data=fs.readFileSync(log,'utf8')
    if(!/^SQUAD SERVER PASS/m.test(data))throw Error('incomplete Studio capture')
    const lofts=new Map(),edges=new Map()
    for (const line of data.split(/\r?\n/)){
        const edge=/^EDGE158 (\d+) (\d+) (\d+) (.+)/.exec(line)
        if(edge){
            const [_,frame,seat,i,verts]=edge
            const key=frame+'_'+seat
            if(!edges.has(key))edges.set(key,[])
            edges.get(key)[+i-1]=verts.split(';').map(s=>s.split(' ').map(Number))
            continue
        }
        const row158=/^LOFT158 (\d+) (\d+) (\d+) (.+)/.exec(line)
        if(row158){
            const [_,frame,seat,i,verts]=row158
            const key=frame+'_'+seat
            if(!lofts.has(key))lofts.set(key,{frame:+frame,rows:[]})
            lofts.get(key).rows[+i]=verts.split(';').map(s=>s.split(' ').map(Number))
            continue
        }
        const arc=/^FLOW15[78] (\d+) (.+)/.exec(line)
        if(arc) threads.push([+arc[1],arc[2].split(';').map(k=>k.split(' ').map(Number))])
        const row=/^FIRE15[78] (\d+) (.+)/.exec(line)
        if(!row) continue
        const id=+row[1]
        if(!frames.has(id))frames.set(id,[])
        for (const item of row[2].trim().split(';')){
            let [kind,name,col,...values]=item.split(' ')
            if(values.length!==16) continue
            if(['LawnBlade','LeafBit'].includes(name)){kind='Turf';name='Leaf'}
            if(['JuiceDrop','PulpLobe','DropGlint'].includes(name)){kind='Turf';name='Pear'}
            const draw=readPart(kind,name,col,values)
            if(!templates[draw[0]]){
                missing.add(draw[0])
                continue
            }
            if(name.includes("SerpentCurrent"))draw[3]=1.14
            frames.get(id).push(draw)
        }
    }
    for(const [id,{frame,rows}] of lofts){
        const name='LiveSpine'+id,v=rows.flat(),f=[]
        if(rows.length!==34||v.length!==680)throw Error('incomplete skin '+id)
        for(let j=1;j<rows.length;j++)for(let k=0;k<20;k++){
            const a=(j-1)*20+k,b=(j-1)*20+(k+1)%20
            f.push([a,a+20,b],[b,a+20,b+20])
        }
        const sheets=edges.get(id)
        if(sheets?.length!==16)throw Error('incomplete edge '+id)
        for(const sheet of sheets){
            if(sheet.length!==27)throw Error('incomplete curls '+id)
            const append=v.length
            v.push(...sheet)
            for(let j=0;j<8;j++)for(let k=0;k<3;k++){
                const a=append+j*3+k,b=append+j*3+(k+1)%3
                f.push([a,a+3,b],[b,a+3,b+3])
            }
        }
        templates[name]={v,f}
        frames.get(frame).push([name,[1,0,0,0,0,1,0,0,0,0,1,0],0,1,1,1,1])
    }
    for(const [id,points] of threads)beam(id,points)
    console.log("measured curves",threads.length,"poses",Array.from(frames.keys()).join(','),"unmapped",Array.from(missing).join(','))
    const draw=(n,cam)=>{
        const data=frames.get(n)
        if (!data) return null
        return Buffer.from(frame(templates,data,[...cam,0,.726,.69]))
    }
    const camera=(n)=>{
        if(n<24)return [-2.7,2,.94,21.5]
        if(n<=48)return [1.1,1.9,.54,20]
        if(n<=250)return [-3.3,3,.89,25]
        if(n===260||n===261)return [-1.1,2.6,.44,22.5]
        if(n===270)return [6.5,2.1,-.62,21]
        if(n>=271&&n<=273)return [6.5,2.1,-.62,21]
        if(n===280)return [10.5,1.9,-1.33,21]
        if(n===3040)return [-5.5,5.7,0,45.5]
        if(n===3056)return [-1.4,5.4,0,35]
        if(n>=3000)return [2.6,3.4,0,24]
        if(n>2000)return [0,4.45,0,40]
        const data=frames.get(n)
        const center=data.find(v=>v[0]==='Torch_AzureSerpentRim')||data.find(v=>v[0]==='Torch_AzureSerpentPearl')||data.find(v=>v[0]==='Torch_AzureSerpentBlaze')
        if(n>1449 && n<2000 && center) return [center[1][3],1.8,center[1][11],22.5]
        return [0,n>=1414&&n<=1449?5:2.8,0,37]
    }
    for(const n of frames.keys()){
        const pixels=draw(n,camera(n))
        save('torch-v'+version+'-'+n+'.png',pixels,W,H)
    }
}
