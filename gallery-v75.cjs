// Single-file model review. The radio group and audio controls work without JavaScript.
const fs=require('node:fs'),assert=require('node:assert/strict')
const rows=require('./.v74-tools/cast75.json')
const src=fs.readFileSync('src/Harvest.luau','utf8')
const order=JSON.parse('['+src.match(/C.order=\{([^}]+)\}/)[1]+']')
const prices=src.match(/local prices=\{([^}]+)\}/)[1].split(',')
const notes=[
  '椰壳从腹部向前收拢，切口有厚度。眉毛和发亮的引线随蓄力摆动。',
  '分开的上下颌露出小獠牙，颈背的橙红叶鳞和脚下的叶片互相呼应。',
  '冰晶用不同色阶的切面折出棱线，喇叭形嘴沿从薄荷绿过渡到深蓝。',
  '每片花瓣都向外翻卷，金色条纹沿弧面延伸。战斗中花冠可以独立旋转。',
  '柔软的菌盖包住浅色菌褶，紫斑沿弧顶分布，眼睛从帽檐下露出来。',
  '半睁的眼睛和门牙保留了那股倔劲。叶柄弯成手臂，拳套上有卷叶的折边。',
  '玉米粒沿穗身错缝排列。弯曲的投臂接进篮筐，篮边和内壁分层编织。',
  '内外两层菜叶向上旋合，投臂长出一枚小叶，篮里的小菜球有自己的包叶。'
]
const views=[['cast','新版 V75'],['court','战斗俯视'],['front','正面'],['side','侧面'],['reverse','另一侧'],['old','旧版 V74']]
const png=v=>fs.readFileSync(v==='old'?'V74-cast.png':'V75-'+v+'.png').toString('base64')
const audio=(id,label)=>{
    const wav=fs.readFileSync('Audio-V74/'+id+'.wav')
    assert.equal(wav.readUInt32LE(40)+44,wav.length)
    return '<label>'+label+'<audio aria-label="'+label+'" controls preload="none" src="data:audio/wav;base64,'+wav.toString('base64')+'"></audio></label>'
}
const cards=rows.map(({id},i)=>{
    const [name,hp,...rest]=JSON.parse('['+src.split('    '+id+'={')[1].split('}')[0].replace(/,\.(?=\d)/g,',0.')+']')
    const price=prices[order.indexOf(id)]
    assert.ok(price && hp && name && notes[i])
    return `<article><div class="plant" role="img" aria-label="${name}模型" style="background-position:${i%4*100/3}% ${Math.floor(i/4)*100}%"></div>
    <section><div class="stat"><span>${price} 阳光</span><span>${hp} 生命</span></div><h2>${name}</h2>
    <p>${notes[i]}</p><details><summary>技能与试听</summary><p>${rest.at(-1)}</p>
    ${audio('bud'+id,'出手')}${audio('pop'+id,'命中')}</details></section></article>`
}).join('\n')
const doc=`<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>花园高地 · 植物图鉴 V75</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#f5f4e9;color:#183f30;font:16px/1.65 system-ui,"Microsoft YaHei",sans-serif}
main{max-width:1280px;margin:auto;padding:40px clamp(14px,3.1vw,46px)}
header{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:12px}
h1,h2,p{margin:0}h1{font-size:clamp(26px,4vw,43px);font-weight:850;letter-spacing:.02em}
small{font-weight:700;color:#486d4c;letter-spacing:.18em}p,.stat,footer{color:#536655;font-size:14px}
input{position:absolute;opacity:0;width:1px;height:1px}
nav{position:sticky;z-index:2;top:0;display:flex;gap:6px;overflow:auto;white-space:nowrap;padding:16px 0;background:#f5f4e9}
nav label{cursor:pointer;background:#e1e8d6;border-radius:24px;font-size:14px;padding:8px 16px;font-weight:bold}
nav label:hover{background:#d5e2c4}nav label:last-child{margin-left:auto;background:#f4e2ba}
.grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:18px;align-items:start}
article{background:#fffef9;border:1px solid #d3dfc9;border-radius:24px;overflow:hidden;box-shadow:0 4px 0 #e2e8d8}
.plant{aspect-ratio:1;background-size:400% 200%;background-repeat:no-repeat}
section{padding:16px 18px 20px}h2{font-size:22px;margin:.12em 0 .28em}
.stat{display:flex;justify-content:space-between;font-weight:700;font-size:13px}.stat span:first-child{color:#986117}
details{margin-top:12px;border-top:1px solid #dce7d9;padding-top:10px}summary{cursor:pointer;font-size:14px;color:#397242;font-weight:700}
details label{display:block;margin-top:10px;font-size:13px}details p{margin:8px 0}
audio{display:block;width:100%;height:34px;margin-top:5px}footer{margin-top:23px}
@media(max-width:920px){.grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:570px){.grid{grid-template-columns:1fr}main{padding-top:18px}nav{flex-wrap:wrap}nav label{padding:6px 11px;font-size:13px}nav label:last-child{margin-left:0}}
${views.map(([v])=>`#${v}:checked~nav label[for="${v}"]{background:#19513b;color:white}
#${v}:focus-visible~nav label[for="${v}"]{outline:3px solid #be7617;outline-offset:2px}
#${v}:checked~.grid .plant{background-image:url(data:image/png;base64,${png(v)})}`).join('\n')}
</style></head><body><main>
<header><div><small>花园高地　/　V75</small><h1>植物图鉴</h1></div>
<p>切换视角，对比八株植物。展开卡片可以试听出手和命中声。</p></header>
${views.map(([v,name],i)=>'<input type="radio" name="view" id="'+v+'" '+(i===0?'checked':'')+'>').join('')}
<nav aria-label="预览角度">${views.map(([v,name])=>'<label for="'+v+'">'+name+'</label>').join('')}</nav>
<div class="grid">${cards}</div><footer>图像由游戏模型离线渲染，各株独立取景。俯视图按战斗镜头的俯角绘制，实际光照和比例以 Roblox Studio 为准。音效沿用 V74。</footer>
</main></body></html>`
fs.writeFileSync('V75-Plants.html',doc)
const saved=fs.readFileSync('V75-Plants.html','utf8')
assert.equal(saved.match(/<article>/g).length,8)
assert.equal(saved.match(/<audio /g).length,16)
assert.equal(saved.match(/<input /g).length,views.length)
assert.ok(!saved.includes('undefined'))
for(const [v] of views){
    assert.ok(saved.includes('id="'+v+'"')&&saved.includes('for="'+v+'"'))
    assert.ok(saved.includes('#'+v+':checked~.grid .plant{background-image:url(data:image/png;base64,'+png(v)+')}'))
}
assert.equal(saved.match(/data:audio\/wav;base64,/g).length,16)
console.log('PASS gallery 8 species, 6 embedded renders with linked radio labels, 16 local WAV clips')
