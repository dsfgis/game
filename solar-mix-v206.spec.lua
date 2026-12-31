-- Exercise the production mixer using only the Roblox instance surface it needs.
local code=assert(sourceText)
local env={solarBank={},bank={},solarAliases={},levels={},sweet={},ace={},impactBank={},drillBank={},Audio={endCharge=function()end}}
setmetatable(env,{__index=_G})
local Service={}
function Service:AddItem() end
function Service:Create(s,info,tween)
    return {Play=function()s.target=tween.Volume s.duration=info end}
end
env.game={GetService=function()return Service end}
env.TweenInfo={new=function(x)return x end}
for _,k in ipairs({'sunFire2','sunBank1','sunHit3','sunRush'}) do
    env.levels[k]=1
    env.solarBank[k]='wall'
    env.bank[k]={sound={TimeLength=.24,Clone=function()
        return {Play=function(self)self.played=true end}
    end}}
end
local first=assert(code:find('function Audio.play(',1,true))
local last=assert(code:find('-- Each cannon',first,true))
local play=assert(load(code:sub(first,last-1)..'return Audio.play','live','t',env))()
for _,t in ipairs({0,.033,.132,.134,.5}) do
    for _,action in ipairs({'solarPing','solarImpact','solarReceive'}) do
        local scene={root={}}
        local cast=play(scene,'sunFire2',2,.6,1,'solarFire')
        local jet=play(scene,'sunRush',2,.45,1,'solarJet')
        local attack=play(scene,action=='solarPing' and 'sunBank1' or 'sunHit3',2+t,.49,1,action)
        assert(attack.played and cast.played and jet.played)
        if t<.133 and action~='solarReceive' then
            assert(math.abs(cast.target-.072)<1e-5 and cast.duration==.018)
        else assert(cast.target==nil) end
        if action~='solarReceive' then assert(jet.target==0 and jet.duration==.016) end
    end
end
print('PASS V206 near-wall, direct, and opponent audio separation (15 cases)')
