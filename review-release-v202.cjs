const fs=require("node:fs"),path=require("node:path"),read=f=>fs.readFileSync(f,"utf8")
const crypto=require('node:crypto'),assert=require('node:assert/strict')
const doc=read('V202-firepea.md'),qa=read('openspec/VERIFICATION.md').split('## V201')[0]
for (const [root,text] of [['.',doc],['openspec',qa],['openspec',read('openspec/HISTORY.md').split('### V201')[0]],['openspec',read('openspec/README.md').split('\n').filter(s=>s.includes('V202')).join('\n')]]){
  for(const [,link] of text.matchAll(/\]\(([^)]+)\)/g)){
    if(!link.includes('202')&&text!==doc)continue
    const file=path.resolve(root,link.split('#')[0])
    assert(fs.existsSync(file)&&(fs.statSync(file).isDirectory()?fs.readdirSync(file).length>0:fs.statSync(file).size>0),link)
  }
}
const hash=filename=>crypto.createHash('sha256').update(fs.readFileSync(filename)).digest('hex').toUpperCase()
const hashes=[...doc.matchAll(/\((.+?\.rbxlx)\) \| .([A-F0-9]{64})/g)]
assert.equal(hashes.length,4)
for(const [,name,value] of hashes)assert.equal(hash(name),value,name)
const sync=read('sync.v202.log')
assert(sync.includes('PASS held fire on both casts')&&sync.includes('PASS all 328')&&!sync.includes('AssertionError'))
assert.equal((read('release.v202.log').match(/^PASS /gm)||[]).length,54)
assert.equal((read('studio-solar-summary.v202.log').match(/^PASS V202/gm)||[]).length,4)
const capture=fs.statSync('work/FirePea202/final/solar.log').mtimeMs
for(const file of ['FirePea-V202.mp4','FirePea-Finale-V202.mp4','FirePea-Review-V202.mp4','FirePea-Combat-V202.png','FirePea-Ricochet-V202.mp4','FirePea-Hold-V202.wav','FirePea-Impact-V202.wav','FirePea-Finale-V202.png']){
  assert(fs.statSync(file).mtimeMs>capture,file)
}
for(const key of fs.readdirSync('openspec/changes/refine-v202-firepea/specs')){
  const file=key+'/spec.md',delta=read('openspec/changes/refine-v202-firepea/specs/'+file)
  assert(read('openspec/specs/'+file).includes(delta.slice(delta.indexOf('### Requirement:')).trim()),key)
}
assert(read('work/FirePea202/package-check.log').includes('PASS installer, 22 sources'))
assert.equal((read('render.v202.log').match(/^PASS video and audio /gm)||[]).length,4)
console.log('PASS V202 release, 4 scene hashes, 54 checks, Studio copies, 22 sounds, current preview files and documentation links')
