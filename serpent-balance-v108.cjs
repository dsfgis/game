// Offline practice bots use the shipped modules. This is a tuning sample,
// not a measurement of human win rates.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const get=require('./models-v88.cjs').placeSource(108)
const files=['Combat','Harvest','GardenBot','EmberSerpent'].map(k=>'["src/'+k+'.luau"]=[====['+get(k)+']====]').join(',')
;(async()=>{
  const eng=await new LuaFactory().createEngine()
  try {
    await eng.doString(`
    math.atan2=math.atan
    local modules={${files}}
    function dofile(path) return assert(load(modules[path],path))() end
    local C=dofile('src/Combat.luau')
    local B=dofile("src/GardenBot.luau")(C)
    math.randomseed(108)
    local rounds,cast,finished,wins=0,0,0,0
    local levels={0,0,0,0,0,0}
    local heals,heat,collisions,blasts,power,full,away,excess=0,0,0,0,0,0,0,0
    for k,id in ipairs(C.order) do
        local score,used=0,0
        for sample=1,100 do
            local i=1+(sample%2)
            local choices={id,id}
            choices[i]="Torch"
            local s=C.startDuel(choices,{math.random()*math.pi*2,math.random()*math.pi*2})
            local a=s.balls[i]
            local last,d,done=0,nil,false
            local l=1+math.floor((sample-1)/2)%5
            while not s.result do
                B.act(s,1,l) B.act(s,2,l)
                C.step(s,1/60)
                if a.serpent then d=a.serpent end
                if d and not done then
                    if a.serpent and s.time>d.at+.81 then
                        local x,y=d.path[1],d.path[2]
                        if x<0 or y<0 or x>C.width or y>C.height then
                            away=away+1 excess=math.max(excess,-x,-y,x-C.width,y-C.height)
                        end
                    end
                    if last~=s.eventId then
                        for _,e in ipairs(s.events) do
                            if e.id>last then
                                if e.fx=="SerpentGift" and e.seat==i then
                                    heat=heat+e.heat heals=heals+e.heal/a.maxHP
                                elseif e.seat==3-i and (e.fx=="PearlHit" or e.fx=="SerpentHit") then
                                    power=power+e.amount
                                    if e.fx=="SerpentHit" then collisions=collisions+1 else blasts=blasts+1 end
                                end
                            end
                        end
                        last=s.eventId
                    end
                    if not a.serpent then
                        done=true used=used+1 cast=cast+1
                        if s.time>=d.at+14.999 then finished=finished+1 end
                        levels[d.level+1]=levels[d.level+1]+1
                        full=full+d.gifts
                    end
                end
            end
            if s.result==i then score=score+1 wins=wins+1 end
            rounds=rounds+1
        end
        print(id,"won",score,"cast",used)
    end
    print("games/wins/casts/full duration",rounds,wins,cast,finished)
    print("layers 0..5",table.concat(levels,","))
    print("gifts,heal%,energy%",full/cast,100*heals/cast,heat/cast)
    print("contacts,pearl hits,direct total (after guard)",collisions/cast,blasts/cast,power/cast)
    print("outside ticks and worst distance",away,excess)
    `)
  } finally {eng.global.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
