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
local first=assert(code:find('function Audio.solarTake(',1,true))
local last=assert(code:find('-- Each cannon',first,true))
local play=assert(load(code:sub(first,last-1)..'return Audio.play','live','t',env))()
for _,t in ipairs({0,.033,.132,.134,.5}) do
    for _,action in ipairs({'solarPing','solarImpact','solarReceive'}) do
        local scene={root={}}
        local cast=play(scene,'sunFire2',2,.6,1,'solarFire')
        local jet=play(scene,'sunRush',2,.45,1,'solarJet')
        local attack=play(scene,action=='solarPing' and 'sunBank1' or 'sunHit3',2+t,.49,1,action)
        assert(attack.played and cast.played and jet.played)
        if action~='solarReceive' then
            assert(cast.target==0 and cast.duration==.104)
        else assert(cast.target==nil) end
        if action~='solarReceive' then assert(jet.target==0 and jet.duration==.065) end
    end
end
local s={root={}}
local active=play(s,'sunFire2',1,.6,1,'solarFire')
s.solarBlastId=91
local jet=play(s,'sunRush',1,.45,1,'solarJet')
play(s,'sunBank1',1.08,.49,1,'solarPing',nil,nil,{flareId=89})
assert(not active.target and not jet.target,'stale bank muted a new launch')
play(s,'sunBank1',1.28,.49,1,'solarPing',nil,nil,{flareId=91})
assert(active.target==0 and jet.target==0,'first wall not clearing its own tail')
print('PASS V222 near-wall, direct, and opponent audio separation (17 cases)')
