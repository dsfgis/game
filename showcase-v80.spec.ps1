# Advance the saved showroom with a fixed clock. Studio covers the actual view, camera and sound.
param([string]$Lua='fengari.cmd')
$ErrorActionPreference='Stop'
$src=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'preview-show.luau') -Raw
function Get-ShowcaseBlock([string]$a,[string]$b){
    $start=$src.IndexOf($a)
    $end=$src.IndexOf($b,$start+1)
    if($start -lt 0 -or $end -le $start){throw "Missing $a"}
    $src.Substring($start,$end-$start)
}
$before=@'
math.atan2=math.atan2 or math.atan
math.randomseed(7400)
local timing=dofile("src/ShowTiming.luau")
local rules=dofile("src/Combat.luau")
local clock,frame=0,nil
local workspace={GetServerTimeNow=function()return clock end}
local run={Heartbeat={Connect=function(_,f)frame=f end}}
local view={display=function(v)
    if v.phase=="result" then assert(v.result==1 or v.result=="simultaneous","demo defeat") end
end}
local title={}
local field={}
'@
$after=@'
local wins={}
local prev
local hits={}
for j=1,1800 do
    assert(rules.isPlayable(choices[1]) and rules.isPlayable(choices[2]))
    clock=j/15
    frame()
    if (phase=="fight" or phase=="result") and pack.balls[1].dealt then hits[take]=pack.balls[1].dealt end
    if take=="Torch" and phase=="fight" then
        assert(pack.balls[2].x-pack.balls[1].x==92,"extended breath demo")
    end
    if phase=="victory" and prev~=phase then
        assert(not wins[take],take)
        assert(not rules.plants[take].custom or hits[take],take.." attack missing")
        wins[take]=clock
        print("PASS",take,string.format("%.2f",clock))
    end
    if generation==#rules.order+1 then break end
    prev=phase
end
for _,id in ipairs(rules.order) do assert(wins[id],"No demo result "..id) end
assert(generation==#rules.order+1 and selected==1 and phase=="intro")
'@
$scriptText=($before,(Get-ShowcaseBlock 'local kinds,' 'local gui='),(Get-ShowcaseBlock 'local selected,auto' 'local function control'),$src.Substring($src.IndexOf('local function previewFight()')),$after) -join "`n"
$lines=$scriptText|& $Lua - 2>&1
$lines
if($LASTEXITCODE -or @($lines -match '^PASS').Count -ne 6 -or $lines -match 'stack traceback'){throw "Showcase simulation failed"}
