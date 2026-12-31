// Review mix, driven by the 60 Hz Studio capture, including repeated cues.
// The client plays its own pooled sources with distance and dynamic ducking.
const fs=require('node:fs'),cp=require('node:child_process'),path=require('node:path')
const ff=process.env.FFMPEG||path.resolve('.v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe')
const dir='work/FirePea194/'
const capture=fs.readFileSync(process.env.SOLAR_CAPTURE||dir+'final/solar.log','utf8')
const sounds=[...capture.matchAll(/^SUNCUE (\d+) (\w+) ([\d.]+) ([\d.]+) (\w+)/gm)]
const listen=process.argv.includes('--listen')
const isolated=process.argv.includes('--combo')
const args=['-hide_banner','-loglevel','error','-y','-i',dir+'silent.mp4']
if(listen||isolated)args.push('-f','lavfi','-i','color=black:s=16x16:d=11')
if(listen||isolated)args.splice(4,2)
const stack=[],sources=[],frames=328,samples=isolated?Math.round(11.1*44100):frames*1470
if(!sounds.length)throw Error('No captured sound cues')
for (const [i,[,tick,key,gain,pitch]] of sounds.entries()){
    const ver=key.startsWith("sun")?194:41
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
    if(key.startsWith('sunBank')){
        const hit=sounds.slice(i+1).find(t=>t[2]==='sunHit3'||t[5]==='solarPing')
        if(hit)fade=',afade=t=out:st='+((hit[1]-tick)/60)+':d=0.019'
    }
    stack.push('['+(i+1)+':a]asetrate='+Math.round(pitch*44100)+',aresample=44100,volume='+gain+fade+
        ',adelay='+Math.round(44100*tick/60)+'S,apad=whole_len='+samples+out)
}
stack.push(sources.join('')+'amix=inputs='+sources.length+':duration=shortest:dropout_transition=0,volume='+sources.length+',alimiter=limit=0.92:attack=1:release=32,volume=0.89,atrim=end_sample='+samples+',afade=t=out:st='+(isolated?'11.056:d=0.044':'10.81:d=0.119')+'[a]')
if(listen||isolated)args.push('-filter_complex',stack.join(';'),'-map','[a]','-ss','8.56','-vn','-ar','44100',isolated?'FirePea-Impact-V194.wav':dir+'audition.wav')
else args.push('-filter_complex',stack.join(';'),'-map','0:v','-map','[a]','-c:v','copy','-c:a','aac','-b:a','160k','-movflags','+faststart','FirePea-V194.mp4')
cp.execFileSync(ff,args,{stdio:'inherit'})
console.log('Mixed',sources.length,'SFX cues for',frames,'frames')
