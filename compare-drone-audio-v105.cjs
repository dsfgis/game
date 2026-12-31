// Four isolated landings in the order ice old/new, blast old/new.
// Use the same capture clock, sample rates, layer offsets and gain as the demo.
const fs=require('node:fs'),assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
process.chdir(__dirname)
const ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
const rate=44100,slot=2*rate,output=new Float32Array(slot*4)
const recordings={}
for(const version of [104,105]){
    const text=fs.readFileSync('offline-drones.v'+version+'.log','utf8')
    recordings[version]=Array.from(text.matchAll(/^CUE101 (\d+) Cue_(\w+) (\S+) (\S+)/gm),
        ([,frame,id,pitch,gain])=>({frame:+frame,id,pitch:+pitch,gain:+gain}))
}
const db=a=>20*Math.log10(a)
function report(version,start,ids,index){
    const buffer=new Float32Array(slot)
    const rows=recordings[version].filter(s=>s.frame>=start && s.frame<=start+3 && ids.includes(s.id))
    assert.deepEqual(rows.map(s=>s.id),ids)
    for(const {id,frame,pitch,gain} of rows){
        const file='Audio-V'+(id.startsWith('drone')?105:id==='crack'?45:41)+'/'+id+'.wav'
        const raw=execFileSync(ff,['-v','error','-i',file,'-af','asetrate='+Math.round(rate*pitch)+',aresample=44100','-f','f32le','pipe:1'],{windowsHide:true})
        const mono=new Float32Array(raw.buffer,raw.byteOffset,raw.byteLength/4)
        const delay=(frame-start)*rate/30
        for(let i=0;i<mono.length;i++)buffer[delay+i]+=mono[i]*gain
    }
    const first=buffer.slice(0,.3*rate)
    const rms=db(Math.sqrt(first.reduce((v,x)=>v+x*x,0)/first.length))
    const peak=db(buffer.reduce((p,x)=>Math.max(p,Math.abs(x)),0))
    assert(peak<0)
    if(index!==undefined){
        assert(buffer.slice(slot-.15*rate).every(x=>x===0))
        output.set(buffer.subarray(0,slot-.1*rate),index*slot+.1*rate)
    }
    console.log(version,ids.join(' + '),'first 300 ms RMS',rms.toFixed(2),'dBFS, peak',peak.toFixed(2),'dBFS')
    return rms
}
for(const [start,before,after,index] of [
    [78,['freeze','crack'],['droneIce','crack'],0],
    [132,['clash','wallNut'],['droneBlast','wallNut'],2],
    [61,['freeze'],['freeze','crack']],
    [111,['blueBurn'],['blueBurn','hit']]
]){
    const a=report(104,start,before,index)
    const b=report(105,start,after,index===undefined?undefined:index+1)
    console.log('Change +'+(b-a).toFixed(2)+' dB')
    assert(b>a)
}
execFileSync(ff,['-v','error','-y','-f','f32le','-ar','44100','-ac','1','-i','pipe:0','-c:a','pcm_s16le','V105-Impacts.wav'],{input:Buffer.from(output.buffer),windowsHide:true})
