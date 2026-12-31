# Run the actual impact and closing timelines with the offline court math.
param([string]$Lua=(Join-Path $PSScriptRoot '.v99-tools/node_modules/.bin/fengari.cmd'))
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $pre=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'court-view.spec.lua'))
    $pre=$pre.Substring(0,$pre.IndexOf('servicesAudio=assert(loadfile'))
    $pre=$pre.Replace('function p:Cross(q)','function p:Dot(q) return self.X*q.X+self.Y*q.Y+self.Z*q.Z end function p:Cross(q)')
    $pre=$pre.Replace('__unm=function(a)','__div=function(a,d)return a*(1/d)end, __unm=function(a)')
    $pre=$pre.Replace('local A,B,R=a.r,b.r,{}','if not b.r then return a:VectorToWorldSpace(b)+a.Position end local A,B,R=a.r,b.r,{}')
    $modules=foreach($name in 'AceArt','AceLight','AceImpact','AceFinale'){
        $raw=[IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$name.luau"))
        $raw=$raw -replace '([\w.]+)([+-])=', '$1=$1$2'
        "loadModule('$name',[===[$raw]===])"
    }
    $stub=@'
math.atan2=math.atan2 or math.atan
local mock={}
local base=storage.WaitForChild
function storage:WaitForChild(id) return mock[id] or base(self,id) end
local function loadModule(name,source)
    mock[name]=assert(load(source,name,'t',env))()
end
display=assert(loadfile("src/DisplaySettings.luau","t",env))()
env.math.clamp=function(x,a,b) return math.max(a,math.min(b,x)) end
env.NumberSequence={new=function(x)return x end}
env.ColorSequence=env.NumberSequence
env.Color3.new=vec
env.task.defer=function()end
env.Instance.new=function(name)
    local p=object(name)
    p.Destroying={Once=function(_,f)p.listener=f end}
    function p:Destroy() self.dead=true if self.listener then self.listener() end end
    function p:SetAttribute(id,v)self[id]=v end
    return p
end
camera.CFrame=angles(-.68,0,0)
camera.CFrame.UpVector=camera.CFrame:VectorToWorldSpace(vec(0,1,0))
camera.CFrame.RightVector=vec(1,0,0)
camera.CFrame.ZVector=camera.CFrame:VectorToWorldSpace(vec(0,0,1))
mock.CitronFlight={sprite=function()return {face={}}end,glow=function(s,_,_,_,alpha)if s then s.on=alpha>.002 end end}
local strikes=0
mock.CourtAudio={play=function()strikes=strikes+1 end}
mock.ShowEffects={sound=function()end,beat=function()end}
'@
    $tests=@'
local Art=mock.AceArt
local X=mock.AceImpact
local kit={styles={}}
local function card(k,parent,name) return Art.part(parent,name,vec(1,1,1),frame(),k.paper) end
local function set(p,cf,d,a) p.CFrame,p.Position,p.Size,p.Transparency=cf,cf.Position,vec(d,d,d),a end
local origin=vec(0,0,0)
local field=object("arena")
local function sample(id,age,pair)
    local q=X.new(field,{doubleIndex=pair and 2 or 1,boosted=pair,nx=1,ny=0},vec(-1.01,2.46,0),kit.styles[id],{kind="Pea",now=origin},0,{seat=1})
    assert(q.draw(q,age))
    assert(q.combo==pair)
    return q
end
for _,high in ipairs({true,false}) do
    for _,id in ipairs({"plain","flame","ice","blue"}) do
        local k={id=id,high=high,flight={makeCard=card,setCard=set},light=vec(1,1,1),lime=vec(.2,.4,1),ink=vec(.1,.2,.3),trim=vec(.2,.3,.4)}
        kit.styles[id]=k
        if high then
            local q=sample(id,.031,false)
            assert(q.flash.image.on and not q.mark and not q.comets)
            for _,age in ipairs({.097,.198,.321}) do
                q=sample(id,age,true)
                assert(q.comets[1].orb.Transparency<.45 and q.mark.Transparency==1)
            end
            q=sample(id,.390,true)
            assert(q.splash.image.on and math.abs(q.mark.Transparency-.9457)<.002)
            q=sample(id,.601,true)
            assert(q.mark.Transparency<.4 and q.mark.Position.Y>6)
            local previous=q.mark.Position
            q.target.now=vec(9,0,-5)
            q.draw(q,.617)
            assert(math.abs(previous.X-q.mark.Position.X)<.3 and q.mark.Position.Y>previous.Y)
        end
        for _,mode in ipairs({"full","sparse","reduced","observer"}) do
            display.effects=mode=="sparse" and 1 or 2
            display.reduce=mode=="reduced"
            display.apply()
            local target={lastBlow={element=id}}
            local s={winner=1,localGame=mode~="observer",root=field,b=origin,axis=vec(1,0,0)}
            local scene={actors={{},target}}
            local grade
            for _,t in ipairs({0,.246,.629,.842,1.18,1.363,1.409,1.526,1.7,2.091,2.28,2.5}) do
                s.t=t
                local w,l={pos=vec(-9,0,0)},{pos=origin}
                mock.AceFinale.play(s,scene,w,l,kit)
                assert(s.aceStyle==k)
                if t<2.16 then
                    grade=s.trick.grade
                    assert(#s.trick.hand==((high and mode=="full") and 8 or 4))
                    if t==.842 then assert(l.pos.Y>0 and s.trick.hand[1].Transparency<.2) end
                    if t==1.409 then assert(s.trick.flare.image.on==not display.reduce) end
                    if t==1.7 then assert(l.fade==1 and (display.reduce or s.trick.pillar.Transparency<.7)) end
                else
                    assert(not s.trick and (not grade or grade.dead))
                end
            end
        end
        display.effects,display.reduce=2,false
        display.apply()
    end
end
print("PASS 6 sampled poses per suit, fixed launch after movement, 32 finale timelines, hand count, explosion, cancellation of grade")
'@
    $lines=($pre+"`n"+$stub+"`n"+($modules -join "`n")+"`n"+$tests) | & $Lua - 2>&1
    $lines
    if($LASTEXITCODE -or !($lines -match '^PASS') -or $lines -match 'stack traceback'){throw "Timeline test failed"}
}finally{Pop-Location}
