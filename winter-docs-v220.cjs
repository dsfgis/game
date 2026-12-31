// Verify shipped materials, version history, source boundaries and the test evidence.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const root='work/Frost220/', base=root+'baseline/', release=root+'release/'
const read=f=>fs.readFileSync(f,'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n')
const digest=f=>require('node:crypto').createHash('sha256').update(fs.readFileSync(f)).digest('hex').toUpperCase()
const specs='openspec/specs/',index=read("openspec/README.md"),note=read("V220-frost.md")
let updated=[],count=0,scenarios=0
for(const k of fs.readdirSync(specs)){
    if(!fs.statSync(specs+k).isDirectory()) continue
    const path='specs/'+k+'/spec.md'
    const page=read('openspec/'+path),old=read(base+path)
    if(page!==old){
        updated.push(k)
        const before=old.slice(old.indexOf("## Requirements")).trimEnd()
        assert(page.slice(page.indexOf("## Requirements")).startsWith(before+"\n\n### Requirement: V220 "),k)
        assert(page.includes("V220 ·"),k)
    }
    const n=(page.match(/^### Requirement:/gm)||[]).length
    const m=(page.match(/^#### Scenario:/gm)||[]).length
    assert(index.split("\n").some(l=>l.includes("]("+path+")")&&l.includes("| "+n+" / "+m+" |")),k)
    count+=n;scenarios+=m
}
assert.deepEqual(updated.sort(),["combat-visual-feedback","plant-frost","plant-skins","studio-previews"])
assert(index.includes(count+" 条要求和 "+scenarios+" 个验收场景"))
console.log("PASS",count,"requirements,",scenarios,"scenarios, preserved old requirements across all 34 pages")
let links=0
for(const name of ["openspec/README.md","openspec/HISTORY.md","openspec/VERIFICATION.md","V220-frost.md"]){
    let page=read(name)
    if(/HISTORY|VERIFICATION/.test(name)){
        const marker=name.includes("HISTORY")?"### V219":"## V219"
        const old=read(base+path.basename(name))
        assert.equal(page.slice(page.indexOf(marker)),old.slice(old.indexOf(marker)))
        page=page.slice(0,page.indexOf(marker)).split(" V220").slice(1).join(" V220")
    }
    for(const [,link] of page.matchAll(/\]\(([^)#]+)(?:#[^)]*)?\)/g)){
        if(name.endsWith('README.md')&&!link.includes('220')||link.includes('://')) continue
        const dest=path.resolve(path.dirname(name),link)
        assert(fs.existsSync(dest)&&fs.statSync(dest).size>0,link)
        links++
    }
}
const history=read('openspec/HISTORY.md')
let versions=fs.readdirSync('.').filter(k=>/^V[0-9.]+-.*\.md$/.test(k))
assert(history.includes('**'+versions.length+' 份**'))
for(const f of versions)assert(history.includes('../'+f),f)
console.log("PASS",links,"V220 links,",versions.length,"version notes, V219 and earlier records preserved")
const orig=read(root+"v206/FrostFX.luau"),prev=read(root+"v219/FrostFX.luau"),out=read(release+"src/FrostFX.luau")
assert(read("V206-firepea.md").includes(digest("PlantDuel-Highlands-V206.rbxlx")))
for(const key of ['FrostFX','GardenSkin']){
    assert.equal(read(root+'v206/'+key+'.luau'),read('work/Frost215/v206/'+key+'.luau'))
    assert.equal(read(root+'v219/'+key+'.luau'),read(base+'src/'+key+'.luau'))
    assert.equal(read(release+'src/'+key+'.luau'),read('src/'+key+'.luau'))
}
function clips(s) {
    const result=[]
    for(const m of s.matchAll(/Audio\.play\(/g)){
        let j=m.index+"Audio.play(".length,depth=1
        for(;depth&&j<s.length;j++)depth+=(s[j]==='('?1:s[j]===')'?-1:0)
        result.push(s.slice(m.index,j).replace(/\s+/g,""))
    }
    return result.sort()
}
assert.deepEqual(clips(out),clips(orig))
assert.deepEqual(clips(out),clips(prev))
assert.equal(read(base+'src/CourtAudio.luau'),read('src/CourtAudio.luau'))
assert.equal(read(base+'src/WinterLake.luau'),read('src/WinterLake.luau'))
for(const [a,b] of [["function FX.path","-- One leading accent"],["function FX.finale","local function remember"],["local function winterRite","local function crest"],["local function piercingCore","function Twin.facets"]]){
    const get=s=>s.slice(s.indexOf(a),s.indexOf(b,s.indexOf(a)))
    assert(get(out).length>150&&get(out)===get(prev),a)
}
console.log("PASS V206 sources,",clips(out).length,"V206 playback calls, V219 court audio, ice lane, core, skill and finale")
for(const [id,take] of [["PlantDuel-Highlands-V220","lake","主场"],["PlantDuel-V220-Practice","practice","练习场"],["PlantDuel-V220-Showcase","stage","展示场"],["PlantDuel-V220-Backpack","bag","背包"]]){
    const file=id+'.rbxlx',hash=digest(file)
    assert(note.includes(hash))
    assert.equal(digest(root+'verified/'+take+'.rbxlx'),hash)
    assert(read("V219-firepea.md").includes(digest(file.replace("220","219"))))
    const trace=read(root+"verified/"+take+".log")
    assert(/^(FROST|SOLAR) (QUICK|SERVER) PASS/m.test(trace))
    assert(!/^(FROST|SOLAR) (TEST|SERVER|QUICK) (CLIENT )?ERROR/m.test(trace))
    console.log('PASS',id,hash)
}
assert.equal((read(root+'verified/lake.log').match(/^LAKE volley [12] Frost,Frost,Frost,Spike/gm)||[]).length,2)
const geometry=read(root+'geometry.log')
for(const p of ['ordinary 216','spike 216','pierce 48','backpack 80','bloom 128','hit 224','blocked 224','link 224','wall 16','ice 112','audio V219 vs V220 32 identical inputs, 736 matched playback requests']){
    assert(geometry.includes('PASS '+p),p)
}
assert.equal((geometry.match(/^PASS finale /gm)||[]).length,12)
assert(read(root+'media.log').match(/frame= *48/))
assert(read(root+'parity.log').includes("21600 ticks"))
assert(read(root+'strict.log').includes('57 passed, 0 failed'))
assert(read(root+'sound.log').includes('PASS V220 practice'))
const script=read('release.v220.log').trim().split("\n")
assert(script.length===61&&script.every(l=>l.startsWith('PASS ')),script.length+' script results')
console.log("PASS 61 script checks, strict validation, Studio, paired duels, geometry and audio, four-second preview")
