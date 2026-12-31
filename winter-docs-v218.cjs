// Audit the V218 pages against the saved V217 tree. No mutation of the old tree.
const fs=require("node:fs"),path=require("node:path"),assert=require("node:assert/strict")
const read=f=>fs.readFileSync(f,"utf8").replace(/^\uFEFF/,"").replace(/\r\n/g,"\n")
const base="work/Frost218/baseline/",specs="openspec/specs/"
let linked=0,changed=[],n=0,m=0
const index=read("openspec/README.md")
for(const name of fs.readdirSync(specs)){
 if(!fs.statSync(specs+name).isDirectory()) continue
 const loc="specs/"+name+"/spec.md"
 const page=read("openspec/"+loc),previous=read(base+loc)
 if(page!==previous){
   changed.push(name)
   const before=previous.slice(previous.indexOf("## Requirements")).trimEnd()
   assert(page.slice(page.indexOf("## Requirements")).startsWith(before+"\n\n### Requirement: V218 "),name)
   assert(page.includes("V218 ·"),name)
 }
 const requirements=(page.match(/^### Requirement:/gm)||[]).length, scenarios=(page.match(/^#### Scenario:/gm)||[]).length
 assert(index.split("\n").some(line=>line.includes("]("+loc+")")&&line.includes("| "+requirements+" / "+scenarios+" |")),name)
 n+=requirements;m+=scenarios
}
assert.equal(changed.length,6)
assert(index.includes(n+" 条要求和 "+m+" 个验收场景"))
console.log('PASS current index, preserved requirements,',n,'requirements,',m,'scenarios and',changed.length,'updated pages')
for(const name of ["openspec/README.md","openspec/HISTORY.md","openspec/VERIFICATION.md","V218-frost.md"]){
 let page=read(name)
 if(/HISTORY|VERIFICATION/.test(name)){
    const marker=name.includes("HISTORY")?"### V217":"## V217"
    const old=read(base+path.basename(name))
    assert.equal(page.slice(page.indexOf(marker)),old.slice(old.indexOf(marker)))
    page=page.split(marker)[0].split(" V218").slice(1).join(" V218")
 }
 for(const [,link] of page.matchAll(/\]\(([^)#]+)(?:#[^)]*)?\)/g)){
   if(name.endsWith('README.md')&&!link.includes("218")||link.includes("://"))continue
   const dest=path.resolve(path.dirname(name),link)
   assert(fs.existsSync(dest)&&fs.statSync(dest).size>0,link)
   linked++
 }
}
console.log("PASS",linked,"local links, historical verification and version records")
const outputs=read("release.v218.log").trim().split("\n")
assert(outputs.length===60 && outputs.every(l=>/^PASS /.test(l)))
const files=fs.readdirSync("work/Frost218/release/src").filter(k=>k.endsWith(".luau")).sort()
assert.deepEqual(files,["FrostFX.luau","WinterLake.luau"])
const copies=fs.readFileSync('work/Frost218/verified/combat.rbxlx')
assert(copies.equals(fs.readFileSync('PlantDuel-Highlands-V218.rbxlx')))
const hash=file=>require('crypto').createHash("sha256").update(fs.readFileSync(file)).digest("hex").toUpperCase()
for(const [place,copy] of [['PlantDuel-Highlands-V218','lake'],['PlantDuel-V218-Showcase','stage'],['PlantDuel-V218-Practice','practice'],['PlantDuel-V218-Backpack','bag']]){
  const digest=hash(place+'.rbxlx')
  assert(read("V218-frost.md").includes(digest))
  assert(hash("work/Frost218/verified/"+copy+".rbxlx")===digest)
  assert(read("V217-firepea.md").includes(hash(place.replace("218","217")+".rbxlx")))
  console.log("PASS",place,digest)
}
{
    const trace=read("work/Frost218/geometry.log")
    for(const [kind,n] of [["finale",12],["flight",4],["rite",2]])assert.equal(trace.split("\n").filter(r=>r.startsWith("PASS "+kind+" ")).length,n)
    const cues=read("work/Frost218/audio.log")
    assert(cues.includes("PASS 1 208 Studio")&&cues.includes("PASS 2 209 Studio"))
    for(const [name,count] of [["prior",12],["combat",12],["lake",238]]){
        const poses=read("work/Frost218/offline/"+name+".poses")
        const frames=new Set(Array.from(poses.matchAll(/^FROSTPOSE ([12] \d+) /gm),v=>v[1]))
        assert.equal(frames.size,count)
    }
    console.log("PASS offline pose coverage and Studio playback events.")

}
assert(/^FROST SERVER PASS/m.test(read('work/Frost218/verified/combat.log')))
assert(/Totals: \d+ passed, 0 failed/.test(read('work/Frost218/strict.log')))
assert(read('work/Frost218/origin.log').match(/^PASS /gm).length===6)
assert(read("work/Frost218/media.log").match(/frame= *238/))
assert(read('work/Frost218/parity.log').includes("21600 ticks"))
for (const id of changed) {
 const delta=read('openspec/changes/restore-v218-winter/specs/'+id+'/spec.md').trim()
 assert(read(specs+id+'/spec.md').trim().endsWith(delta.slice(delta.indexOf('### Requirement:'))),id)
}
console.log("PASS 60 script checks, 4 Studio scenarios, sound assets, historical sources, full 238-frame preview and 6 deltas")
