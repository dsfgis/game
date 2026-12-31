// Review mix, driven by the 60 Hz Studio capture, including repeated cues.
// The client plays its own pooled sources with distance and dynamic ducking.
const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path')
const ff=process.env.FFMPEG||path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const dir='work/FirePea192/'
const capture=fs.readFileSync(process.env.SOLAR_CAPTURE||dir+'final/solar.log','utf8')
const sounds=[...capture.matchAll(/^SUNCUE (\d+) (\w+) ([\d.]+) ([\d.]+) (\w+)/gm)]
const args=['-hide_banner','-loglevel','error','-y','-i',dir+'silent.mp4']
const stack=[],sources=[],frames=328,samples=frames*1470
if(!sounds.length)throw Error('No captured sound cues')
for (const [i,[,tick,key,gain,pitch]] of sounds.entries()){
    const ver=key.startsWith("sun")?192:41
    const input='Audio-V'+ver+'/'+key+'.wav',out='[c'+i+']'
    if(!fs.existsSync(input))throw Error('Missing '+input)
    args.push('-i',input)
    sources.push(out)
    // Mirror the intake/jet fade used in CourtAudio on an early release.
    let fade=''
    if(['sunDraw','sunRush','sunLatch'].includes(key)){
        const next=sounds.slice(i+1).find(t=>['solarFire','solarReady','solarImpact','solarPing','solarIntake','solarSalvo'].includes(t[5]))
        if(next)fade=',afade=t=out:st='+((next[1]-tick)/60)+':d=0.016'
    }
    stack.push('['+(i+1)+':a]asetrate='+Math.round(pitch*44100)+',aresample=44100,volume='+gain+fade+
        ',adelay='+Math.round(1000*tick/60)+',apad=whole_len='+samples+out)
}
stack.push(sources.join('')+'amix=inputs='+sources.length+':duration=shortest:dropout_transition=0,volume='+sources.length+',alimiter=limit=0.91,volume=0.89,atrim=end_sample='+samples+',afade=t=out:st=10.81:d=0.119[a]')
args.push('-filter_complex',stack.join(';'),'-map','0:v','-map','[a]','-c:v','copy','-c:a','aac','-b:a','160k','-movflags','+faststart','FirePea-V192.mp4')
cp.execFileSync(ff,args,{stdio:'inherit'})
console.log('Mixed',sources.length,'SFX cues for',frames,'frames')
