// Studio sometimes begins a new local client after the first EndTest.
// Keep the raw file. Use the unmodified prefix up to the first server result.
const fs=require('node:fs'),assert=require('node:assert/strict')
const dir='work/FirePea208/shipped/', raw=fs.readFileSync(dir+'solar.log','utf8')
assert(!/^SOLAR (TEST|SERVER) ERROR|^ReplicatedStorage\..*:\d+: |Failed to load sound .*PlantDuelV208\//m.test(raw))
const done=/^SOLAR SERVER (.+)\r?\n/m.exec(raw)
assert(done&&done[1].startsWith('PASS '),'first Studio session did not pass')
const run=raw.slice(0,done.index+done[0].length)
const passes=raw.split(/^SOLAR SERVER PASS.*$/m)
if(passes.length>2){
  // Instance enumeration order of otherwise equal particle rows can differ.
  for (const tag of ['SUNROOT','SUNPOSE','SUNBEAM','SUNSHAKE','SUNWIND','SUNSHOT','PYRE','SUNCUE','SUNTINT']){
    const rows=passes.slice(0,2).map(s=>s.split(/\r?\n/).filter(r=>r.startsWith(tag+' ')))
    if(tag==='SUNSHOT')for(const r of rows)r.sort()
    assert(rows[0].length===rows[1].length&&rows[0].every((r,i)=>r===rows[1][i]),'divergent repeat '+tag)
  }
  console.log('PASS two matching server runs, all captured rows agree after ordering particle rows')
}
const ticks=[...run.matchAll(/^SUNROOT (\d+) /gm)].map(m=>+m[1])
assert.deepEqual(ticks,Array.from({length:366},(_,i)=>1000+2*i))
assert.equal((run.match(/^PYRE /gm)||[]).length,66)
assert.equal((run.match(/^SOLAR view /gm)||[]).length,3)
assert.equal((run.match(/^SUNSHAKE /gm)||[]).length,366)
const output=dir+'solar-route.log'
if(!fs.existsSync(output)||fs.readFileSync(output,'utf8')!==run)fs.writeFileSync(output,run)
assert(fs.readFileSync(dir+'solar.log').subarray(0,Buffer.byteLength(run)).equals(fs.readFileSync(output)))
console.log('PASS raw Studio prefix through first server result, 366 consecutive ticks, three views, 66 finale samples')
