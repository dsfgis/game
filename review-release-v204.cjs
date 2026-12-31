const fs=require("node:fs"),path=require("node:path"),read=f=>fs.readFileSync(f,"utf8")
const crypto=require('node:crypto'),assert=require('node:assert/strict')
const doc=read('V204-firepea.md'),qa=read('openspec/VERIFICATION.md').split('## V203')[0]
for (const [root,text] of [['.',doc],['openspec',qa],['openspec',read('openspec/HISTORY.md').split('### V203')[0]],['openspec',read('openspec/README.md').split('\n').filter(s=>s.includes('V204')).join('\n')]]){
  for(const [,link] of text.matchAll(/\]\(([^)]+)\)/g)){
    if(!link.includes('204')&&text!==doc)continue
    const file=path.resolve(root,link.split('#')[0])
    assert(fs.existsSync(file)&&(fs.statSync(file).isDirectory()?fs.readdirSync(file).length>0:fs.statSync(file).size>0),link)
  }
}
const hash=filename=>crypto.createHash('sha256').update(fs.readFileSync(filename)).digest('hex').toUpperCase()
const hashes=[...doc.matchAll(/\((.+?\.rbxlx)\) \| .([A-F0-9]{64})/g)]
assert.equal(hashes.length,4)
for(const [,name,value] of hashes)assert.equal(hash(name),value,name)
const sync=read('sync.v204.log')
assert(sync.includes('PASS held fire on both casts')&&sync.includes('PASS all 328')&&!sync.includes('AssertionError'))
assert.equal((read('release.v204.log').match(/^PASS /gm)||[]).length,54)
assert.equal((read('studio-solar-summary.v204.log').match(/^PASS V204/gm)||[]).length,4)
assert(read('work/FirePea204/recheck/solar.log').match(/^SOLAR (?:TEST|SERVER)\s+PASS final 24 local cues/m))
assert(read('work/FirePea204/compare.log').includes('PASS two 4s segments'))
assert(read('work/FirePea204/contacts.log').includes('PASS graze, guard, direct and breach examples'))
assert(read('work/FirePea204/flight-check.log').includes('PASS 24 sources'))
const capture=fs.statSync('work/FirePea204/final/solar-route.log').mtimeMs
for(const file of ['FirePea-V204.mp4','FirePea-Contacts-V204.wav','FirePea-AB-V204.mp4','FirePea-Finale-V204.mp4','FirePea-Review-V204.mp4','FirePea-Combat-V204.png','FirePea-Ricochet-V204.mp4','FirePea-Hold-V204.wav','FirePea-Impact-V204.wav','FirePea-Finale-V204.png']){
  assert(fs.statSync(file).mtimeMs>capture,file)
}
for(const key of fs.readdirSync('openspec/changes/refine-v204-firepea-audio/specs')){
  const file=key+'/spec.md',delta=read('openspec/changes/refine-v204-firepea-audio/specs/'+file)
  assert(read('openspec/specs/'+file).includes(delta.slice(delta.indexOf('### Requirement:')).trim()),key)
}
assert(read('work/FirePea204/package-check.log').includes('PASS installer, 24 sources'))
assert.equal((read('render.v204.log').match(/^PASS video and audio /gm)||[]).length,4)
console.log('PASS V204 release, 4 scene hashes, 54 checks, Studio copies, 24 sounds, current preview files and documentation links')
