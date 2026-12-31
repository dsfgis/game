// Rebuild using the supplied 2.76 second cannon recording and our existing ice bank.
// node create-drone-audio-v105.cjs <recording.mp4>
const {execFileSync}=require('node:child_process')
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const reference=process.argv[2] && path.resolve(process.argv[2])
assert.ok(reference && fs.existsSync(reference),'Pass the original impact MP4 as the first argument')
process.chdir(__dirname)
const rate=44100,ff='./.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe'
const output='Audio-V105'
fs.mkdirSync(output,{recursive:true})
function read(file,filter='anull'){
    const raw=execFileSync(ff,['-v','error','-i',file,'-vn','-af',filter,'-ar',String(rate),'-ac','1','-f','f32le','pipe:1'],{windowsHide:true})
    return new Float32Array(raw.buffer,raw.byteOffset,raw.length/4)
}
const pitch=k=>'asetrate='+Math.round(rate*k)+',aresample=44100'
const source='atrim=start=0.265:end=2.37,asetpts=PTS-STARTPTS,highpass=f=40'
const frozen=read(reference,source+','+pitch(1.18)+',equalizer=f=2280:t=q:w=1.1:g=2.5')
const heavy=read(reference,source+','+pitch(.96)+',equalizer=f=100:t=q:w=.85:g=2.3')
const crack='Audio-V45/crack.wav',frost='Audio-V41/freeze.wav'
const shatter=read(crack,pitch(1.14)),tinkle=read(crack,pitch(1.62))
const crystals=read(frost,'atrim=start=0.205,'+pitch(1.10)+',highpass=f=1150')
const grit=read(reference,source+',highpass=f=1650,'+pitch(1.07))
const rumble=read(reference,source+',lowpass=f=155,'+pitch(.72))
const out=duration=>new Float32Array(Math.round(rate*duration))
const fade=x=>Math.max(0,Math.min(1,x))
function layer(dst,clip,delay,gain,release,stop){
    const first=Math.round(delay*rate)
    for(let i=0;i<clip.length && i+first<dst.length;i++){
        const t=i/rate
        const env=t<release?1:fade((stop-t)/(stop-release))**2
        dst[i+first]+=gain*env*clip[i]
    }
}
function finish(id,samples,drive){
    const pcm=Buffer.alloc(44+2*samples.length)
    pcm.write('RIFF',0);pcm.writeUInt32LE(pcm.length-8,4);pcm.write('WAVEfmt ',8)
    pcm.writeUInt32LE(16,16);pcm.writeUInt16LE(1,20);pcm.writeUInt16LE(1,22)
    pcm.writeUInt32LE(rate,24);pcm.writeUInt32LE(2*rate,28)
    pcm.writeUInt16LE(2,32);pcm.writeUInt16LE(16,34)
    pcm.write('data',36);pcm.writeUInt32LE(pcm.length-44,40)
    for(let i=0;i<samples.length;i++){
        const end=fade((samples.length-i-1)/(.035*rate))
        const y=.79*Math.tanh(samples[i]*drive/.79)*fade(i/18)*end
        pcm.writeInt16LE(Math.round(y*32767),44+2*i)
    }
    fs.writeFileSync(path.join(output,id+'.wav'),pcm)
}
// A shorter, higher body under the brittle leading break and staggered splinters.
const ice=out(1.03)
layer(ice,frozen,0,.68,.105,.75)
layer(ice,shatter,.002,.86,.13,.18)
layer(ice,crystals,.012,1.08,.62,1.02)
layer(ice,tinkle,.057,.76,.11,.16)
layer(ice,shatter,.173,.29,.1,.16)
for(const [start,hz,gain,tau] of [[.010,1540,.12,.071],[.032,2220,.082,.1],[.066,1090,.114,.146],[.098,3175,.057,.112],[.194,2720,.064,.082],[.291,2260,.044,.113],[.377,3480,.034,.084]]){
    for(let i=Math.round(start*rate);i<ice.length;i++){
        const t=i/rate-start
        const phase=2*Math.PI*hz*t
        ice[i]+=fade(t/.0012)*Math.exp(-t/tau)*gain*(Math.sin(phase)+.28*Math.sin(2.71*phase))
    }
}
finish('droneIce',ice,1.18)
// Preserve the main report, lower echo and falling debris, keeping the onset at the collision.
const blast=out(1.74)
layer(blast,heavy,0,.94,.78,1.72)
layer(blast,rumble,.064,.36,.39,1.23)
layer(blast,grit,.011,.21,.32,.86)
layer(blast,grit,.188,.1,.22,.82)
finish('droneBlast',blast,1.04)
