// V219 | Offline cuts of the three supplied fire, coal and explosion recordings.
// The V216 collision and spring provide the timing and pitch contour.
// Run --verify to rebuild everything in memory and compare the release bank.
const fs=require('node:fs'),assert=require('node:assert/strict'),cp=require('node:child_process'),path=require('node:path')
const root=process.env.SOLAR_VIDEO_DIR||path.join(process.env.USERPROFILE,'Documents/xwechat_files/wxid_dpmtgzudoe4722_621b/msg/video/2026-12')
const sources={"fire":"68d7e2bc8c0835267ded91dd76e6c8b8.mp4","coal":"1c5a2e2d9ee24be102329569e1e92a36.mp4","blast":"e0b085e84cddd7436a621db7b4009fbe.mp4"}
const ff=process.env.FFMPEG||path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const cache=new Map(),S=44100,n=ms=>Math.round(ms*S/1e3)
function tape(id){
 if(cache.has(id))return cache.get(id)
 const file=sources[id]?path.join(root,sources[id]):'Audio-V216/sun'+id+'.wav'
 const b=cp.execFileSync(ff,['-loglevel','error','-i',file,'-vn','-af','asetpts=N/SR/TB','-ac','1','-ar','44100','-f','f32le','-'],{maxBuffer:8*1024*1024})
 const x=Float64Array.from(new Float32Array(b.buffer,b.byteOffset,b.length/4))
 cache.set(id,x)
 return x
}

const verify=process.argv.includes('--verify'), out='Audio-V219/', work='work/FirePea219/'
const sat=x=>Math.max(0,Math.min(1,x)),smooth=x=>.5-.5*Math.cos(Math.PI*sat(x)),amp=d=>10**(d/20),db=x=>20*Math.log10(Math.max(x,1e-8))
const manifest=['cue,source,skip_ms,start_ms,duration_ms,rate_start,rate_end,level_db,hp,lp,attack_ms,release_ms,eq'],written=new Set()
if(!verify)for(const d of [out,work])fs.mkdirSync(d,{recursive:true})
function save(file,x){
 let b=Buffer.alloc(44+2*x.length)
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(S,24);b.writeUInt32LE(2*S,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(b.length-44,40)
 for(let i=0;i<x.length;i++){assert(Number.isFinite(x[i])&&Math.abs(x[i])<1); b.writeInt16LE(Math.round(x[i]*32767),44+2*i)}
 if(verify)assert(fs.readFileSync(file).equals(b),'not reproducible '+file);else fs.writeFileSync(file,b);cache.delete(file)
}
const buffer=t=>new Float64Array(n(t)),peak=x=>x.reduce((a,v)=>Math.max(a,Math.abs(v)),0)
function energy(x,t=0,d=20){let sum=0,i=n(t),end=i+n(d);for(;i<end;i++)sum+=(x[i]||0)**2;return db(Math.sqrt(sum/n(d)))}
function hottest(x,t,d,w=10){let hi=-160,time=0;for(let k=0;k<=d-w;k+=2){let v=energy(x,t+k,w);if(v>hi){time=k;hi=v}}return [hi,time]}
function filter(x,f,type,amount=0,Q=.707){
 let w=2*Math.PI*f/S,c=Math.cos(w),a=Math.sin(w)/(2*Q),A=10**(amount/40)
 const [b0,b1,b2,a0,a1,a2]=type==='eq'?[1+a*A,-2*c,1-a*A,1+a/A,-2*c,1-a/A]:type==='hp'?[(1+c)/2,-(1+c),(1+c)/2,1+a,-2*c,1-a]:[(1-c)/2,1-c,(1-c)/2,1+a,-2*c,1-a]
 let x1=0,x2=0,y1=0,y2=0
 return x.map(v=>{const y=(v*b0+x1*b1+x2*b2-a1*y1-a2*y2)/a0;x2=x1;x1=v;y2=y1;y1=y;return y})
}

// Trim, resample, and set each layer relative to its strongest 12 ms window.
// A varying rate only bends the original sample. No generated noise or oscillators.
function build(id,duration,target,limit,window,design) {
 const outbuf=buffer(duration)
 function layer(name,from,to,ms,rate,level,hp,lp,attack,fade,bend=0,eq=[]){
    const offset=n(to),length=n(ms),raw=tape(name)
    assert(offset+length<=outbuf.length,id+' '+name+' duration')
    const start=n(from),speed=rate+bend
    assert(start>=0&&start+Math.ceil(length*(rate+speed)/2)+2<raw.length,id+' '+name+' source')
    const history=Math.min(start,n(21))
    let x=raw.slice(start-history,start+Math.ceil(length*(rate+speed)/2)+4)
    if(hp)x=filter(x,hp,'hp')
    if(lp)x=filter(x,lp,'lp')
    for(const [freq,amount,q] of eq)x=filter(x,freq,'eq',amount,q)
    let pos=history
    const y=new Float64Array(length)
    for(let i=0;i<length;i++){
        const j=Math.floor(pos),u=pos-j
        y[i]=(x[j]*(1-u)+x[j+1]*u)*smooth(i/Math.max(1,n(attack)))*smooth((length-1-i)/Math.max(1,n(fade)))
        pos+=rate+bend*i/length
    }
    const top=hottest(y,0,ms,Math.min(12,ms))[0]
    assert(top>-72,id+' '+name+' silent')
    const gain=amp(level-top)
    for(let i=0;i<length;i++)outbuf[i+offset]+=y[i]*gain
    manifest.push([id,sources[name]||'V216/sun'+name,from,to,ms,rate,speed,level,hp,lp,attack,fade,eq.map(v=>v.join(':')).join('|')].join(','))
 }
 design(layer)
 // Return the first rebound's accent to the V216 crest instead of
 // letting the new crackle put the accent too close to the wall.
 if(id==='Spring1'||id==='Spring3'){
   const lead=id==='Spring1'?45:85
   for(let i=n(lead);i<outbuf.length;i++){
     const ms=i*1000/S-lead
     if(lead===45)outbuf[i]*=1+.16*smooth((ms-27)/21)*smooth((80-ms)/22)
     else outbuf[i]*=1-.47*smooth((ms-57)/46)
   }
 }
 const gain=amp(target-hottest(outbuf,0,duration,window)[0])
 // Keep transient headroom without flattening the body or raising the tail.
 const knee=limit*.80
 const master=outbuf.map(v=>{
    v*=gain
    return Math.abs(v)<=knee?v:Math.sign(v)*(knee+(limit-knee)*Math.tanh((Math.abs(v)-knee)/(limit-knee)))
 })
 assert(Math.abs(hottest(master,0,duration,window)[0]-target)<1.35,id+' headroom')
 assert(!written.has(id)&&peak(master)<=limit+.0001&&master.at(-1)===0,id)
 if(id.startsWith('Spring')){
    const lead=n([0,45,65,85][+id.at(-1)])
    assert(master.slice(0,lead).every(v=>v===0)&&peak(master.slice(lead,lead+n(9)))>.005,id+' shifted')
 }
 save(out+'sun'+id+'.wav',master);written.add(id)
 console.log(id,duration+'ms',hottest(master,0,duration,window)[0].toFixed(2)+'dB RMS',db(peak(master)).toFixed(2)+'dBFS')
}
const bodyEQ=[[360,-2.7,.88],[1840,1.35,.86]]
// Preserve the spring's quiet lead exactly. The wall crack stops well before
// it. The outgoing flame gets hotter on each bounce and thins before impact.
for(let k=1;k<=3;k++){
 const lead=[0,45,65,85][k], bank='Bank'+k, spring='Spring'+k
 build(bank,lead+23,[0,-13.84,-12.48,-11.36][k],.87,14,L=>{
   const len=[0,30,39,51][k]
   L(bank,0,0,len+4,1,0,0,0,.12,6)
   L('blast',[0,359,365,354][k],.4,len,1.22-k*.059,-5.4,970,9450,.36,8,-.156)
   L('coal',302,1,len+3,1.13-k*.073,-6.8,67,671,.8,11,-.107)
   L('fire',2168,1,16+k*3,1.274,-8.6,1940,8170,.31,8)
 })
 const dur=[0,139,152,145][k]
 build(spring,lead+dur,[0,-13.72,-11.91,-11.52][k],.95,30,L=>{
   L(spring,lead,lead,dur-1,1,0,0,0,.06,4)
   L('fire',[0,12235,10130,1304][k],lead+1,[0,117,132,111][k],.786+.032*k,-8.91+.39*k,1030,9410,.92,46,.293)
   L('coal',364,lead+2,97,.773+.08*k,-10.6+.75*k,115,1710,2.42,52,.225)
   L('fire',10548,lead+9,dur-17,1.08,-11.2+.83*k,270,4310,6,62,.21,bodyEQ)
 })
}
// A spent projectile has no outgoing whistle. Keep its tumbling chips
// below a body hit even on the highest tier.
build('Cinder',439,-13.04,.791,24,L=>{
 L('blast',275,0,236,1.23,0,76,5390,.65,136,-.063,bodyEQ)
 L('coal',333,1,119,.79,-4.9,110,5300,.51,62)
 L('blast',922,47,366,1.168,-7.2,551,9290,7,244,-.29)
 L('fire',10602,37,394,.893,-10.4,140,4030,16,238,-.14)
})
// Strike on contact. A heavy direct hit stays dense, with the second
// pressure wave printed into Breach. Piercing has its own tearing entry.
build('Hit3',451,-10.48,.947,30,L=>{
 L('blast',279,0,291,1.223,0,63,8760,.57,182,-.127,bodyEQ)
 L('Hit3',0,0,141,1,-4.48,166,8310,.41,77)
 L('fire',2177,1,86,1.187,-4.96,1830,9620,.52,49,-.27)
 L('coal',412,16,219,1.1,-7.29,191,7300,2,102,-.146)
 L('fire',10476,54,383,.947,-9.95,210,4700,26,217,-.11)
})
build('Breach',817,-10.98,.917,30,L=>{
 L('fire',2033,90,591,.863,0,49,3590,1,371,-.15,bodyEQ)
 L('blast',279,91,376,.816,-4.38,49,1120,.67,231,-.053)
 L('coal',376,110,437,.887,-8.4,190,6900,7,271,-.093)
 L('blast',840,197,604,1.047,-10.28,461,8310,17,344,-.211)
})
build('Pierce',942,-10.69,.93,30,L=>{
 L('fire',12239,0,102,1.022,-1.44,1490,9410,.61,48,.42)
 L('fire',10135,8,93,1.17,-5.08,510,7690,5,42,.34)
 L('coal',436,23,101,1.396,-6.47,693,8720,.98,37)
 L('blast',279,76,584,.846,0,43,4000,.95,356,-.12,[[321,-3.7,.87],[106,1.5,.62]])
 L('fire',2035,78,681,.789,-1.43,55,6020,.8,428,-.112,bodyEQ)
 L('fire',10513,166,678,.914,-7.2,237,5170,21,395,-.208)
 L('blast',913,243,683,.947,-8.45,521,9440,22,371,-.108)
})
// Three root ignitions, 200 ms apart on a stationary target. Only the
// final corona gets the sub hit and the long, broken-up wash.
build('Seal',157,-13.42,.689,20,L=>{
 L('coal',288,0,139,1.22,0,108,5150,.6,80,-.039)
 L('fire',1342,2,113,1.16,-2.86,833,8910,.71,81,.238)
 L('fire',10481,9,145,.952,-6.6,220,6050,5,82,.206)
})
build('Seal2',182,-12.43,.735,20,L=>{
 L('fire',1267,0,178,.911,0,174,8690,1.23,73,.489,bodyEQ)
 L('blast',368,1,78,1.26,-4.2,145,3150,.47,46)
 L('fire',10127,38,129,.934,-3.9,811,7160,6,68,.37)
 L('coal',343,71,106,.989,-6.5,101,1620,3,61,.099)
})
build('Seal3',568,-11.19,.83,24,L=>{
 L('fire',10161,0,141,1.022,-3.18,402,9200,.8,72,.13)
 L('blast',279,12,267,1.189,-2.12,60,2959,.69,176,-.07)
 L('fire',2034,20,309,1.036,0,75,3591,1,183,-.15,bodyEQ)
 L('coal',317,26,467,.913,-7.7,135,6910,10,230,-.24)
 L('fire',10555,83,469,1.134,-7,325,6570,15,248,-.244)
 L('blast',1037,107,392,1.22,-9.54,976,8170,21,219)
})
for(const name of fs.readdirSync('Audio-V216').filter(f=>f.endsWith('.wav')).sort()){
 const id=name.slice(3,-4)
 if(written.has(id))continue
 const original=fs.readFileSync('Audio-V216/'+name)
 if(verify)assert(fs.readFileSync(out+name).equals(original),name)
 else fs.writeFileSync(out+name,original)
 manifest.push(id+',V216/sun'+id+',unchanged')
}
const edits=manifest.join('\n')+'\n'
if(verify)assert.equal(fs.readFileSync(work+'edits.csv','utf8'),edits)
else fs.writeFileSync(work+'edits.csv',edits)
assert.equal(written.size,13)
assert.equal(fs.readdirSync(out).filter(f=>f.endsWith('.wav')).length,29)
console.log('PASS 29 clips, 13 edits using original video cuts, 16 unchanged, three exact V216 spring leads')
