// Counterfactuals for diagnostics only. All values and substitutions live in an isolated VM.
const assert=require('node:assert/strict')
const vs=(a,b,level)=>g=>(level===undefined||level===g.level)&&((g.a===a&&g.b===b)||(g.a===b&&g.b===a))
const either=(...checks)=>g=>checks.some(c=>c(g))
const high=k=>['Torch','Husk','Melon'].includes(k)
const price=g=>g.scope==='active'&&g.level===5&&high(g.a)!==high(g.b)
const ma=vs('Husk','Melon',5)
const mt=vs('Melon','Torch',5)
const peas=either(vs('Pea','Melon'),vs('Double','Melon'))
const nut=vs('Nut','Nut',5),torch=vs('Torch','Torch',5)
exports.sets={
  league:{half3:g=>g.scope==='active'&&g.level===3&&high(g.a)!==high(g.b),noDragonMirror:torch},
  skills:{
    auto:ma,spread:ma,lead:ma,reaction:ma,all3:ma,
    noChips:ma,noAssist:peas,noSplash:peas,
    noTurn:mt,noWyrm:mt,noBurn:mt,
    noGuard:nut,delay1:torch,delay6:torch,noDotMirror:torch
  },
  economy:{flatLife:price,baseLife:g=>price(g)&&g.a!=='Nut'&&g.b!=='Nut',half:price}
}
exports.configure=(mode,src)=>{
  function patch(name,x,y){
    assert.equal(src[name].split(x).length,2,x)
    src[name]=src[name].replace(x,y)
  }
  const bot=(x,y)=>patch('GardenBot',x,y)
  switch(mode){
    case 'auto':bot('l>=4 and t>.5','false and t>.5');return ''
    case 'spread':bot('math.rad(spread[l])','math.rad(kind=="Husk" and 6 or spread[l])');return ''
    case 'lead':bot('eta*({0,.47,.75,.92,1})[l]','eta*(kind=="Husk" and .75 or ({0,.47,.75,.92,1})[l])');return ''
    case 'reaction':bot('t+reaction[l]','t+(b.kind=="Husk" and .30 or reaction[l])');return ''
    case 'all3':bot('local p=C.plants[b.kind]','if b.kind=="Husk" then l=3 end local p=C.plants[b.kind]');return ''
    case 'noChips':return 'C.rind.damage=0'
    case 'noAssist':patch('Combat','k=k*k*(3-2*k)*(big and .94 or .80)','k=0');return ''
    case 'noSplash':return 'for _,p in ipairs({C.melon.whole,C.melon.slice,C.melon.giant}) do p.splash=0 end'
    case 'noTurn':return 'C.turn=function() return false end'
    case 'noWyrm':case 'noDragonMirror':return 'C.dragon.direct=0 C.dragon.graze=0'
    case 'noBurn':case 'noDotMirror':return 'C.dragon.tick=0'
    case 'noGuard':patch('Combat','base=Combat.roundHP(base*(100-reduction)/100)','base=Combat.roundHP(base)');return ''
    case 'delay1':case 'delay6':
      return 'function adjust(s,seed) local b=s.balls[1+seed%2] b.nextShot=b.nextShot+'+(mode==='delay1'?1:6)+'/60 end'
    case 'flatLife':return 'function adjust(s) local m=math.min(s.balls[1].hp,s.balls[2].hp) for _,b in ipairs(s.balls) do b.hp=m b.maxHP=m end end'
    case 'baseLife':return 'C.duelScale=function() return 1 end'
    case 'half3':case 'half':return 'function adjust(s) for _,b in ipairs(s.balls) do if C.plants[b.kind].price>=200 then b.hp=b.hp*.5 end end end'
    default:throw new Error(mode)
  }
}
