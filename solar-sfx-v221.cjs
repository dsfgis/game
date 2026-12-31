// V221. Offline edits of supplied recordings and project sound effects.
// Run node solar-sfx-v221.cjs --verify with the original videos to check the exact cuts.
const fs=require('node:fs'),assert=require('node:assert/strict'),cp=require('node:child_process'),path=require('node:path')
const root=process.env.SOLAR_VIDEO_DIR||path.join(process.env.USERPROFILE,'Documents/xwechat_files/wxid_dpmtgzudoe4722_621b/msg/video/2026-12')
const sources={"fire":"68d7e2bc8c0835267ded91dd76e6c8b8.mp4","coal":"1c5a2e2d9ee24be102329569e1e92a36.mp4","blast":"e0b085e84cddd7436a621db7b4009fbe.mp4",stone:"c094eaa1768f1a021289f0896736c620.mp4",gust:"4c5c9cfab2d52c14f7b428f5ae637d27.mp4"}
const ff=process.env.FFMPEG||path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const cache=new Map(),S=44100,n=ms=>Math.round(ms*S/1e3)
function tape(id){
 if(cache.has(id))return cache.get(id)
 const file=sources[id]?path.join(root,sources[id]):'Audio-V'+(id.startsWith('old.')?216:219)+'/sun'+id.replace(/^old\./,'')+'.wav'
 const b=cp.execFileSync(ff,['-loglevel','error','-i',file,'-vn','-af','asetpts=N/SR/TB','-ac','1','-ar','44100','-f','f32le','-'],{maxBuffer:8*1024*1024})
 const x=Float64Array.from(new Float32Array(b.buffer,b.byteOffset,b.length/4))
 cache.set(id,x)
 return x
}

const verify=process.argv.includes('--verify'), work='work/FirePea221/', out=(process.env.SOLAR_DRAFT?work+'draft/':'')+'Audio-V221/'
// The regression suite can verify the shipped files without the source videos.
const hash=f=>require('node:crypto').createHash('sha256').update(fs.readFileSync(f)).digest('hex')
function bankFiles(){
 const files=fs.readdirSync(out).filter(f=>f.endsWith('.wav')).sort()
 assert.equal(files.length,29)
 return Object.fromEntries(files.map(f=>[f,hash(out+f)]))
}
if(process.argv.includes('--check-bank')){
 const expected=JSON.parse(fs.readFileSync(work+'bank.json','utf8'))
 assert.deepEqual(bankFiles(),expected)
 assert.equal(Object.keys(expected).filter(f=>expected[f]!==hash('Audio-V219/'+f)).length,24)
 console.log('PASS 29 V221 clips, 24 new edits, 5 V219 originals')
 process.exit(0)
}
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
function build(id,duration,target,limit,window,design,overlap=0) {
 let outbuf=buffer(duration+overlap)
 function layer(name,from,to,ms,rate,level,hp,lp,attack,fade,bend=0,eq=[]){
    const offset=n(to),length=n(ms),raw=tape(name)
    assert(offset+length<=outbuf.length+1,id+' '+name+' duration')
    const start=n(from),speed=rate+bend
    assert(start>=0&&start+Math.ceil(length*(rate+speed)/2)+2<raw.length,id+" "+name+" "+from+" source")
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
    manifest.push([id,sources[name]||(name.startsWith('old.')?'V216/sun'+name.slice(4):'V219/sun'+name),from,to,ms,rate,speed,level,hp,lp,attack,fade,eq.map(v=>v.join(':')).join('|')].join(','))
 }
 design(layer)
 // Retain the V216 spring accents despite the added, lower impact layer.
 if(id.startsWith("Spring")){
   const k=Number(id.at(-1)), lead=[0,45,65,85][k], center=[0,55,45,33][k]
   for(let i=n(lead);i<outbuf.length;i++){
     const t=i*1000/S-lead, weight=smooth(1-Math.abs(t-center)/24)
     outbuf[i]*=amp((k===2?.84:1.66)*weight-(k===3?3.7*smooth((t-55)/45):0))
   }
 }
 // Let the tear finish before the deep strike takes over. Make room
 // for a new intake once the last ring spreads, keeping its crackle.
 if(id==="Seal3"||id==="Pierce"){
   for(let i=0;i<outbuf.length;i++){
     const t=i*1000/S
     const gainDb=id==="Seal3"?-6.8*smooth((t-187)/265)
        :2.65*smooth((t-75)/27)*(1-smooth((t-153)/60))-2.5*smooth((t-215)/182)
     outbuf[i]*=amp(gainDb)
   }
 }
 // Equal-power overlap at the internal splice. The loop seam is cut
 // from adjacent samples in the middle of the original recording.
 if(overlap){
   const x=outbuf, r=n(overlap), z=n(duration), start=Math.floor(z/2)
   outbuf=Float64Array.from({length:z},(_,i)=>{
     const j=(i+start)%z
     if(j>=r)return x[j]
     const w=smooth(j/(r-1))
     return x[j]*Math.sqrt(w)+x[z+j]*Math.sqrt(1-w)
   })
 }
 const gain=amp(target-hottest(outbuf,0,duration,window)[0])
 // Keep transient headroom without flattening the body or raising the tail.
 const knee=limit*.80
 const master=outbuf.map(v=>{
    v*=gain
    return Math.abs(v)<=knee?v:Math.sign(v)*(knee+(limit-knee)*Math.tanh((Math.abs(v)-knee)/(limit-knee)))
 })
 assert(Math.abs(hottest(master,0,duration,window)[0]-target)<1.35,id+' headroom')
 assert(!written.has(id)&&peak(master)<=limit+.0001&&(overlap?Math.abs(master.at(-1)-master[0])<.16:master.at(-1)===0),id)
 if(id.startsWith('Spring')){
    const lead=n([0,45,65,85][+id.at(-1)])
    assert(master.slice(0,lead).every(v=>v===0)&&peak(master.slice(lead,lead+n(9)))>.005,id+' shifted')
 }
 save(out+'sun'+id+'.wav',master);written.add(id)
 console.log(id,duration+'ms',hottest(master,0,duration,window)[0].toFixed(2)+'dB RMS',db(peak(master)).toFixed(2)+'dBFS')
}

// Use only the clean attack of stone (9.69-10.14) and the air sweep in
// gust (8.42-8.99). Leave the later voices and alarm out of the bank.
const warm=[[390,-2.6,.85],[2350,-1.7,1.1]]
const hiss=[[1100,-5,.79],[1980,-3.1,1.2],[3750,-4,.89]]
const clean=[[340,-2.3,.8],[915,1.5,.85],[4100,-2.8,.95]]
// Let the eddies and little coal fractures in the recordings carry the rhythm.
build('Draw',2000,-14.2,.765,65,L=>{
 L('coal',427,0,1270,.784,-6.6,146,5250,131,390,.139,hiss)
 L('fire',2460,3,1956,.597,-4,53,645,320,389,.16,warm)
 L('blast',988,89,1138,.89,-12,1100,7060,175,420,-.025)
 L('fire',12940,191,720,.732,-6,268,2750,260,182,.232,clean)
 L('gust',8440,306,649,.564,-6.8,108,2450,305,226,.37)
 L('fire',11778,566,440,.634,-4,580,5960,240,99,.414,clean)
 L('coal',559,834,1122,.666,-3.7,150,7120,379,132,.349,clean)
 L('fire',2469,828,1159,.791,-1.5,61,1133,542,177,.287,warm)
 L('blast',1161,996,913,.932,-8.6,725,5760,224,288,.181)
 L('gust',8420,1088,840,.437,-2.7,142,2350,434,198,.339)
 L('fire',9316,1177,795,.773,-1.3,498,5040,466,124,.457,clean)
 L('fire',11761,1456,482,.703,-6.2,1770,6990,316,71,.594)
})
build('Step',232,-16,.704,29,L=>{
 L('coal',288,0,206,1.108,0,121,3860,2,158,-.047)
 L('fire',12122,0,168,1.03,-3.9,452,6540,9,106,.452,clean)
 L('blast',1184,21,209,1.36,-9,878,7930,13,157,-.238)
})
build('Latch',394,-13.7,.786,36,L=>{
 L('stone',9700,0,184,1.32,0,71,1030,.92,124,-.22)
 L('fire',12211,0,190,1.156,-4.2,546,7000,2,133,-.361,clean)
 L('fire',10340,12,300,1.081,-4.1,149,2580,21,212,-.278)
 L('blast',1065,41,346,1.159,-7,408,7584,12,223,-.329)
 L('coal',522,28,360,.971,-6.6,222,5470,49,286,-.182)
})
// A long non-metronomic hold with a rolling low flame and separated cinders.
build('Hold',3220,-14.9,.695,65,L=>{
 L('fire',2304,0,3500,.605,0,50,572,85,98,.014,warm)
 L('fire',12486,0,1920,.732,-5.6,215,2290,106,630,.087,clean)
 L('fire',2538,1312,2188,.7,-4.3,222,2440,615,135,-.116,clean)
 L('coal',513,0,1660,.638,-9,214,5420,115,370,.067,hiss)
 L('coal',465,1060,1560,.791,-8.4,351,5190,435,526,-.178,hiss)
 L('coal',486,2151,1349,.715,-9.1,378,4800,321,108,.135,hiss)
 L('gust',8460,341,799,.526,-4.2,116,1540,215,472,.085)
 L('fire',2554,1784,841,.811,-6.6,462,3650,265,372,.171,clean)
 L('gust',8435,2609,673,.792,-5.9,154,1660,270,348,-.147)
 L('blast',994,47,1021,.87,-9,557,8130,121,565,.15)
 L('blast',1255,1208,661,1.132,-9,786,7110,78,337,-.15)
 L('blast',1045,1891,1253,.719,-8.3,899,7560,134,458,.062)
},280)
// A moving air recording. The game controls its speed, volume and near-wall dip.
build('Flight',1660,-14.4,.695,70,L=>{
 L('fire',2463,0,1870,.864,-.32,71,2150,94,82,-.053,warm)
 L('coal',442,0,1220,.93,-5,246,5160,120,465,-.181,hiss)
 L('coal',528,801,1069,.774,-5.2,185,4870,305,78,.194,hiss)
 L('gust',8461,0,721,.703,-2.8,202,3620,170,270,-.087)
 L('fire',2841,318,981,.757,-4.6,482,4210,235,503,.135,clean)
 L('blast',1150,743,1037,.863,-11.8,1721,7820,364,438,.027)
},210)
for(let k=1;k<=3;k++){
 const m=k-1
 build('Fire'+k,287+65*m,-13.46+1.68*m,.807+.051*m,28,L=>{
   L('coal',287,0,157+m*13,1.305-.149*m,0,135,4450,1.4,103,-.208,clean)
   L('fire',12044+31*m,0,178+19*m,1.281-.11*m,-3.8,462,7020,13,119,.38,clean)
   L('Fire'+k,0,0,91+24*m,1.016,-5.1+1.74*m,87,3160,.65,66,-.125,warm)
   if(m)L('stone',9699,0,93+m*33,1.428-.174*m,-4.2+2.48*m,55,824,1,88,-.187)
   if(k===3)L('blast',254,0,98,1.238,-3.1,98,3980,.65,51,-.235,clean)
   L('gust',8457,12,259+m*55,1.404-.172*m,-5.2,196,2860,21,207,-.255)
   L('blast',1094,47,235+m*62,1.335-.106*m,-12,876,6211,17,203,-.18)
 })
}
build('Rush',352,-15.91,.736,55,L=>{
 L('fire',12028,0,267,1.03,-1.6,724,5880,42,181,.39,clean)
 L('coal',510,11,334,1.09,-3.6,229,4033,51,238,-.185)
 L('gust',8458,1,321,.871,-3.2,181,1966,48,225,.201)
})

// The impact is a short dull thump. Its tail curls back towards release.
// Print the dry lead into the take so short legs can seek instead of queueing.
for(let k=1;k<=3;k++){
 const lead=[0,45,65,85][k], d=lead-3
 build('Bank'+k,lead+12,[-99,-14.23,-12.78,-11.32][k],.871,14,L=>{
   L('old.Bank'+k,0,0,d,1,0,51,7770,.18,11,-.108)
   L('Bank'+k,0,0,d,1,-6.8,71,1461,.25,16,-.132,warm)
   L('stone',9699,0,d,.967-k*.039,-6.1+k*.71,55,631,.43,18,-.22)
   L('coal',312,3,d,.912,-9,129,3165,.62,17,-.212)
   L('gust',8535,7,d-5,1.01,-11.6,149,2099,d*.48,10,-.364)
 })
 const dur=[0,168,174,161][k], rise=[0,15,20,23][k]
 build('Spring'+k,lead+dur,[0,-13.47,-11.83,-11.54][k],.929,30,L=>{
   // Keep the V216 pitch arc out in front, with cooked V219 low end underneath.
   L('old.Spring'+k,lead,lead,[0,138,151,143][k],1,0,0,0,.09,12)
   L('Spring'+k,lead,lead,[0,135,148,142][k],1,-9.4+k*.56,59,714,1.4,58)
   L('gust',8460+13*k,lead+1,dur-3,.75,-7.2+k*.38,97,2280,8,96,.731,clean)
   L('fire',[0,12207,9885,12138][k],lead+5,dur-10,.771+.103*k,-11.4+k*1.05,495,5810,rise,85,.584,clean)
   L('coal',434,lead+12,dur-26,.889,-13.1+.9*k,210,3890,17,90,.213)
   if(k===3)L('blast',348,lead+7,102,1.319,-10.3,70,630,7,73,-.147)
 })
}
// A short heat burst on ordinary contacts. Keep the hard pressure crest for a pierce.
for(let k=1;k<3;k++)build('Hit'+k,284+45*k,-13.08+1.02*k,.849,30,L=>{
 L('Hit'+k,0,0,125,1,0,81,5944,.79,48,-.153,clean)
 L('fire',10278,0,133,1.277,-4.5,274,3744,.85,88,-.177)
 L('coal',315,9,168,.912,-6.5,351,4310,6,91,-.185)
 L('blast',1122-89*k,26,233+45*k,1.284,-8.1,253,7161,10,169,-.231)
 L('gust',8445,15,212+33*k,1.275,-6.75,105,1520,21,177,-.154)
})
build('Hit3',458,-10.94,.91,30,L=>{
 L('Hit3',0,0,246,1,0,58,5840,.63,129,-.062,clean)
 L('stone',9699,1,209,1.151,-3,63,2274,.74,144,-.105)
 L('coal',318,18,235,1.056,-6.2,186,5440,14,154,-.183)
 L('blast',1091,53,381,1.165,-7.4,273,7270,9,243,-.173)
 L('fire',2577,31,408,.974,-9.4,169,3155,41,249,-.081)
})
build('Breach',745,-11.68,.847,35,L=>{
 L('Breach',90,61,610,1,0,48,2925,3,361)
 L('gust',8518,69,472,.835,-6,76,1744,31,251,-.171)
 L('blast',943,158,573,1.01,-7.43,330,7050,29,359,-.128)
})
// Tear -> traverse -> break out. Delay is part of the recording, not a timer.
build('Pierce',982,-9.94,.904,30,L=>{
 L('fire',12209,0,111,1.112,-.5,897,8300,.23,49,.43,clean)
 L('coal',293,1,99,1.223,-1.73,238,3290,.32,56,.19)
 L('blast',373,0,35,1.297,-3.36,308,5340,.23,21,-.261)
 L('fire',9946,19,88,1.229,-4.75,435,6270,13,37,.39)
 L('gust',8493,17,110,.915,-2.7,92,2320,13,43,.557)
 L('Pierce',76,89,813,1,0,43,4140,.83,317)
 L('blast',253,88,519,.993,-1.85,54,5668,.72,329,-.176,clean)
 L('stone',9699,107,414,.93,-3.25,56,1220,4,282,-.167)
 L('fire',10386,134,539,.874,-6.65,164,4080,15,298,-.154,warm)
 L('blast',974,236,721,.997,-6.57,556,8074,15,481,-.134)
 L('coal',545,251,715,.931,-8.3,323,4361,37,484,-.237)
})

// Keep the volley soft enough to read the ignitions. A single cast also
// decays naturally if its second and third pellets never make contact.
build('Salvo',243,-15.24,.736,28,L=>{
 L('fire',12065,0,145,1.243,-1.6,504,5012,2,93,.239,clean)
 L('coal',301,0,125,1.271,-5,135,2667,.65,97,.29)
 L('gust',8513,5,217,1.171,-1.3,112,1748,32,145,.256)
 L('blast',1209,31,186,1.294,-9,788,7304,4,139,-.144)
})
for(let k=1;k<=3;k++){
 const span=[0,367,400,1080][k], name=k===1?'Seal':'Seal'+k
 build(name,span,[0,-13.8,-12.65,-11.32][k],.863,30,L=>{
  const rate=[0,1.047,1.008,.969][k]
  // One rolling take distributed across the three layers at nominal 200 ms
  // intervals. Different octaves and lengths let late arrivals decay cleanly.
  const time=(k-1)*200
  L('fire',2512+.73*time,0,span-1,.73/rate,-4.5-k*.3,95,2562,k===1?7:32,k===3?663:171,0,warm)
  L('blast',967+.755*time,14,span-31,.755/rate,-6.6-k*.3,748,7600,23,k===3?513:152)
  if(k===1){
   L('coal',289,0,213,1.202,0,113,5112,.85,117,-.229)
   L('fire',12084,3,239,.968,-2.25,593,6816,5,142,.169,clean)
   L('gust',8466,56,292,.759,-4.9,225,2484,59,166,.326)
  }else if(k===2){
   L('gust',8439,0,335,1.167,0,71,3574,11,181,-.306)
   L('fire',9893,3,207,.79,-2.9,526,6311,12,93,.37,clean)
   L('coal',498,52,320,.864,-3.9,236,5016,45,171,.126,hiss)
   L('blast',382,0,123,1.116,-4.6,76,1460,3,91,-.243)
  }else{
   L('fire',12161,0,125,1.29,-5.4,436,6080,.8,75,-.292)
   L('stone',9700,43,370,.942,0,53,2989,1.3,183,-.134)
   L('Seal3',16,48,483,.956,-2.2,82,3274,1.31,253,-.159)
   L('gust',8455,51,602,.861,-4.4,92,1895,65,315,-.189)
   L('fire',10588,127,868,.885,-5.3,319,5225,64,619,-.144,clean)
   L('coal',537,179,869,.982,-7,431,5905,79,585,-.153,hiss)
   L('blast',929,307,749,.866,-8.5,221,3080,59,492,-.12)
  }
 })
}
assert.equal(written.size,24)
for(const [id,v] of Object.entries(sources))assert(manifest.some(s=>s.includes(v)),id)

for(const name of fs.readdirSync('Audio-V219').filter(f=>f.endsWith('.wav')).sort()){
 const id=name.slice(3,-4)
 if(written.has(id))continue
 const original=fs.readFileSync('Audio-V219/'+name)
 if(verify)assert(fs.readFileSync(out+name).equals(original),name)
 else fs.writeFileSync(out+name,original)
 manifest.push(id+',V219/sun'+id+',unchanged')
}
const edits=manifest.join('\n')+'\n'
if(verify)assert.equal(fs.readFileSync(work+'edits.csv','utf8'),edits)
else fs.writeFileSync(work+'edits.csv',edits)
assert.equal(fs.readdirSync(out).filter(f=>f.endsWith('.wav')).length,29)
if(verify)assert.deepEqual(bankFiles(),JSON.parse(fs.readFileSync(work+'bank.json','utf8')))
else fs.writeFileSync(work+'bank.json',JSON.stringify(bankFiles(),null,2)+'\n')
console.log('PASS 29 clips, '+written.size+' edits, '+(29-written.size)+' retained')
