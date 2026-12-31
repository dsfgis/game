// Usage: node mix-frost-v159.cjs <user's reference mp4>. Both cuts are isolated game effects.
const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path')
const rate=44100,dir='Audio-V159',sample=t=>Math.round(t*rate)
const ff=process.env.FFMPEG||path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
function decode(file,start,duration){
    const buf=cp.execFileSync(ff,['-v','error','-i',file,'-ss',String(start),'-t',String(duration),
        '-vn','-ac','1','-ar',String(rate),'-f','f32le','pipe:1'])
    return new Float32Array(buf.buffer,buf.byteOffset,buf.length/4)
}
const ref=decode(process.argv[2],12.60,.72)
const cold=decode('Audio-V41/freeze.wav',0,1.3)
const ms=t=>Math.round(t*1000)
function clip(length){return new Float64Array(sample(length))}
function envelope(t){return Math.sin(Math.PI/2*Math.min(1,Math.max(0,t)))**2}
function layer(out,input,at,start,duration,speed,volume,fadeIn,fadeOut,hiPass){
    const step=1-Math.exp(-2*Math.PI*hiPass/rate)
    let low=0
    for(let j=0;j<sample(duration);j++){
        const t=j/rate,i=j+sample(at)
        const k=sample(start)+speed*j,l=Math.floor(k)
        const v=input[l]+(input[l+1]-input[l])*(k-l)
        low+=step*(v-low)
        if(i<out.length)out[i]+=(v-low)*volume*envelope(t/fadeIn)*envelope((duration-t)/fadeOut)
    }
}
function write(name,out,ceiling,limit){
    const b=Buffer.alloc(44+out.length*2)
    b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16)
    b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28)
    b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(out.length*2,40)
    const norm=ceiling/Math.tanh(Math.max(...out.map(Math.abs))*limit)
    for(let i=0;i<out.length;i++){
        out[i]=Math.tanh(out[i]*limit)*norm
        b.writeInt16LE(Math.round(out[i]*32767),44+i*2)
    }
    if(Math.abs(out[0])+Math.abs(out.at(-1))>.00001)throw Error('cut was not faded')
    fs.writeFileSync(path.join(dir,name+'.wav'),b)
    const rms=Math.sqrt(out.reduce((v,x)=>v+x*x,0)/out.length)
    console.log(name,ms(out.length/rate)+'ms','peak',ceiling,'rms',rms.toFixed(4))
}
fs.mkdirSync(dir,{recursive:true})
const fire=clip(.229),hit=clip(.363)
// The dry snap arrives first. Only the airy portion of the old ice cue rides under it.
layer(fire,ref,0,.031,.211,1,2.92,.003,.043,110)
layer(fire,cold,.007,.168,.217,1.09,1.07,.014,.063,640)
// Keep the separate low hit from the clip. Let the shards decay before the next shot.
layer(hit,ref,0,.393,.253,1,5.92,.004,.046,64)
layer(hit,cold,.002,.413,.361,1.07,2.32,.012,.098,245)
layer(hit,cold,.008,.241,.136,1.11,.74,.015,.085,800)
write('budFrost',fire,.68,1.51)
write('popFrost',hit,.79,2.05)
// Audition the two actual game clips at representative playing levels.
const review=clip(1.06)
for(const [wave,offset,gain] of [[fire,.066,.76],[hit,.465,1]]) {
    for(let j=0;j<wave.length;j++)review[sample(offset)+j]+=wave[j]*gain
}
write('Frost-preview',review,.79,.00001)
