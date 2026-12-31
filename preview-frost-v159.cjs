// Reproject the actual Studio rig and its FX at 30 fps. The snowy set is just for the close-up.
const fs=require('node:fs'),cp=require('node:child_process'),events=require('node:events')
const capture=require('./review-frost-v159.cjs')
const grid=require('./render-v75.cjs')(1,1,544)
const ff=process.env.FFMPEG||require('node:path').resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const {sin,cos,PI,exp,round}=Math
function snow(buf,depth,w,foot,scale){
    depth.fill(-1e4)
    if(snow.bg) { snow.bg.copy(buf);return }
    const start=w*.217
    for(let x=0;x<w;x++){
        const u=x/w,h=.47+.078*cos(8*u+.57)-.036*cos(17*u+.8)
        const line=.56+.03*sin(5*u)+.016*cos(u*15)
        for(let y=0;y<w;y++){
            const v=(y-start)/(w*.5625)
            const sky=Math.min(1,Math.max(0,v*1.9))
            const fog=(Math.tanh((v-h)*16)+1)*.5
            const edge=(Math.tanh((v-line)*52)+1)*.5
            const shadow=exp(-((x-foot[0])**2/1.89+(y-foot[1])**2/.061)/scale**2)
            const lum=32*exp(-((u-.773)**2*14+(v-.26)**2*12))
            const fade=1-.205*shadow-.024*(cos(u*5)+1)
            const i=(y*w+x)*3
            const r=47+sky*86-22*fog+lum,g=114+sky*80-20*fog+lum,b=151+sky*63-18*fog+lum
            buf[i]=Math.min(255,(r+(192+25*v-r)*edge)*fade)
            buf[i+1]=Math.min(255,(g+(227+14*v-g)*edge)*fade)
            buf[i+2]=Math.min(255,(b+(239+6*v-b)*edge)*fade)
        }
    }
    snow.bg=Buffer.from(buf)
}
function sphere(a,name,transform){
    const points=[],faces=[],N=24,M=14
    const k=(round(a[15]*255)<<16)|(round(a[16]*255)<<8)|round(a[17]*255)
    for(let i=0;i<=M;i++){
        const t=PI*i/M
        for(let j=0;j<N;j++){
            const m=PI*2*j/N,x=sin(t)*cos(m),y=-cos(t),z=sin(t)*sin(m)
            points.push([x,y,z,k,x,y,z])
            if(i>0){
                const p=(i-1)*N+j+1,q=(i-1)*N+(j+1)%N+1
                faces.push([p,p+N,q+N],[p,q+N,q])
            }
        }
    }
    const part=transform({points,faces},a)
    part.alpha=a[18]
    return part
}
async function movie(){
    const {groups,poses,shots,transform}=await capture()
    const args=['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1088x612','-r','30','-i','pipe:0',
        '-i','Audio-V159/budFrost.wav','-i','Audio-V159/popFrost.wav']
    const mix=[],inputs=[],shell=n=>(shots[n]||[]).some(s=>s.name==='IceShell')
    let last=false
    for(let n=2;n<=166;n+=2){
        const fired=shell(n)
        if(fired!==last){
            const ms=round((n-2)/60*1000),label='a'+inputs.length
            mix.push('['+(fired?1:2)+':a]volume='+(fired?.76:1)+',adelay='+ms+',apad=whole_len=122010['+label+']')
            inputs.push('['+label+']')
        }
        last=fired
    }
    if(inputs.length!==6)throw Error('three launches and hits expected')
    // Split the two source streams explicitly for repeat takes.
    const filter=['[1:a]asplit=3[f0][f2][f4]','[2:a]asplit=3[f1][f3][f5]',
        ...mix.map((line,i)=>line.replace(/^\[.?:a\]/,'[f'+i+']')),inputs.join('')+'amix=inputs=6:duration=shortest:dropout_transition=0,volume=6[a]'].join(';')
    args.push('-filter_complex',filter,'-map','0:v','-map','[a]','-c:v','libx264','-pix_fmt','yuv420p','-preset','fast','-crf','15','-c:a','aac','-b:a','160k','-movflags','+faststart','-shortest','Frost-V159.mp4')
    const enc=cp.spawn(ff,args,{stdio:['pipe','ignore','inherit']})
    const end=events.once(enc,'close')
    for(let n=2;n<=166;n+=2){
        const pose=poses[n]
        const parts=groups.filter(m=>pose[m.name]).map(m=>transform(m,pose[m.name]))
        const visible=(shots[n]||[]).filter(o=>o.a[3]<11)
        visible.sort((a,b)=>a.name==='IceShell'?1:b.name==='IceShell'?-1:0)
        for(const fx of visible)parts.push(sphere(fx.a,fx.name,transform))
        grid.preview({parts},0,'cast',{eye:[.504,.19,1],span:9.5,center:[2.34,2.19,0],backdrop:snow})
        const bytes=Buffer.from(grid.pixels.subarray(238*1088*3,850*1088*3))
        if(!enc.stdin.write(bytes))await events.once(enc.stdin,'drain')
    }
    enc.stdin.end()
    const [status]=await end
    if(status)throw Error('ffmpeg exited '+status)
    console.log('Wrote Frost-V159.mp4 from 83 Studio frames')
}
movie().catch(e=>{console.error(e);process.exitCode=1})
