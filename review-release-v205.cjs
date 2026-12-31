const fs=require('node:fs'),crypto=require('node:crypto'),path=require('node:path')
const assert=require('node:assert/strict')
const read=f=>fs.readFileSync(f,'utf8').replaceAll('\r\n','\n')
const hash=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex').toUpperCase()
const doc=read('V205-firepea.md'),work='work/FirePea205/'
for(const [root,text] of [['.',doc],['openspec',read('openspec/VERIFICATION.md').split('## V204')[0]],['openspec',read('openspec/HISTORY.md').split('### V204')[0]],['openspec',read('openspec/README.md').split('\n').filter(x=>x.includes('V205')).join('\n')]]){
  for(const [,link] of text.matchAll(/\]\(([^)]+)\)/g)){
    if(root!=='.'&&!link.includes('205'))continue
    const f=path.resolve(root,link.split('#')[0])
    assert(fs.existsSync(f)&&fs.statSync(f).size>0,link)
  }
}
const rows=[...doc.matchAll(/\((.+?\.rbxlx)\) \| .([A-F0-9]{64})/g)]
assert.equal(rows.length,4)
for(const [,file,id] of rows)assert.equal(hash(file),id,file)
assert.equal(hash('PlantDuel-Highlands-V205.rbxlx'),hash(work+'reveal/solar.rbxlx'))
const reports=read('release.v205.log').match(/^PASS .+$/gm)
assert.equal(new Set(reports).size,56)
assert.equal((read('studio-solar-summary.v205.log').match(/^PASS V205/gm)||[]).length,4)
const reveal=read(work+'reveal/solar.log')
assert(reveal.includes('SOLAR SERVER PASS Frost swaps'))
for(let i=1;i<=3;i++){
 for(const key of ['body','swap','late'])assert(reveal.includes('SOLAR frost '+i+' '+key+' '+(i===1?'6':'0')+' '))
}
assert(read(work+'showcase.log').includes('PASS showcase'))
const csv=read('V205-firepea-balance.csv').trim().split('\n').slice(1).map(s=>s.split(','))
assert.equal(csv.length,84)
for(const record of csv){
 const [n,w,l,d]=record.slice(4,8).map(Number)
 assert(n===288&&w+l+d===n)
 assert.equal(record[8],(w/n*100).toFixed(2)+'%')
}
for(const bean of ['无豆','带豆']){
 const v=csv.filter(x=>x[0]==='V205'&&x[2]===bean)
 assert.equal(v.length,14)
 const wins=v.reduce((s,x)=>s+ +x[5],0)
 assert(doc.includes(wins+'/4032'))
}
const root='openspec/changes/adjust-v205-firepea-charge'
const areas=fs.readdirSync(root+'/specs')
assert.equal(areas.length,7)
for(const k of areas){
 const f=k+'/spec.md',delta=read(root+'/specs/'+f)
 const official=read('openspec/specs/'+f)
 for(const block of delta.split('### Requirement: ').slice(1))assert(official.includes('### Requirement: '+block.trim()),k)
}
assert(!read(root+'/tasks.md').includes('- [ ]'))
assert(read(work+'validate.log').includes('54 passed, 0 failed'))
assert(read(work+'spec-validation.log').includes('34 passed, 0 failed'))
console.log('PASS V205 four scene hashes, four Studio entrances, real frost swap in three views, 56 checks, 84 duel groups, 7 synchronized specs and release links')
