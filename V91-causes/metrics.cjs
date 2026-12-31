// Read verified baseline replays and compare paired interventions.
const fs=require('node:fs'), path=require('node:path'),assert=require('node:assert/strict')
const at=file=>path.join(__dirname,file)
const read=file=>JSON.parse(fs.readFileSync(at(file+'.json'),'utf8'))
const roster=fs.readFileSync(at('../V91-matchups/roster.csv'),'utf8').trim().split(/\r?\n/).slice(1).map(x=>x.split(','))
const name=Object.fromEntries(roster.map(row=>row.slice(0,2)))
function baseline(){
  if(fs.existsSync(at('base.json'))){
    const full=read('base')
    assert.equal(full.duels,31200)
    for(const file of ['active3','active5','hidden5'])if(fs.existsSync(at(file+'.json'))){
      for(const [key,s] of Object.entries(read(file).stats)){
        for(const [stat,v] of Object.entries(s))assert(Math.abs(full.stats[key][stat]-v)<.0001)
      }
    }
    return full
  }
  const records=['active3','active5'].map(read)
  if(fs.existsSync(at('hidden5.json')))records.push(read('hidden5'))
  return {duels:records.reduce((s,r)=>s+r.duels,0),exact:records.reduce((s,r)=>s+r.exact,0),stats:Object.assign({},...records.map(r=>r.stats))}
}
const base=baseline(),skills=read('skills'),eco=read('economy')
assert([16800,31200].includes(base.duels))
assert.equal(base.exact,base.duels)
const league=read('league')
const stats={...base.stats,...skills.stats,...eco.stats,...league.stats}
assert.equal(skills.duels+eco.duels+league.duels,22000)
assert.equal(skills.hashes.auto.identical,400)
const get=(mode,l,a,b)=>stats[[mode,l,a,b].join('/')]
const f=n=>Number(n.toFixed(2)),pct=(n,d)=>d?f((n||0)*100/d):null
const sum=(a,k)=>a.reduce((s,v)=>s+(v[k]||0),0)
for(const l of [3,5]){
  const rows=Object.entries(base.stats).filter(([k])=>{
    const [,level,a,b]=k.split('/')
    return +level===l&&a!==b&&roster.some(r=>r[0]===a&&r[4]==='1')&&roster.some(r=>r[0]===b&&r[4]==='1')
  }).map(([,v])=>v)
  assert.equal(sum(rows,'wins'),6000)
  assert.equal(sum(rows,'low'),l===3?5687:5807)
}
const csv=(file,table)=>fs.writeFileSync(at(file+'.csv'),'\uFEFF'+table.map(row=>row.join(',')).join('\r\n')+'\r\n')
const skillsCN={Pea:'普通直射',Burst:'五连发',Flare:'龙息',Ember:'灼烧',Wyrm:'飞龙',Nut:'坚果碰撞',Husk:'椰子直击及爆炸',Crush:'撞墙',Shard:'碎片',whole:'普通西瓜',slice:'西瓜片',giant:'大西瓜',Upper:'上勾拳',UpperPlus:'强化上勾拳',Fist:'拳击',Puff:'孢子',Pop:'孢子引爆',Leaf:'卷心菜',Heart:'大卷心菜',Butter:'黄油',Corn:'玉米',Loop:'回旋镖',Frost:'冰豌豆',Spike:'冰锥'}
const modes={auto:'仅椰子炮保持自动开火',spread:'仅椰子炮瞄准角误差改三级',lead:'仅椰子炮预判系数改三级',reaction:'仅椰子炮思考间隔改三级',all3:'仅椰子炮全部改三级',noChips:'仅取消碎片伤害',noAssist:'仅取消西瓜的落点辅助',noSplash:'仅取消西瓜溅射伤害',noTurn:'仅取消火龙草主动转向',noWyrm:'仅取消飞龙伤害',noBurn:'仅取消灼烧伤害',noGuard:'保留补球和刷新但不减伤',delay1:'交替让一方首次攻击就绪晚1帧',delay6:'交替让一方首次攻击就绪晚6帧',noDotMirror:'仅取消灼烧伤害',flatLife:'两方满血数值均取较低值',baseLife:'双方只用图鉴基础生命',half:'高价半血对低价满血'}
modes.half3=modes.half
modes.noDragonMirror=modes.noWyrm
const actions=[['AI等级','我方','对方','我方出战次数','平均时长_秒','实际总伤害每秒','对方最大血量每秒损失%','攻击类型','发出数量','落地数量_西瓜系','命中次数','直击次数_可区分时','实际伤害占比%','该来源每秒伤害']]
const tests=[['对照条件','AI等级','我方','对方','局数','基准胜率%','对照胜率%','基准同时阵亡或平局%','对照同时阵亡或平局%','基准超时率%','对照超时率%','基准胜时余血','对照胜时余血','基准实际每秒伤害','对照实际每秒伤害']]
for(const [key,r] of Object.entries(stats)){
  const [mode,l,a,b]=key.split('/'),q=get('base',l,a,b)
  assert.equal(r.n,q.n)
  const other=get(mode,l,b,a)
  assert.equal((r.wins||0)+(other.wins||0)+(r.ties||0),r.n)
  const seats=a===b?2:1
  if(mode==='base'){
    const max=roster.find(row=>row[0]===b)[2]*([a,b].includes('Nut')?1:2.8)
    const tags=new Set(Object.keys(r).filter(k=>/^(dmg|cast|hit)_/.test(k)).map(x=>x.split('_')[1]))
    assert(Math.abs(sum([...tags].map(t=>({v:r['dmg_'+t]})),'v')-r.damage)<.001)
    for(const t of tags)actions.push([l,name[a],name[b],r.n,f(r.time/r.n),f(r.damage/r.time),pct(r.damage,r.time*max),skillsCN[t]||t,r['cast_'+t]||'',r['land_'+t]||'',r['hit_'+t]||0,r['direct_'+t]||'',pct(r['dmg_'+t],r.damage),f((r['dmg_'+t]||0)/r.time)])
  }else{
    const ratio=k=>a===b&&k==='wins'?['','']:[pct(q[k],q.n),pct(r[k],r.n)]
    const hp=x=>x.wins?f(x.winnerHP/x.wins):''
    tests.push([modes[mode],l,name[a],name[b],r.n/seats,...ratio('wins'),...ratio('ties'),...ratio('timeouts'),hp(q),hp(r),f(q.damage/q.time),f(r.damage/r.time)])
  }
}
csv('damage',actions);csv('tests',tests)
console.log('Replay:',base.exact,'Counterfactual:',skills.duels+eco.duels+league.duels,'Source rows:',actions.length-1,'Tests:',tests.length-1)
for(const mode of ['flatLife','half','half3','baseLife']){
  const keys=Object.keys(stats).filter(k=>k.startsWith(mode+'/')&&['Torch','Melon','Husk'].includes(k.split('/')[2]))
  for(const subset of [keys,...['Pea','Double','Nut'].map(t=>keys.filter(k=>k.endsWith('/'+t)))]){
    if(!subset.length)continue
    const winRate=cfg=>{
      const v=subset.map(k=>stats[k.replace(mode,cfg)])
      return [sum(v,'wins'),sum(v,'n'),pct(sum(v,'wins'),sum(v,'n'))]
    }
    console.log(mode,subset.length===keys.length?'all':subset[0].split('/').pop(),winRate('base'),winRate(mode))
  }
}
