# Exercise the production input handlers with a deterministic clock and simulated
# keys. The two-client Studio test also covers rendering and server replies.
param([string]$Lua='fengari.cmd')
$ErrorActionPreference='Stop'
$client=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'src/Duel.client.luau')
function Get-InputPart([string]$start,[string]$end){
    $i=($client| Select-String -SimpleMatch $start|Select-Object -First 1).LineNumber
    $j=($client| Select-String -SimpleMatch $end|Select-Object -First 1).LineNumber
    if(!$i -or !$j -or $j -le $i){throw "Missing $start .. $end"}
    ($client[($i-1)..($j-2)] -join "`n")+"`n"
}
$code=@'
math.atan2=math.atan2 or math.atan
local Rules=dofile("src/Combat.luau")
local state,turnHold,bowlHold,touch,pendingAngle,focus
local displayMenu={backdrop={Visible=false}}
local function displayBurst()end
local pointer,direction,edges=.78,.78,{}
local Input={GetFocusedTextBox=function() return focus end,GetMouseLocation=function() return pointer end}
local special={Visible=false}
local swap={Visible=false,Activated={Connect=function()end}}
local swaps=0
local modeButton={Visible=true,Activated={Connect=function()end}}
local View={direction=function()return direction end,release=function()end,melonSpot=function()end,
    mirrorAt=function(pos) return pos==pointer end,
    aim=function(x,held,dt,snap) if snap then direction=x end return x end}
local keys={W=1,A=2,S=3,D=4,Q=5,E=6,Escape=7,R=8,Z=9,X=10,C=11,F=12}
local dronePanel={slots={}}
for i,id in ipairs({"flight","ice","blast"}) do
    local listener={}
    function listener:Connect(fn) self.run=fn end
    dronePanel.slots[i]={id=id,key=({"Z","X","C"})[i],button={Activated=listener}}
end
local ui={Keyboard=1,Touch=2,MouseButton1=3,MouseButton2=4,MouseMovement=5}
local Enum={KeyCode=keys,UserInputType=ui,UserInputState={Cancel=2}}
local Vector2={}
function Vector2.new(x,y)
    return setmetatable({X=x,Y=y,Magnitude=math.sqrt(x*x+y*y)},{__add=function(a,b) return Vector2.new(a.X+b.X,a.Y+b.Y) end})
end
local later={}
local task={delay=function(dt,f) assert(dt==.05) table.insert(later,f) end}
local function flush() for _,f in ipairs(later)do f()end later={} end
local count=0
local function emit(action,value)
    if action=="swap" then assert(Rules.swap(state,state.seat)) swaps=swaps+1 return end
    if action=="special" then assert(Rules.special(state,state.seat,value)) return end
    if action=="drone" then assert(Rules.useDrone(state,state.seat,value)) return end
    if action=="trigger" then table.insert(edges,value) return end
    if action=="fireMode" then Rules.fireControl(state,state.seat,value and "manual" or "auto") return end
    assert(action=="turn",action)
    count=count+1
    assert(Rules.turn(state,state.seat,value))
end
local function reset(id,seat)
    state=Rules.new({id,id},{.19,.19})
    state.seat,state.generation,state.phase=seat or 1,7,"fight"
    count=0
    return state.balls[state.seat]
end
local function key(k) return {KeyCode=keys[k],UserInputType=ui.Keyboard} end
'@
$code+="`n"
$code+=Get-InputPart 'local function swapInput()' 'special.Activated:Connect'
$code+=Get-InputPart 'local droneKeys={}' 'local mouseDown,lastSent'
$code+=Get-InputPart 'local mouseDown,lastSent' 'local displayMenu=require'
$code+=Get-InputPart 'local function target(pos,edge)' 'flip.Activated:Connect'
$code+=Get-InputPart 'local function beginInput(event' 'Input.InputBegan:Connect'
$code+=Get-InputPart 'local function moveAim(event' 'Input.InputChanged:Connect'
$code+=Get-InputPart 'local function endInput(event' 'Input.InputEnded:Connect'
$code+=@'
local n=0
for _,kind in ipairs({"Pea","Double","Melon","Husk","Leaf","Corn","Loop","Frost","Nut"}) do
    for seat=1,2 do
        local b=reset(kind,seat)
        local vx,vy=b.vx,b.vy
        for _,keyName in ipairs({"W","A","S","D"}) do
            local k=key(keyName)
            beginInput(k,false)
            assert(not turnHold and #later==0,kind)
            endInput(k)
        end
        startTurn({UserInputType=ui.Touch})
        startTurn({UserInputType=ui.MouseButton1})
        assert(not turnHold and count==0 and not b.turnCharges and not b.turnReadyAt and b.vx==vx and b.vy==vy)
    end
end
print("PASS long-range plants and Nut reject WASD and turn gestures on both seats")
for _,kind in ipairs({"Puff","Boxer","Torch"}) do
 for seat=1,2 do
    for name,vec in pairs({W={0,-1},A={-1,0},S={0,1},D={1,0},WA={-1,-1},WD={1,-1},AS={-1,1},SD={1,1},DW={1,-1},AW={-1,-1},SA={-1,1},DS={1,1}}) do
        local b=reset(kind,seat)
        local aim,shot,ammo=b.aim,b.nextShot,b.load
        local vx,vy=vec[1],vec[2]
        local speed=math.sqrt(b.vx*b.vx+b.vy*b.vy)/math.sqrt(vx*vx+vy*vy)
        if kind=='Boxer' then speed=speed*240/65 end
        local first=key(name:sub(1,1))
        beginInput(first,false)
        beginInput(first,false)
        if #name==2 then
            local other=key(name:sub(2,2))
            beginInput(other,false)
            endInput(other)
        elseif seat==2 then flush() end
        endInput(first)
        flush()
        assert(count==1 and not turnHold and b.turnReadyAt==(kind=='Boxer' and 5 or Rules.turnCooldown) and b.turnCharges==1,name)
        assert(math.abs(b.vx-vx*speed)<.0001 and math.abs(b.vy-vy*speed)<.0001,name)
        assert(b.aim==aim and b.nextShot==shot and b.load==ammo)
        beginInput(key("S"),false) flush()
        assert(count==1)
        n=n+1
    end
 end
end
print("PASS",n,"direction cases, both key orders, three short-range plants and two seats, aim, cadence, speed and ammo preserved")
for _,pair in ipairs({"WS","SW","AD","DA"}) do
    local b=reset("Torch")
    local a,c=key(pair:sub(1,1)),key(pair:sub(2,2))
    beginInput(a,false) beginInput(c,false) endInput(a) endInput(c) flush()
    assert(not b.turnReadyAt and count==0)
end
print("PASS opposite keys cancel without a turn")
for _,mode in ipairs({"Nut","focus","used","stun","result","launch","blocked","garden","cancel","rematch","E","release","menu","right","laterfocus","lock","KO","esc"}) do
    local b=reset(mode=="Nut" and "Nut" or "Torch")
    local w=key(mode=="E" and "E" or "W")
    if mode=="stun" then b.stunUntil=2 end
    if mode=="KO" then b.hp=0 end
    if mode=="result" or mode=="launch" or mode=="garden" then state.phase=mode end
    if mode=="lock" then state.locked=true end
    focus=mode=="focus"
    displayMenu.backdrop.Visible=mode=="menu"
    beginInput(w,mode=="used")
    if mode=="rematch" then state.generation=8 end
    if mode=="cancel" then cancelInput() end
    if mode=="blocked" then b.stunUntil=2 end
    if mode=="laterfocus" then focus=true end
    if mode=="release" then w.UserInputState=Enum.UserInputState.Cancel end
    if mode=="right" then beginInput({UserInputType=ui.MouseButton2},true) end
    if mode=="esc" then beginInput(key("Escape"),false) end
    endInput(w) flush()
    assert(count==0 and not turnHold and not b.turnReadyAt,mode)
    displayMenu.backdrop.Visible=false
    focus=nil
end
print("PASS 18 cancellation and gating cases")
local b=reset("Torch")
local mouse={UserInputType=ui.MouseButton1}
edges={}
beginInput(mouse,false)
beginInput(key("W"),false)
moveAim({UserInputType=ui.MouseMovement})
assert(mouseDown and turnHold)
pointer=-1.765
endInput(mouse)
assert(not mouseDown and turnHold)
flush()
assert(b.vy<0 and count==1 and not turnHold)
print("PASS mouse release cannot consume a pending keyboard turn")
assert(#edges==2 and edges[1].down and edges[1].angle==.78 and not edges[2].down and edges[2].angle==pointer)
beginInput(key("R"),false)
assert(b.manual)
focus=true
beginInput(key("R"),false)
assert(b.manual)
focus=nil
beginInput(key("R"),false)
assert(not b.manual)
print("PASS same-frame flick on mouse up, mode toggle and chat focus")
for seat=1,2 do
    b=reset("Melon",seat)
    focus=true
    beginInput(key("E"),false)
    focus=false
    beginInput(key("E"),true)
    assert(not b.rainUsed)
    beginInput(key("E"),false)
    beginInput(key("E"),false)
    assert(b.rainUsed and b.rain and not state.balls[3-seat].rainUsed and state.eventId==1)
end
print("PASS E triggers one Melon rain for the current seat, respecting chat focus")
for seat=1,2 do
    b=reset("Double",seat)
    beginInput(key("E"),false)
    beginInput(key("E"),false)
    assert(b.drones and not state.balls[3-seat].drones)
    focus=true
    beginInput(key("X"),false)
    focus=false
    beginInput(key("X"),true)
    assert(b.drones.ice==2)
    for _,slot in ipairs(dronePanel.slots) do
        beginInput(key(slot.key),false)
        assert(b.drones[slot.id]==1)
    end
    for i=1,181 do Rules.step(state,1/60) end
    for _,slot in ipairs(dronePanel.slots) do
        slot.button.Activated.run()
        beginInput(key(slot.key),false)
        assert(b.drones[slot.id]==1)
    end
    for i=182,360 do Rules.step(state,1/60) end
    for _,slot in ipairs(dronePanel.slots) do
        slot.button.Activated.run()
        slot.button.Activated.run()
        assert(b.drones[slot.id]==0)
    end
end
print("PASS Double deployment, Z/X/C, button events, chat and both seats")
for seat=1,2 do
    b=reset("Nut",seat)
    focus=true
    beginInput(key("F"),false)
    focus=false
    beginInput(key("F"),true)
    assert(not b.aegisUsed)
    b.stunUntil=1
    beginInput(key("F"),false)
    b.stunUntil=nil
    assert(not b.aegisUsed)
    beginInput(key("F"),false)
    beginInput(key("F"),false)
    assert(b.aegis and b.charges==2 and #b.orbs==3 and state.eventId==1 and not state.balls[3-seat].aegisUsed)
    b=reset("Pea",seat)
    beginInput(key("F"),false)
    assert(not b.aegisUsed and state.eventId==0)
end
print("PASS F activates only Nut once, both seats, respects focus and stuns, preserves E and stock")
special.Visible=true
for seat=1,2 do
    for _,op in ipairs({key("Q"),{UserInputType=ui.Touch,Position=pointer},{UserInputType=ui.MouseButton1}}) do
        local b=reset("Frost",seat)
        swap.Visible=false
        beginInput(key("E"),false)
        assert(not b.mirror)
        b.frostReady=true
        beginInput(key("E"),false)
        assert(b.mirror and b.mirror.free)
        local x,y,prev=b.mirror.x,b.mirror.y,swaps
        swap.Visible=true
        focus=true
        beginInput(key("Q"),false)
        focus=false
        beginInput(op,true)
        assert(swaps==prev)
        beginInput(op,false)
        beginInput(op,false)
        assert(swaps==prev+1 and b.x==x and b.y==y)
    end
end
print("PASS Frost E and Q, touch and mouse mirror hits, repeat gating on both seats")
'@
Push-Location $PSScriptRoot
try {
    $result=$code | & $Lua - 2>&1
} finally {
    Pop-Location
}
$result
if($LASTEXITCODE -ne 0 -or @($result -match '^PASS').Count -ne 10){throw 'Failed keyboard tests'}
