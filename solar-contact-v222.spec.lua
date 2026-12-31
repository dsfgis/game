-- Use the actual dispatch, sound selector, spatial source and lifetime logic.
local bank,solarBank,levels,heard,retire={},{},{},{},{}
local tween={}
function tween:AddItem(o,lifetime) retire[o]=lifetime end
function tween:Create(s,d,t) return {Play=function() s.tweentime=d s.target=t.Volume end} end
for _,id in ipairs({"sunFire2","sunFire3","sunRush","sunHit1","sunHit2","sunHit3","sunPierce",
        "sunBreach","sunSeal","sunSeal2","sunSeal3","sunSalvo","sunGraze","sunGuard","sunBank3","sunSpring3","sunCinder"}) do
    levels[id]=1
    solarBank[id]=id=="sunSpring3" or {"thud"}
    bank[id]={sound={TimeLength=.53,Clone=function()
        return {Play=function(s)heard[#heard+1]=s end,Stop=function(s)s.stopped=true end}
    end}}
end
local Audio={endCharge=function()end}
local controls={solarBank=solarBank,bank=bank,levels=levels,solarAliases={},Audio=Audio,rules=Combat,
    game={GetService=function()return tween end},sweet={},ace={},drillBank={},impactBank={},TweenInfo={new=function(x)return x end}}
setmetatable(controls,{__index=env})
assert(load(mixer,"mixer","t",controls))()
local FX=assert(loadfile("src/FirePeaFX.luau","t",env))()(Combat,Audio,{reduce=false},point,function()end)
local function scene(seat)
    return {root={},seat=seat,field={x=-4,y=3,z=7,scale=Combat.studsPerUnit},actors={{},{}},seeds={events={}}}
end
local function send(s,e,t)
    e.seat=e.kind=="hit" and 2 or 1
    e.x,e.y=e.x or 107,e.y or 80
    e.id=e.id or 1
    if e.kind~="bloom" then e.flareId=e.flareId or 12 end
    e.stage,e.banks=e.stage or 3,e.banks or 3
    e.nx,e.ny=e.nx or 1,e.ny or 0
    e.fx,e.duration="FirePea",.19
    heard={}
    FX.event(s,e,t,true,function() end,function(_,event,time,life)
        local v={e=event,at=time,life=life}
        table.insert(s.seeds.events,v)
        return v
    end)
    for _,v in ipairs(heard) do
        if v.Parent~=s.root then
            local x,z=Combat.toWorld(s.field,e.x,e.y)
            assert(v.Parent.Position.X==x and v.Parent.Position.Z==z and retire[v.Parent] and not v.Parent.CanCollide)
        else assert(retire[v]) end
    end
    return heard
end
for _,seat in ipairs({1,2,0}) do
    local s=scene(seat)
    if seat==0 then s.seat=nil end
    local prev=0
    for k,name in ipairs({"sunSeal","sunSeal2","sunSeal3"}) do
        local e={kind="hit",direct=true,solar=true,rings=k}
        local v=send(s,e,k*.193)
        if seat==0 then assert(#v==0)
        else
            assert(#v==1 and v[1].Name=="Cue_"..name)
            assert(v[1].Volume>prev)
            prev=v[1].Volume
        end
        assert(#send(s,e,k*.193+.01)==0)
    end
    for i,mode in ipairs({"body","pierce","graze","wall","blocked","aegis"}) do
        local h=send(s,{kind="hit",direct=mode~="graze" and mode~="wall",contact=mode,
            blocked=mode=="blocked",aegis=mode=="aegis"},1+i)
        if seat==0 then assert(#h==0)
        elseif i<=2 then
            assert(#h==2 and h[1].Name=="Cue_sunHit3")
            assert(h[2].Name==(i==1 and "Cue_sunBreach" or "Cue_sunPierce"))
            if i==1 then
                assert(h[1].Volume>h[2].Volume)
            else
                assert(h[1].Volume<.20 and h[2].Volume>h[1].Volume*4)
            end
        else assert(#h==1 and h[1].Name==(i<=4 and "Cue_sunGraze" or "Cue_sunGuard")) end
    end
    local v=send(s,{kind="cinder"},9)
    if seat==1 then assert(#v==1 and v[1].Name=="Cue_sunCinder") else assert(#v==0) end
end
print("PASS direct / pierce / guard / graze / terminal wall, three seals, both seats and spectator")
local s=scene(1)
do
    local overlap=scene(1)
    local release=send(overlap,{kind="bloom",id=77,x=70,banks=0},1)
    assert(overlap.solarBlastId==77 and #release==2)
    send(overlap,{kind="hit",flareId=76,direct=true,contact="body"},1.06)
    assert(not release[1].target and not release[2].target)
    send(overlap,{kind="hit",flareId=77,direct=true,contact="body"},1.34)
    assert(release[1].target==0 and release[2].target==0)
    print("PASS launch event id owns both tails, independent of stale contact")
end
local function rush(x,k)
    local v=send(scene(1),{kind="bloom",stage=k,x=x,banks=0},1)
    assert(#v==2 and v[2].Name=="Cue_sunRush")
    return v[2].Volume
end
for k=2,3 do
    local near,mid,far=rush(213,k),rush(193,k),rush(70,k)
    assert(near<mid and mid<far and far==(k==2 and .194 or .346))
    print("PASS first-wall wind gain",k,near,mid,far)
end
local v=send(s,{kind="bank",inX=-1,inY=0,window=.34,legSpan=.43},10)
assert(#v==2 and v[1].Name=="Cue_sunBank3" and v[2].Name=="Cue_sunSpring3")
local j=send(s,{kind="cinder"},10.02)
assert(v[2].stopped and #j==1 and j[1].Name=="Cue_sunCinder")
local duel=scene(1)
local function contact(t,mode,stage)
    return send(duel,{kind="hit",direct=true,contact=mode,stage=stage or 3},t)
end
assert(#contact(20,"body")==2)
local quick=contact(20.025,"pierce")
assert(#quick==1 and quick[1].Name=="Cue_sunPierce" and quick[1].Volume>.85)
assert(#contact(20.035,"pierce")==0)
for k=1,3 do
    local pair=contact(21+k,"pierce",k)
    assert(pair[1].Volume<.20 and pair[2].Volume>.9)
end
bank.sunPierce,bank.sunSeal3=nil,nil
local missing=contact(26,"pierce")
assert(#missing==2 and missing[1].Volume>.94 and missing[2].Name=="Cue_sunBreach")
print("PASS reduced body for all three piercing tiers, rapid contacts, fallback restores full body")
assert(send(scene(2),{kind="hit",direct=true,contact="pierce"},11)[2].Name=="Cue_sunBreach")
assert(send(scene(2),{kind="hit",direct=true,solar=true,rings=3},12)[1].Name=="Cue_sunSeal")
print("PASS spatial lifetime, spring cancelled, missing extended samples use original slots")
