// Reproject actual Studio poses with the project's offline garden renderer.
// These close-ups use inspection lighting. They are not Roblox screenshots.
const fs=require('node:fs')
module.exports=function({templates,readPart,frame,save,W,H}){
    const frames=new Map(),missing=new Set()
    for (const line of fs.readFileSync('studio-torch.v150.log','utf8').split(/\r?\n/)){
        const row=/^FIRE150 (\d+) (.+)/.exec(line)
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
    console.log("poses",Array.from(frames.keys()).join(','),"unmapped",Array.from(missing).join(','))
    const draw=(n,cam)=>{
        const data=frames.get(n)
        if (!data) return null
        return Buffer.from(frame(templates,data,[...cam,0,.726,.69]))
    }
    const camera=(n)=>{
        if(n<24)return [-2.7,2,.94,21.5]
        if(n<=48)return [1.1,1.9,.54,20]
        if(n<=250)return [-3.3,3,.89,25]
        if(n===260)return [-1.1,2.6,.44,22.5]
        if(n===270)return [6.5,2.1,-.62,21]
        if(n===280)return [10.5,1.9,-1.33,21]
        if(n>2000)return [0,4.45,0,40]
        const data=frames.get(n)
        const center=data.find(v=>v[0]==='Torch_AzureSerpentRim')||data.find(v=>v[0]==='Torch_AzureSerpentPearl')||data.find(v=>v[0]==='Torch_AzureSerpentBlaze')
        if(n>1449 && n<2000 && center) return [center[1][3],1.8,center[1][11],22.5]
        return [0,n>=1414&&n<=1449?5:2.8,0,37]
    }
    for(const n of frames.keys()){
        const pixels=draw(n,camera(n))
        save('torch-v150-'+n+'.png',pixels,W,H)
    }
}
