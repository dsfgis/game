// Apart from CourtAudio, even the serialized data of all four places must
// remain identical. This includes the practice-only script appendix.
const fs=require('node:fs'),assert=require('node:assert/strict')
const read=f=>fs.readFileSync(f,'utf8')
function embedded(f){
  return read(f).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
}
const current=embedded('src/CourtAudio.luau'),previous=embedded('work/FirePea199/original/src/CourtAudio.luau')
for(const name of ['PlantDuel-Highlands-V199','PlantDuel-V199-Practice','PlantDuel-V199-Showcase','PlantDuel-V199-Backpack']){
  const now=read(name+'.rbxlx'),last=read(name.replace('V199','V198')+'.rbxlx')
  assert(now.includes(current)&&last.includes(previous))
  const rest=now.replace(current,()=>previous)
  assert(rest===last,'unexpected change in '+name)
  console.log('PASS',name,'byte identical except CourtAudio')
}
const cues=fs.readdirSync('Audio-V199').filter(f=>f.endsWith('.wav'))
assert.equal(cues.length,16)
for(const f of cues){
  const a=fs.readFileSync('Audio-V199/'+f),b=fs.readFileSync('Audio-V198/'+f)
  assert(a.subarray(0,44).equals(b.subarray(0,44)),f+' audio format or length')
  assert(!a.equals(b)&&a.length===b.length)
  assert(current.includes('    '+f.slice(0,-4)+'=')||current.includes(','+f.slice(0,-4)+'='))
  assert(read('install-studio-audio.ps1').includes("'"+f.slice(0,-4)+"'"))
}
console.log('PASS 16 new audio clips, same sample counts, matching playback and installation keys')