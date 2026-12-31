// Audit the V211 pages against the saved V210 tree. No mutation of the old tree.
const fs=require("node:fs"),path=require("node:path"),assert=require("node:assert/strict")
const read=f=>fs.readFileSync(f,"utf8").replace(/^\uFEFF/,"").replace(/\r\n/g,"\n")
const base="work/Frost211/baseline/",specs="openspec/specs/"
let linked=0,changed=[],n=0,m=0
const index=read("openspec/README.md")
for(const name of fs.readdirSync(specs)){
 if(!fs.statSync(specs+name).isDirectory()) continue
 const loc="specs/"+name+"/spec.md"
 const page=read("openspec/"+loc),previous=read(base+loc)
 if(page!==previous){
   changed.push(name)
   const before=previous.slice(previous.indexOf("## Requirements")).trimEnd()
   assert(page.slice(page.indexOf("## Requirements")).startsWith(before+"\n\n### Requirement: V211 "),name)
   assert(page.includes("V211 ·"),name)
 }
 const requirements=(page.match(/^### Requirement:/gm)||[]).length, scenarios=(page.match(/^#### Scenario:/gm)||[]).length
 assert(index.split("\n").some(line=>line.includes("]("+loc+")")&&line.includes("| "+requirements+" / "+scenarios+" |")),name)
 n+=requirements;m+=scenarios
}
assert.equal(changed.length,7)
assert(index.includes(n+" 条要求和 "+m+" 个验收场景"))
console.log('PASS current index, preserved requirements,',n,'requirements,',m,'scenarios and',changed.length,'updated pages')
for(const name of ["openspec/README.md","openspec/HISTORY.md","openspec/VERIFICATION.md","V211-frost.md"]){
 let page=read(name)
 if(/HISTORY|VERIFICATION/.test(name)){
    const marker=name.includes("HISTORY")?"### V210":"## V210"
    const old=read(base+path.basename(name))
    assert.equal(page.slice(page.indexOf(marker)),old.slice(old.indexOf(marker)))
    page=page.split(marker)[0].split(" V211").slice(1).join(" V211")
 }
 for(const [,link] of page.matchAll(/\]\(([^)#]+)(?:#[^)]*)?\)/g)){
   if(name.endsWith('README.md')&&!link.includes("211")||link.includes("://"))continue
   const dest=path.resolve(path.dirname(name),link)
   assert(fs.existsSync(dest)&&fs.statSync(dest).size>0,link)
   linked++
 }
}
console.log("PASS",linked,"local links, historical verification and version records")
const outputs=read("release.v211.log").trim().split("\n")
assert(outputs.length===58 && outputs.every(l=>/^PASS /.test(l)))
const files=fs.readdirSync('src').filter(f=>f.endsWith('.luau')&&read('src/'+f)!==read(base+'src/'+f))
assert.deepEqual(files.sort(),['Frost','FrostFX','GardenCast','GardenSkin','WinterLake'].map(x=>x+'.luau').sort())
const copies=fs.readFileSync('work/Frost211/shipped/combat.rbxlx')
assert(copies.equals(fs.readFileSync('PlantDuel-Highlands-V211.rbxlx')))
assert(/^FROST SERVER PASS/m.test(read('work/Frost211/shipped/combat.log')))
console.log("PASS same combat capture, 58 checks and five scoped game modules")