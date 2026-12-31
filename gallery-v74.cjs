// Package the bind-pose render and the actual PCM takes in a portable offline comparison sheet.
const fs=require('node:fs')
const img=fs.readFileSync('V74-cast.png').toString('base64')
const bank={}
const order=['Husk','Torch','Frost','Loop','Puff','Boxer','Corn','Leaf']
const src=fs.readFileSync("src/Harvest.luau","utf8")
const ids=src.match(/C.order=\{([^}]+)\}/)[1].replaceAll('"','').split(',')
const prices=src.match(/local prices=\{([^}]+)\}/)[1].split(',')
let cards=''
for(const [n,k] of order.entries()){
 const row=src.match(new RegExp('    '+k+'=\\{([^}]+)\\}'))[1].replaceAll('"','').split(',')
 for(const type of ['bud','pop']){
   const b=fs.readFileSync('Audio-V74/'+type+k+'.wav')
   if(b.toString("ascii",0,4)!=='RIFF'||b.readUint32LE(40)+44!==b.length)throw Error(k)
   bank[type+k]=b.toString('base64')
 }
 const price=prices[ids.indexOf(k)]
 cards+='<article><div class="art" role="img" aria-label="'+row[0]+'" style="background-position:'+(n%4)*100/3+'% '+Math.floor(n/4)*100+'%"></div><section><h2>'+row[0]+'</h2><div class="cost">'+price+' 阳光　·　'+row[1]+' 生命</div><p>'+row[6]+'</p><footer><button data-key="bud'+k+'" aria-label="试听'+row[0]+'出手音效">▷　出手</button><button data-key="pop'+k+'" aria-label="试听'+row[0]+'命中音效">▷　命中</button></footer></section></article>'
}
const html=`<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>花园高地 · 新植物图鉴</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#112f28;color:#f5f6df;font:16px/1.5 "Microsoft YaHei UI",sans-serif}
main{max-width:1140px;margin:auto;padding:32px 22px 50px}
small{color:#ecc671;font-weight:bold;letter-spacing:.19em}h1{font-size:32px;margin:4px 0 7px}
header p{color:#bad4c1;margin:0 0 23px}#plants{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:16px}
article{overflow:hidden;background:#20443a;border-radius:19px;box-shadow:0 7px 17px #0c251f80}
.art{aspect-ratio:1;background-image:url(data:image/png;base64,${img});background-size:400% 200%}
section{padding:14px 16px 17px}h2{margin:0;font-size:20px}.cost{font-size:14px;color:#efcd7d;margin-top:4px}
section p{font-size:14px;color:#cce5d2;min-height:3em;margin:9px 0 14px}footer{display:flex;gap:8px}
button{flex:1;border:none;border-radius:10px;padding:11px 0;font-weight:bold;background:#abdca6;color:#15352c;cursor:pointer}
button:nth-child(2){background:#f5ce75}button:hover,button:focus-visible{outline:3px solid #fff7d7}button.play{background:#fff6dc}
@media(max-width:880px){#plants{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:480px){#plants{grid-template-columns:1fr}}
</style>
<main><header><small>花园高地　 / 　V74</small><h1>八株新植物</h1><p>按参考图顺序排列。模型采用游戏代码生成的静态预览，光照与实战略有不同。点击下方按钮试听单独的音轨。</p></header><div id="plants">${cards}</div></main>
<script>
const clips=${JSON.stringify(bank)}
let current
document.addEventListener("click",function(e){
 const key=e.target.dataset.key
 if(!key)return
 if(current)current.pause()
 document.querySelectorAll('.play').forEach(a=>a.classList.remove('play'))
 const b=e.target
 b.classList.add('play')
 current=new Audio('data:audio/wav;base64,'+clips[key])
 current.volume=.68
 current.onended=()=>b.classList.remove('play')
 current.play().catch(()=>{b.classList.remove('play')})
})
</script></html>`
if((html.match(/<article>/g)||[]).length!==8||Object.keys(bank).length!==16||html.includes("undefined"))throw Error('incomplete gallery')
fs.writeFileSync('V74-Plants.html',html)
console.log("PASS eight cards and 16 PCM cues")
