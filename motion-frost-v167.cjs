// Compare identical local pose times and camera angles in the two shipped places.
const fs=require('node:fs')
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const grid=require('./render-frost-v162.cjs')(2,1,320)
function source(xml,name){
    const start=xml.indexOf('>'+name+'</string>')
    const s=xml.indexOf('<ProtectedString name="Source">',start)
    const end=xml.indexOf('</ProtectedString>',s)
    if(start<0||s<0||end<s)throw Error(name)
    return xml.slice(xml.indexOf('>',s)+1,end).replaceAll('&lt;','<').replaceAll('&gt;','>').replaceAll('&amp;','&')
}
async function rig(v){
    const xml=fs.readFileSync('PlantDuel-Highlands-V'+v+'.rbxlx','utf8')
    const vm=await new LuaFactory().createEngine()
    const groups=await vm.doString('function dofile()\n'+source(xml,'PlantShape')+
        '\nend\nlocal function skin()\n'+source(xml,'GardenSkin')+'\nend\nreturn skin().build("Frost",true)')
    vm.global.close()
    return groups
}

const cp=require("node:child_process"),events=require("node:events")
const ff=require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
async function play(){
    const current=await require('./review-frost-v167.cjs')()
    const before=await rig(166)
    const poses={}
    for(const row of fs.readFileSync('studio-frost-polish.v166.log','utf8').split(/\r?\n/)){
        const m=row.match(/^FROSTPOSE (\d+) (\w+) (.+)$/)
        if(m)(poses[m[1]]??={})[m[2]]=m[3].trim().split(/[,\s]+/).map(Number)
    }
    const font="fontfile='C\\:/Windows/Fonts/arialbd.ttf':fontcolor=0x204054:fontsize=24:y=19"
    const filter=["drawtext="+font+":x=24:text=V166","drawtext="+font+":x=664:text=V167",
        "drawbox=x=638:y=0:w=4:h=640:color=white@0.85:t=fill","fps=30"].join(',')
    const enc=cp.spawn(ff,['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x640','-r','15','-i','pipe:0',
        '-vf',filter,'-an','-c:v','libx264','-pix_fmt','yuv420p','-crf','15','-preset','fast','-movflags','+faststart','Frost-V167-Motion.mp4'],
        {stdio:['pipe','ignore','inherit']})
    const ended=events.once(enc,'close')
    const bg=Buffer.alloc(1280*640*3)
    for(let y=0;y<640;y++)for(let x=0;x<1280;x++){
        const i=(y*1280+x)*3
        const tone=y/640, d=Math.pow((x%640-320)/320,2)
        bg[i]=235-45*tone-8*d; bg[i+1]=246-24*tone-8*d; bg[i+2]=231+5*tone-5*d
    }
    for(const [eye,span,center] of [[[.475,.264,1],4.58,[.068,2.63,0]],[[.055,.726,.69],5.94,[.002,2.091,0]]]){
        for(let frame=2;frame<=100;frame+=2){
            for(const row of [0,1]){
                const pose=(row?current.poses:poses)[frame]
                const parts=(row?current.groups:before).filter(g=>pose[g.name]).map(g=>({...current.transform(g,pose[g.name]),alpha:pose[g.name][15]}))
                if(parts.length<15)throw Error('incomplete frame '+frame)
                grid.preview({parts},row,'cast',{eye,span,center,backdrop(buf,z){
                    if(row===0){bg.copy(buf);z.fill(-1e4)}
                }})
            }
            if(!enc.stdin.write(Buffer.from(grid.pixels)))await events.once(enc.stdin,'drain')
        }
    }
    enc.stdin.end()
    if((await ended)[0])throw Error('encoding failed')
    console.log("PASS 100 pairs of recorded poses at half speed")
}
play().catch(e=>{console.error(e);process.exitCode=1})

