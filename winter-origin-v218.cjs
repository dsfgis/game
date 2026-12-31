const fs=require("fs"),assert=require("assert"),path=require("path");
const pending=new Map, read=f=>fs.readFileSync(f,"utf8").replace(/\r\n/g,"\n");
const old=(v,k)=>read("work/Frost215/"+(v===214?"baseline/src":"v"+v)+"/"+k+".luau")
function cut(text,start,end,index=0){let a=text.indexOf(start,index),b=text.indexOf(end,a+start.length); assert(a>=0&&b>a,start+".."+end);return text.slice(a,b)}
function lua(k){return read("work/Frost218/"+(k==="CourtAudio"?"baseline/":"release/")+"src/"+k+".luau")}
const fx=old(206,"FrostFX"), channel=old(211,'FrostFX')
let frostPath=cut(channel,'function FX.path(s,z,t)','-- One leading accent')
const frame=cut(frostPath,'    if mode then\n        local basis=cf','    local phase=z.id*.317')
assert(frame.includes('Channel')&&frame.includes("RimeBorder"))
frostPath=frostPath.replace(frame,'')
const stock=cut(fx,'    if audible then\n        local private=source==s.seat','local function pieces',fx.indexOf('function FX.event'))
const cast=cut(fx,'    if item.iceAudio then','    selectStyle(first)',fx.indexOf('local function winterRite'))
const swap=cut(fx,'    if item.swapSound then','    -- A cubic ease')
const show=old(206,"PlantShow")
const beat=cut(show,'        s.frostCast=at-','    end\n    w.frostWind=fire-t',show.indexOf('local function frost(')).replace(/^    /gm,'').replaceAll('FX.sound','fx.sound').replace(/^ *w\.frostWing=.*\n/m,'')

const latest=lua("FrostFX")
assert.equal(cut(latest,'function FX.path(s,z,t)','-- One leading accent'),frostPath)
console.log("PASS V211 ice path identical after excluding the Channel/RimeBorder block")
for(const [title,block] of Object.entries({events:stock,rite:cast,swap:swap})){
 assert(latest.includes(block),"audio drift "+title)
}
function plays(t){
 const result=[]
 for(const m of t.matchAll(/Audio\.play\(/g)){
  let j=m.index+"Audio.play(".length,depth=1
  for(;depth&&j<t.length;j++)depth+=(t[j]==='('?1:t[j]===')'?-1:0)
  result.push(t.slice(m.index,j).replace(/\s+/g,""))
 }
 return result.sort()
}
assert.deepStrictEqual(plays(latest),plays(fx))
assert(!latest.match(/"(halo|noct)[A-Z]|Twin\.mix|winterCue|item\.foley/))
assert(lua("WinterLake").includes(beat))
const oldCues=read("work/Frost215/review/lake.log")
const cues=log=>log.split("\n").filter(l=>/^WINTERCUE [12] /.test(l)).sort()
assert.equal(cues(oldCues).length,417)
assert.deepStrictEqual(cues(oldCues),cues(read("work/Frost218/verified/lake.log")))
assert(lua("CourtAudio").includes('PlantDuelV216/'))
console.log("PASS V206",plays(fx).length,"FrostFX playback calls, event, E and Q blocks, lake score, 417 cue rows unchanged from V215")
const buf=read("work/Frost218/verified/lake.log")
for(const f of [1,2])for(let i=1;i<=4;i++)assert(buf.includes("LAKE "+f+" "+i+" peak "))
for(let [take,pat] of [['lake',/^FROST SERVER PASS/m],['practice',/^FROST QUICK PASS/m],['stage',/^FROST SERVER PASS/m],['bag',/^SOLAR SERVER PASS/m]]){
 const log=read("work/Frost218/verified/"+take+".log")
 assert(!/^(FROST|SOLAR) (TEST|SERVER|QUICK) (CLIENT )?ERROR/m.test(log))
 const line=log.split("\n").find(l=>pat.test(l))
 assert(line,take)
 console.log("PASS",take,line)
}
