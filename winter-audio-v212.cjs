// Compare the actual V212 voices with the V206 place and its Studio preload log.
const fs=require("node:fs"),assert=require("node:assert/strict")
const read=f=>fs.readFileSync(f,"utf8").replace(/^\uFEFF/,"")
const release=fs.readFileSync("PlantDuel-Highlands-V206.rbxlx")
assert(read("V206-firepea.md").includes(require("node:crypto").createHash("sha256").update(release).digest("hex").toUpperCase()))
const source=release.toString("utf8").split('<Item class="ModuleScript"').map(l=>l.split('</Item>')[0]).find(l=>l.includes('>FrostFX<'))
function preload(version) {
  const raw=read("work/StudioAudio/sound-"+version+".log")
  return new Map(Array.from(raw.matchAll(/^\[PlantDuel V45\] (\w+) rbxasset:\/\/sounds\/PlantDuelV(\d+)\/(\w+)\.wav (\d+) ms/gm),
    ([line,id,bank,name,ms])=>[id,{bank,name,ms:+ms}]))
}
const old=preload(206),newer=preload(212)
const archived=process.argv.includes("--use-v211-cues")
const log=archived?"work/Frost211/shipped/lake.log":"work/Frost212/shipped/lake.log"
if(archived){
  console.log("V212 offline preview using unchanged V211 Studio event timings. No V212 playback claim.")
  for(const [file,a,b] of [["FrostFX","local sunrise=","local function crest"],["FrostFX","function Twin.mix","local fades"],["WinterLake","local dawn=","function Lake.sample"]]){
    const slice=folder=>{
      const text=fs.readFileSync(folder+"src/"+file+".luau","utf8").replace(/\r\n/g,"\n")
      const i=text.indexOf(a),j=text.indexOf(b,i)
      assert(i>=0&&j>i)
      return text.slice(i,j)
    }
    assert.equal(slice(""),slice("work/Frost212/baseline/"),file+" cue drift")
  }
}
const voices=Array.from(read(log).matchAll(/^WINTERCUE ([12]) (\d+) (\w+) ([\d.e-]+) ([\d.e-]+) (\w+)/gm),([,style,at,id,volume,pitch,slot])=>({style,at:+at,id,volume:+volume,pitch:+pitch,slot}))
assert.equal(old.size,76)
assert.equal(newer.size,145)
const primary="budFrost popFrost hit freeze crack brushDouble aceDiamond aceCut drillSnap drillZip drillBreach drillGust".split(" ")
for(const id of primary){
  assert(source.includes('"'+id+'"'),"Missing from V206 FrostFX: "+id)
  const meta=old.get(id)
  assert(meta&&meta.name===id&&meta.ms>0,id)
  assert.deepEqual(newer.get(id),meta)
  const clips=voices.filter(q=>q.id===id&&q.volume>0&&q.pitch>0)
  assert(clips.length,id)
  const local=fs.readFileSync("Audio-V"+meta.bank+"/"+id+".wav")
  const ms=1000*local.readUInt32LE(local.indexOf("data")+4)/local.readUInt32LE(28)
  assert(Math.abs(ms-meta.ms)<2,"Duration mismatch "+id)
  console.log("MATCH",id,"V"+meta.bank,meta.ms+"ms",clips.length,"plays")
}
for(const v of voices) assert(primary.includes(v.id)||newer.get(v.id)?.bank==="207",v.id)
for(const style of ["1","2"]){
 const cast=voices.filter(q=>q.style===style&&q.volume>0)
 for(const id of primary.slice(0,5))assert(cast.some(q=>q.id===id),id)
 const launch=cast.filter(q=>q.slot.startsWith("iceLaunch"))
 assert(launch.length&&launch.every(q=>q.id==="budFrost"))
 const contact=cast.filter(q=>q.slot.endsWith("popFrost"))
 assert(contact.length&&contact.every(q=>q.id==="popFrost"))
 const used=cast.filter(q=>primary.includes(q.id))
 console.log("FORM",style,used.length,"V206 cues of",cast.length,"positive-gain calls")
}
console.log(archived?"PASS V206 and V212 preload plus V211 cue reference for":"PASS V206 and V212 preload and playback for",primary.length,"original sound effects")
