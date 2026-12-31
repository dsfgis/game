// Audit the V212 pages against the saved V211 tree. No mutation of the old tree.
const fs=require("node:fs"),path=require("node:path"),assert=require("node:assert/strict")
const read=f=>fs.readFileSync(f,"utf8").replace(/^\uFEFF/,"").replace(/\r\n/g,"\n")
const base="work/Frost212/baseline/",specs="openspec/specs/"
let linked=0,changed=[],n=0,m=0
const index=read("openspec/README.md")
for(const name of fs.readdirSync(specs)){
 if(!fs.statSync(specs+name).isDirectory()) continue
 const loc="specs/"+name+"/spec.md"
 const page=read("openspec/"+loc),previous=read(base+loc)
 if(page!==previous){
   changed.push(name)
   const before=previous.slice(previous.indexOf("## Requirements")).trimEnd()
   assert(page.slice(page.indexOf("## Requirements")).startsWith(before+"\n\n### Requirement: V212 "),name)
   assert(page.includes("V212 ·"),name)
 }
 const requirements=(page.match(/^### Requirement:/gm)||[]).length, scenarios=(page.match(/^#### Scenario:/gm)||[]).length
 assert(index.split("\n").some(line=>line.includes("]("+loc+")")&&line.includes("| "+requirements+" / "+scenarios+" |")),name)
 n+=requirements;m+=scenarios
}
assert.equal(changed.length,7)
assert(index.includes(n+" 条要求和 "+m+" 个验收场景"))
console.log('PASS current index, preserved requirements,',n,'requirements,',m,'scenarios and',changed.length,'updated pages')
for(const name of ["openspec/README.md","openspec/HISTORY.md","openspec/VERIFICATION.md","V212-frost.md"]){
 let page=read(name)
 if(/HISTORY|VERIFICATION/.test(name)){
    const marker=name.includes("HISTORY")?"### V211":"## V211"
    const old=read(base+path.basename(name))
    assert.equal(page.slice(page.indexOf(marker)),old.slice(old.indexOf(marker)))
    page=page.split(marker)[0].split(" V212").slice(1).join(" V212")
 }
 for(const [,link] of page.matchAll(/\]\(([^)#]+)(?:#[^)]*)?\)/g)){
   if(name.endsWith('README.md')&&!link.includes("212")||link.includes("://"))continue
   const dest=path.resolve(path.dirname(name),link)
   assert(fs.existsSync(dest)&&fs.statSync(dest).size>0,link)
   linked++
 }
}
console.log("PASS",linked,"local links, historical verification and version records")
const outputs=read("release.v212.log").trim().split("\n")
assert(outputs.length===58 && outputs.every(l=>/^PASS /.test(l)))
const files=fs.readdirSync('src').filter(f=>f.endsWith('.luau')&&read('src/'+f)!==read(base+'src/'+f))
assert.deepEqual(files.sort(),['FrostFX','GardenCast','GardenSkin','WinterLake'].map(x=>x+'.luau').sort())
const copies=fs.readFileSync('work/Frost212/shipped/combat.rbxlx')
assert(copies.equals(fs.readFileSync('PlantDuel-Highlands-V212.rbxlx')))
const hash=file=>require('crypto').createHash("sha256").update(fs.readFileSync(file)).digest("hex").toUpperCase()
for(const [place,copy] of [['PlantDuel-Highlands-V212','lake'],['PlantDuel-V212-Showcase','stage'],['PlantDuel-V212-Practice','practice'],['PlantDuel-V212-Backpack','bag']]){
  const digest=hash(place+'.rbxlx')
  assert(read("V212-frost.md").includes(digest))
  assert(hash("work/Frost212/shipped/"+copy+".rbxlx")===digest)
  if(copy==='practice')assert(hash("work/StudioAudio/practice-212.rbxlx")===digest)
  console.log("PASS",place,digest)
}
if(process.argv.includes("--offline")){
    const trace=read("work/Frost212/geometry.log")
    for(const [kind,n] of [["finale",6],["flight",4],["rite",2]])assert.equal(trace.split("\n").filter(r=>r.startsWith("PASS "+kind+" ")).length,n)
    const sound=read("work/StudioAudio/sound-212.log")
    assert(/^SOUND local 145 solar 25 winter 68/m.test(sound)&&/^SOLAR SERVER PASS/m.test(sound))
    for(const [name,count] of [["prior",8],["combat",8],["lake",238]]){
        const poses=read("work/Frost212/offline/"+name+".poses")
        const frames=new Set(Array.from(poses.matchAll(/^FROSTPOSE ([12] \d+) /gm),v=>v[1]))
        assert.equal(frames.size,count)
    }
    console.log("PASS offline pose coverage and Studio practice sound run. Full Studio checks pending.")
}else{
    assert(/^FROST SERVER PASS/m.test(read('work/Frost212/shipped/combat.log')))
    assert(read('studio-winter-summary.v212.log').match(/^PASS /gm).length===4)
}
console.log("PASS combat file copy, 58 checks and four scoped game modules")