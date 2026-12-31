// V190. Deterministic mono game SFX, authored in samples, no external takes.
// Time in seconds. Each take has a deliberate onset and runs out naturally.
// A short pressure transient, resonating shell, swept jet, breaking embers.
const fs=require("node:fs"), path=require("node:path"), assert=require("node:assert/strict")
const dir=path.join(__dirname,"Audio-V190"), sr=44100, tau=2*Math.PI
const {abs,sin,cos,PI,exp,sqrt,tanh,min,max,round}=Math
let seed=190
const random=()=>((seed=(Math.imul(1664525,seed)+1013904223)>>>0)/4294967296)
const attack=(x,u)=>1-exp(-x/u)
const pulse=(x,rise,decay)=>x<0?0:attack(x,rise)*exp(-x/decay)
const drop=(x,from,to,tau0)=>x<0?0:sin(tau*(to*x+(from-to)*tau0*(1-exp(-x/tau0))))
function low(){
    let value=0
    return (x,hz)=>(value+=(1-exp(-tau*hz/sr))*(x-value))
}
function resonator(){
    let a=0,b=0
    return function(sample,hz,band){
        const r=exp(-PI*band/sr),out=sample+2*r*cos(tau*hz/sr)*a-r*r*b
        const v=(out-b)*sqrt(1-r)
        b=a; a=out
        return v
    }
}
const clips={}
function synth(name,duration,fn,drive=1.47,peak=.79){
    const n=round(duration*sr),buf=new Float64Array(n)
    const bass=low(),lo=low(),hi=low(),air=low(),dc=low(),out=low()
    const jet=resonator(),tear=resonator(),chest=resonator()
    for(let j=0;j<n;j++){
        const t=j/sr,noise=random()*2-1
        const sub=bass(noise,110)*11,body=lo(noise,440)*6-sub*.4
        const fire=hi(noise,2200)*2.5-body*.32,edge=noise-air(noise,5300)
        const raw=fn(t,{sub,body,fire,edge,noise,jet,tear,chest})
        const v=tanh(raw*drive)
        buf[j]=(out(v,12000)-dc(v,38))*min(1,t*11500)*min(1,(duration-t)/.014)**2
    }
    let p=0
    for(let j=0;j<n;j++)p=max(p,abs(buf[j]))
    for(let j=0;j<n;j++)buf[j]*=peak/p
    buf[n-1]=0
    clips[name]=buf
}
function splinters(count,length){
    const burst=Array.from({length:count},()=>[.009+random()*length,.00055+random()*.003,random()*.57+.27])
    return (t,n)=>burst.reduce((s,[start,len,amp])=>s+amp*pulse(t-start,.00016,len),0)*n
}
// Inward air sweep. The latch dies before a rapid release.
synth("sunDraw",.233,(t,{jet,noise,edge,body})=>{
    const f=t/.233
    return (.37*jet(noise,300+1170*f*f,370)+.16*edge+.14*body)*sin(PI*f)**1.65*(.33+.67*f)
},1,.52)
synth("sunLatch",.091,(t,{noise,tear,edge})=>
    .6*tear(noise,3650-2050*t/.091,485)*pulse(t,.0008,.017)+
    .28*drop(t,1980,462,.011)*pulse(t,.0003,.018)+.45*edge*pulse(t,.001,.016),1.18,.62)
for(const k of [1,2,3]){
    const ash=splinters(2+k*2,.022+.032*k)
    synth("sunFire"+k,[0,.123,.186,.264][k],(t,{body,fire,edge,sub,noise,chest,tear})=>{
        const hit=(1.27*edge+.59*fire+.51*drop(t,2200,380,.0014))*pulse(t,.00017,.0038+.00043*k)
        const shell=chest(noise,1840-310*k+410*exp(-t*116),440)
        const snap=(.54*shell+.64*fire)*pulse(t-.001,.0008,.011+.004*k)
        const thud=drop(t-.0016,440-49*k,129-23*k,.011+.0025*k)
        const mass=(thud*.79+.24*body+.12*sub)*pulse(t-.0016,.0011,.017+.009*k)
        const roar=tear(noise,1500*exp(-t*36)+250,440)
        return hit+snap+mass+(.29*roar+.28*body)*pulse(t-.007,.004,.012+.019*k)+.25*ash(t,edge)
    },1.32+.093*k,.7+.05*k)
}
// Doppler-like acceleration, immediate jet plus a dissipating air wake.
synth("sunRush",.157,(t,{jet,tear,noise,fire,edge,body})=>{
    const v=exp(-t*36)
    const sweep=jet(noise,3940*v+392,630)*.61+tear(noise,1870*v+169,305)*.47
    return (.32*fire+.19*edge+1.3*sweep)*pulse(t,.0035,.044)+body*.42*pulse(t-.012,.0033,.054)+.29*drop(t,2480,301,.022)*pulse(t,.004,.032)
},1.44,.72)
for (const k of [1,2,3]){
    const spray=splinters(2+k,.062)
    synth("sunBank"+k,[0,.146,.137,.119][k],(t,{edge,jet,tear,noise,fire,body})=>{
        const crack=(1.26*edge+.81*fire+.47*drop(t,3100,866,.0018))*pulse(t,.00013,.0044)
        const ric=jet(noise,1300+380*k+2630*(1-exp(-t*85)),510)
        const fling=tear(noise,429+(1650+642*k)*exp(-max(0,t-.012)*51),435)
        const whip=drop(t-.003,2500+k*660,360+k*97,.009+k*.002)
        const flick=.46*ric*pulse(t-.002,.0004,.009)+(.59*fling+.23*fire+.33*whip)*pulse(t-.005,.0017,.029)
        const shell=drop(t,435+38*k,92+14*k,.0092)*pulse(t,.0009,.023)
        return crack+(.53+.06*k)*shell+.29*body*pulse(t,.0013,.021)+flick+.31*spray(t,edge)+(.135*fire+.138*body)*pulse(t-.022,.0017,.035)
    },1.51,.76+.029*k)
}
for(const k of [1,2,3]){
    const grit=splinters(5*k,.041+.064*k)
    synth("sunHit"+k,[0,.137,.265,.429][k],(t,{body,edge,noise,sub,fire,jet,chest,tear})=>{
        const strike=(.94*fire+edge+jet(noise,940+2390*exp(-t*194),640)*.67)*pulse(t,.00015,.006)
        const bend=drop(t,309-11*k,101-15*k,.0087)*.81
        const hull=chest(noise,213+267*exp(-t*121),135)
        const kick=(bend+.39*hull+.23*body)*pulse(t,.00072,.013+.009*k)
        const scorch=tear(noise,810*exp(-t*24)+231,241)
        const plume=(scorch*.41+body*.44+fire*.23+sub*.13)*pulse(t-.006,.0026,.009+.018*k)
        const boom=k===1?0:(.44*drop(t-.021,141,61,.018)+sub*.14+fire*.13)*pulse(t-.021,.002,.023*k)
        return strike+kick+plume+boom+.21*grit(t,edge+fire*.41)
    },1.41+.071*k,.73+.049*k)
}
const chips=splinters(10,.293)
synth("sunBreach",.448,(t,{edge,body,sub,fire,noise,tear,jet})=>{
    const rip=jet(noise,410+3850*exp(-t*47),464)
    const low=tear(noise,1030*exp(-t*54)+150,165)
    return (rip*.63+edge*.53)*pulse(t,.00046,.021)+
        (.46*body+.47*low+.714*drop(t-.007,176,56,.018))*pulse(t-.007,.0018,.056)+
        (.36*sub+.24*fire+.34*body)*pulse(t-.049,.003,.103)+.51*chips(t,fire+edge*.39)
},1.56,.84)
function wav(buf,scale=1){
    const d=Buffer.alloc(44+2*buf.length)
    d.write('RIFF');d.writeUInt32LE(d.length-8,4);d.write('WAVEfmt ',8)
    d.writeUInt32LE(16,16);d.writeUInt16LE(1,20);d.writeUInt16LE(1,22)
    d.writeUInt32LE(sr,24);d.writeUInt32LE(sr*2,28);d.writeUInt16LE(2,32);d.writeUInt16LE(16,34);d.write('data',36);d.writeUInt32LE(d.length-44,40)
    buf.forEach((v,i)=>d.writeInt16LE(round(max(-1,min(1,v*scale))*32767),44+2*i))
    return d
}
if(!process.argv.includes('--verify'))fs.mkdirSync(dir,{recursive:true})
const rms=a=>sqrt(a.reduce((s,x)=>s+x*x,0)/a.length)
for(const [name,a] of Object.entries(clips)){
    const file=path.join(dir,name+'.wav')
    const blocks=[]
    for(let j=0;j<a.length;j+=441) blocks.push(rms(a.slice(j,j+441)))
    const at=10*blocks.indexOf(max(...blocks))
    assert(a[0]===0&&a.at(-1)===0)
    if(name!=='sunDraw')assert(at<=30&&rms(a.slice(0,441))>.108,name+' onset '+at)
    if(process.argv.includes('--verify'))assert.deepEqual(wav(a),fs.readFileSync(file))
    else fs.writeFileSync(file,wav(a))
    console.log(name,round(1000*a.length/sr)+'ms',at+'ms',round(20*Math.log10(max(...blocks)))+'dB RMS')
}
