const path=require('path')
const cp=require('node:child_process'),ff=path.resolve(".v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe"),sr=24000
const get=f=>{let b=cp.execFileSync(ff,['-loglevel','error','-i',f,'-ac','1','-ar',String(sr),'-f','f32le','-'],{maxBuffer:6e6});return new Float32Array(b.buffer,b.byteOffset,b.byteLength/4)}
const clip=(x,a,b)=>x.subarray(Math.round(a*sr),Math.round(b*sr)),db=z=>10*Math.log10(Math.max(z,1e-10)),rms=x=>db(x.reduce((a,b)=>a+b*b,0)/x.length)
function timeline(x,a,b,dt=.05){let str=['time s at '+dt+' s, levels dBFS'];for(let t=a;t<b-1e-4;t+=10*dt){let row=t.toFixed(3)+': ';for (let i=0;i<10&&t+i*dt<b-1e-4;i++)row+=Math.round(rms(clip(x,t+i*dt,t+(i+1)*dt)))+' ';str.push(row)}console.log(str.join('\n'))}
function bands(x,a,b){const y=clip(x,a,b),n=1024,power=new Float64Array(n/2)
for(let p=0;p+n<=y.length;p+=n/4){let real=new Float64Array(n),im=new Float64Array(n);for(let i=0,j=0;i<n;i++){real[j]=y[p+i]*(.5-.5*Math.cos(2*Math.PI*i/(n-1)));let h=n>>1;while(h&&j&h){j^=h;h>>=1}j^=h}
for(let t=2;t<=n;t*=2)for(let o=0;o<n;o+=t)for(let k=0;k<t/2;k++){let theta=-2*Math.PI*k/t,c=Math.cos(theta),s=Math.sin(theta),z=k+o,w=z+t/2,R=real[w]*c-im[w]*s,I=im[w]*c+real[w]*s;real[w]=real[z]-R;im[w]=im[z]-I;real[z]+=R;im[z]+=I}
for(let i=0;i<n/2;i++)power[i]+=real[i]**2+im[i]**2}
const cutoff=[40,160,400,1300,3600,8500,12000],tot=(f,t)=>power.subarray(Math.ceil(f*n/sr),Math.ceil(t*n/sr)).reduce((a,b)=>a+b,0),total=tot(40,12000)
const energy=cutoff.slice(1).map((k,i)=>(100*tot(cutoff[i],k)/total).toFixed(1))
console.log(a,b,'level',rms(y).toFixed(2),'% bands:',energy.join(' '),'max',power.indexOf(Math.max(...power))*sr/n)}

console.log('Approximate spectral energy, percent by band in Hz. 24 kHz mono, 1024 samples.\n40..160, 160..400, 400..1300, 1300..3600, 3600..8500, 8500..12000')
for(let v of [213,214])for(let k=1;k<=3;k++){console.log(v,k);let x=get('Audio-V'+v+'/sunSpring'+k+'.wav');bands(x,[0,.045,.065,.085][k],x.length/sr)}