-- A separate, local screening room. No match input or network traffic.
local storage=game:GetService("ReplicatedStorage")
local player=game:GetService("Players").LocalPlayer
local run=game:GetService("RunService")
local display=require(storage:WaitForChild("DisplaySettings"))
local plants=require(storage:WaitForChild("PlantModels"))
plants.prioritize({"Frost","Pea"},{{skin=2,form=1,tier=5,skinEffects=true},{}},1)
local cast=require(storage:WaitForChild("GardenCast"))
local view=require(storage:WaitForChild("CourtView"))
local rules=require(storage:WaitForChild("Combat"))
local gardenEffects=require(storage:WaitForChild("GardenFX"))
plants.prepareCourt()
cast.winter(1)
gardenEffects.prepare("Dawn")
cast.winter(2)
gardenEffects.prepare("Night")
require(storage:WaitForChild("Melon"))
local aceWear=require(storage:WaitForChild("AceWear"))
task.delay(2,aceWear.warm)
local cards=require(storage:WaitForChild("AceCards"))
local timing=require(storage:WaitForChild("ShowTiming"))
display.bind(game:GetService("Lighting"))
local garden=workspace:WaitForChild("Garden")
local field
for _,p in ipairs(garden:GetChildren()) do
    if p.Name=="DuelBounds" and (not field or math.abs(p.Position.X)<math.abs(field.x)) then
        field=rules.field(570,p)
    end
end
assert(field,"No garden court")
local kinds,titles,moves={},{},{}
-- The active catalog also gates the next opponent when the preview wraps.
for _,entry in ipairs({
    {"Melon","丰收登场","飞天旋转扣杀"},{"Pea","破土而生","空中无限连击"},
    {"Nut","重装降临","三相护体 · 受击反攻"},{"Double","冰焰觉醒","冰封破晓"},
    {"Husk","椰壳点火","螺旋破城炮 · 满层终击"},{"Torch","赤鳍苏醒","烈焰龙陨"},
    {"Frost","冰晶绽放","霜镜双生"},{"FirePea","金焰初燃","烈阳贯穿"},{"Loop","花冠旋舞","回旋摘星"},
    {"Puff","孢子萌动","孢子引爆"},{"Boxer","叶拳热身","五连重拳"},
    {"Corn","金穗摇摆","黄油横飞"},{"Leaf","绿叶抽芽","菜心重压"}
}) do
    if rules.isPlayable(entry[1]) then
        local j=#kinds+1
        kinds[j],titles[j],moves[j]=entry[1],entry[2],entry[3]
    end
end
local gui=Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.Parent="V62Screening",false,player:WaitForChild("PlayerGui")
local ink=Color3.fromRGB(29,51,44)
local mint=Color3.fromRGB(185,242,132)
local function label(parent,name,text,size,pos,button)
    local o=Instance.new(button and "TextButton" or "TextLabel")
    o.Name,o.Text,o.AnchorPoint=name,text,Vector2.new(.5,.5)
    o.Size,o.Position=size,pos
    o.BackgroundColor3,o.BackgroundTransparency=ink,.08
    o.TextColor3,o.Font,o.TextScaled=Color3.fromRGB(250,246,209),Enum.Font.GothamBold,true
    Instance.new("UICorner",o).CornerRadius=UDim.new(.24,0)
    local max=Instance.new("UITextSizeConstraint",o)
    max.MaxTextSize=button and 19 or 23
    local pad=Instance.new("UIPadding",o)
    pad.PaddingLeft,pad.PaddingRight=UDim.new(.035,0),UDim.new(.035,0)
    o.Parent=parent
    return o
end
view.hudBounds(gui,.10,.838)
local title=label(gui,"Take","花园高地",UDim2.fromScale(.58,.067),UDim2.fromScale(.5,.056))
local row=Instance.new("Frame")
row.Name,row.Size,row.Position,row.BackgroundTransparency="Controls",UDim2.fromScale(.97,.137),UDim2.fromScale(.02,.89),1
row.Parent=gui
local maxSize=Instance.new("UISizeConstraint",row)
maxSize.MinSize,maxSize.MaxSize=Vector2.new(0,33),Vector2.new(1040,96)
row.AnchorPoint,row.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.914)
local selected,auto,level=table.find(kinds,"Frost") or 1,false,0
local buttons={}
local take,phase,start,choices,pack,generation,pushDemo
local showcase=label(gui,"Showcase","全员展示",UDim2.fromScale(.173,.061),UDim2.fromScale(.896,.056),true)
local strikes=label(gui,"Strikes","看单次命中",UDim2.fromScale(.173,.061),UDim2.fromScale(.104,.056),true)
local finishButton=label(gui,"Finale","看斩杀",UDim2.fromScale(.173,.061),UDim2.fromScale(.104,.129),true)
local swapOutfit=label(gui,"Outfit","换白衣 A",UDim2.fromScale(.173,.061),UDim2.fromScale(.896,.129),true)
local torchTier=label(gui,"TorchTier","切到一阶",UDim2.fromScale(.173,.061),UDim2.fromScale(.104,.056),true)
local frostForm=label(gui,"WinterForm","切换永夜",UDim2.fromScale(.173,.061),UDim2.fromScale(.104,.129),true)
local frostNames={"白昼","永夜","原生"}
local winter,winterFive=1,true
local azure,looks=true,nil
local outfit=3
local chainButton=label(gui,"Chain","看单组",UDim2.fromScale(.173,.061),UDim2.fromScale(.104,.202),true)
local ultimateButton=label(gui,"Ultimate","看大招",UDim2.fromScale(.173,.061),UDim2.fromScale(.896,.202),true)
local duo,finishing,chain,ultimate=true,false,false,true
local commands={"完整大招","梅花 · 飞行","方块 · 寒冰","黑桃 · 高爆"}
local sequence={{.09,"deploy"},{.72,"flight",2},{1.16,"ice",3},{1.94,"blast",4}}
local action,cycleSkills=1,false
local aceRow=row:Clone()
aceRow.Name,aceRow.Parent="Hands",gui
generation=0
local pendingAt,caption
local function prepared()
    for i,id in ipairs(choices) do
        local look=looks and looks[i]
        if rules.plants[id].custom then
            if id=="Frost" and look and look.skin==2 then
                -- Each outfit already includes both ranks. Its reflection
                -- can load in parallel with the introduction.
                if not cast.ready(id,look.form) or not gardenEffects.ready(look.form==2 and "Night" or "Dawn") then return false end
            else
                if not cast.ready(id) or not gardenEffects.ready(id) then return false end
                if look and look.tier==5 then
                    if id=="Frost" and not gardenEffects.ready("FrostFive") then return false end
                    if id=="Torch" and (not gardenEffects.ready("AzureTorch") or not gardenEffects.ready("AzureSerpent")) then return false end
                end
            end
        elseif id~="Melon" and not plants.baseReady(id) then return false end
    end
    return true
end
local function roll(now)
    phase,start="intro",now+.11
    title.Text=caption
    view.display({phase=phase,generation=generation,choices=choices,looks=looks,field=field,seat=1,showAt=start})
end
local function enter(index,afterPush)
    title.Visible=true
    row.Visible,aceRow.Visible,showcase.Text=true,false,"王牌绅士"
    strikes.Visible,finishButton.Visible,swapOutfit.Visible,chainButton.Visible=false,false,false,false
    ultimateButton.Visible=false
    selected=index
    generation=generation+1
    take=kinds[index]
    local ice=take=="Frost"
    torchTier.Visible=take=="Torch" or ice
    frostForm.Visible=ice
    frostForm.Text="切到"..frostNames[winter%3+1]
    local high=ice and winterFive or not ice and azure
    torchTier.Text=high and "切到一阶" or "切到五阶"
    local swan=ice and winter<=2
    looks=(ice or take=="Torch") and {{tier=high and 5 or 1,skin=swan and 2 or 1,form=swan and winter or nil,
        effects=true,skinEffects=true},{tier=1,skin=1,effects=true}} or nil
    pushDemo=take=="Husk" and not afterPush
    choices={take,pushDemo and "Nut" or take=="Nut" and "Pea" or kinds[index%#kinds+1]}
    caption=rules.plants[take].name.."    ·    "..(ice and frostNames[winter] or take=="Torch" and azure and "五阶苍焰" or titles[index])
    plants.prioritize(choices,looks,1)
    for _,id in ipairs(choices) do gardenEffects.prepare(id) end
    if ice and high and not swan then gardenEffects.prepare("FrostFive") end
    if take=="Torch" and high then gardenEffects.prepare("AzureTorch") end
    pendingAt=workspace:GetServerTimeNow()
    if prepared() then roll(pendingAt)
    else
        phase="loading"
        title.Text=rules.plants[take].name.."　·　正在准备模型与特效"
    end
    for j,btn in ipairs(buttons) do
        btn.BackgroundColor3=j==index and mint or ink
        btn.TextColor3=j==index and ink or mint
    end
end
torchTier.Activated:Connect(function()
    if take=="Frost" then winterFive=not winterFive else azure=not azure end
    enter(selected)
end)
frostForm.Activated:Connect(function()
    winter=winter%3+1
    enter(selected)
end)
local function control(n,name,text)
    local cols=math.ceil((#kinds+2)/2)
    return label(row,name,text,UDim2.fromScale(.95/cols,.461),UDim2.fromScale(((n-1)%cols+.5)/cols,n<=cols and .24 or .76),true)
end
for j,id in ipairs(kinds) do
    local b=control(j,id,rules.plants[id].name)
    buttons[j]=b
    b.Activated:Connect(function() enter(j) end)
end
local cycle=control(#kinds+1,"Cycle","单株循环")
cycle.Activated:Connect(function()
    auto=not auto
    cycle.Text=auto and "自动轮播" or "单株循环"
end)
local shake=control(#kinds+2,"Shake","震动 · 强")
local function configure()
    view.configure(level*.5,0)
    shake.Text=({"震动 · 关","震动 · 轻","震动 · 强"})[level+1]
end
shake.Activated:Connect(function()
    level=(level+1)%3
    configure()
end)
configure()
if not player.Character then player.CharacterAdded:Wait() end
local function previewFight()
    view.display({field=field,generation=generation,phase=phase,seat=1,looks=looks,balls=pack.balls,melons=pack.melons,
        buds=pack.buds,fireTrails=pack.fireTrails,rindWire=pack.rindWire,ice=pack.ice,puddles=pack.puddles,time=pack.time,events=pack.events,shots=pack.shots,result=pack.result,
        showAt=phase=="result" and start or nil})
end
-- A local viewing mode only. The two shots, hit history, costumes, impacts
-- and sounds use the same client rendering path as a practice match.
local colors={Color3.fromHex("352C48"),Color3.fromHex("831E38"),Color3.fromHex("895009"),Color3.fromHex("204A78")}
local pearl={Color3.fromHex("BCEAFF"),Color3.fromHex("FFD4E4"),Color3.fromHex("FCFDFF"),Color3.fromHex("FFDE83")}
local suits={"plain","flame","ice","blue"}
local suit,high,rotate=1,true,true
local tabs={}
local function tab(n,name,caption)
    return label(aceRow,name,caption,UDim2.fromScale(.24,.46),
        UDim2.fromScale(((n-1)%4+.5)/4,n<=4 and .24 or .76),true)
end
local rank=tab(5,"Rank","切到一阶")
local loop=tab(6,"Loop","锁定花色")
local again=tab(7,"Replay","再看一次")
local mode=tab(8,"Zoom","全场视角")
local close=true
local function deal(index)
    torchTier.Visible,frostForm.Visible=false,false
    suit=index
    title.Visible=true
    row.Visible,aceRow.Visible,showcase.Text=false,true,"全员展示"
    strikes.Visible,finishButton.Visible,swapOutfit.Visible=true,true,true
    local white=outfit==3
    local names=ultimate and commands or white and cards.lightLabels or cards.labels
    local active=white and pearl or colors
    swapOutfit.Text=white and "换黑衣 K" or "换白衣 A"
    chainButton.Visible,ultimateButton.Visible=true,true
    ultimateButton.Text=ultimate and "看普攻" or "看大招"
    action=1
    chainButton.Text=chain and "看单组" or "连续命中"
    strikes.Text=duo and "看单次命中" or "看二连击"
    finishButton.Text=finishing and "看二连击" or "看斩杀"
    finishButton.BackgroundColor3=finishing and active[index] or ink
    finishButton.TextColor3=finishing and white and ink or Color3.fromRGB(255,244,178)
    generation+=1
    phase="cards"
    start=workspace:GetServerTimeNow()
    pack=rules.startDuel({"Double","Pea"},{0,math.pi})
    pack.field,pack.phase,pack.seat,pack.generation=field,"fight",1,generation
    pack.looks={{skin=outfit,tier=high and 5 or 1,effects=true},{skin=1,tier=1,effects=true}}
    local a,b=table.unpack(pack.balls)
    a.x,a.y,a.vx,a.vy,a.manual,a.aim,a.nextShot=49,80,0,0,true,0,0
    b.x,b.y,b.vx,b.vy,b.manual,b.aim,b.nextShot=165,80,0,0,true,math.pi,0
    if finishing then
        -- Local sample only. The first hit leaves HP, the second actually wins.
        local scale=index==2 and rules.double.fireScale or index==4 and rules.double.blueScale or 1
        b.hp=rules.roundHP((rules.plants.Double.damage+3)*scale)
        b.initialHP=b.hp
    end
    title.Text="王牌绅士 "..(white and "A" or "K").."   ·   "..(high and "五阶" or "一阶").."   ·   "..names[index]..
        (ultimate and "" or finishing and "   ·   斩杀" or chain and "   ·   连续命中" or duo and "   ·   二连击" or "   ·   单次命中")
    rank.Text=high and "切到一阶" or "切到五阶"
    loop.Text=ultimate and (cycleSkills and "锁定技能" or "轮播技能") or rotate and "锁定花色" or "自动轮播"
    for j,b in ipairs(tabs) do
        b.Text=(j==index and "✓   " or "")..names[j]
        b.BackgroundColor3=j==index and active[j] or ink
        b.UIStroke.Color=white and Color3.fromRGB(69,137,244) or Color3.fromRGB(255,213,102)
        b.TextColor3=j==index and (white and ink or Color3.fromRGB(255,244,178)) or Color3.fromRGB(224,238,234)
        b.UIStroke.Enabled=j==index
    end
    if not ultimate then
        rules.fireControl(pack,1,"down")
        if not chain then rules.fireControl(pack,1,"up") end
    end
    view.display(pack)
end
for j,id in ipairs(suits) do
    local b=tab(j,id,cards.labels[j])
    local edge=Instance.new("UIStroke")
    edge.Color,edge.Thickness=Color3.fromRGB(255,213,102),2
    edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    edge.Parent=b
    tabs[j]=b
    b.Activated:Connect(function()
        if ultimate then cycleSkills=false else rotate=false end
        deal(j)
    end)
end
swapOutfit.Activated:Connect(function()
    outfit=outfit==2 and 3 or 2
    deal(suit)
end)
rank.Activated:Connect(function() high=not high deal(suit) end)
strikes.Activated:Connect(function()
    ultimate=false
    duo,finishing,chain=not duo,false,false
    deal(suit)
end)
finishButton.Activated:Connect(function()
    ultimate=false
    duo,finishing,chain=true,not finishing,false
    deal(suit)
end)
chainButton.Activated:Connect(function()
    ultimate=false
    duo,finishing,chain=true,false,not chain
    deal(suit)
end)
ultimateButton.Activated:Connect(function()
    ultimate=not ultimate
    duo,finishing,chain=true,false,not ultimate
    deal(1)
end)
again.Activated:Connect(function() deal(suit) end)
loop.Activated:Connect(function()
    if ultimate then
        cycleSkills=not cycleSkills
        loop.Text=cycleSkills and "锁定技能" or "轮播技能"
        return
    end
    rotate=not rotate
    loop.Text=rotate and "锁定花色" or "自动轮播"
end)
mode.Activated:Connect(function()
    close=not close
    mode.Text=close and "全场视角" or "近景视角"
end)
showcase.Activated:Connect(function()
    if phase=="cards" then enter(selected) else deal(suit) end
end)
run:BindToRenderStep("AceCloseup",Enum.RenderPriority.Camera.Value+2,function()
    if phase~="cards" or not close or pack.result then return end
    local camera=workspace.CurrentCamera
    if not camera then return end
    local size=camera.ViewportSize
    local aspect=math.max(.2,size.X/math.max(size.Y,1))
    local center=Vector3.new(field.x+.32,field.y+4.71,field.z)
    local distance=math.max(7.63,13.6/aspect)/math.tan(math.rad(18))
    local dir=Vector3.new(0,.726,.69).Unit
    camera.CFrame=CFrame.lookAt(center+dir*distance,center)
    camera.Focus=CFrame.new(center)
end)
local function drawPair(age)
    if pack.result then
        if workspace:GetServerTimeNow()-pack.showAt>timing.duration.Double+.48 then
            deal(rotate and suit%#suits+1 or suit)
        end
        return
    end
    -- Hold the preview clock during a long Studio frame. A short blade
    -- contact and its sound must not both disappear into one catch-up step.
    local goal=math.max(0,age-.47)
    if goal>pack.time+.088 then
        local excess=goal-pack.time-.088
        start+=excess
        age-=excess
        goal-=excess
    end
    if ultimate then
        if age>5.51 then deal(cycleSkills and suit%4+1 or suit) return end
    elseif age>(chain and 5.41 or 3.58) then deal(rotate and suit%#suits+1 or suit) return end
    local changed=false
    while not pack.result and pack.time+1/60<=goal do
        -- In the single-hit example the second throw is aimed wide.
        -- Keep both projectiles and let the normal hit test decide the result.
        pack.balls[1].aim=not duo and pack.shotId==1 and .452 or 0
        if ultimate then
            local step=sequence[action]
            if step and pack.time>=step[1] then
                if action==1 then rules.deployDrones(pack,1)
                elseif suit==1 or suit==step[3] then rules.useDrone(pack,1,step[2]) end
                action+=1
            end
        end
        rules.step(pack,1/60)
        -- Four pairs on the same moving clock. No scene reset between hits.
        if chain and pack.shotId==8 and pack.balls[1].pressed then
            rules.fireControl(pack,1,"up")
        end
        -- Select the preview element on the local pair before any hit.
        for _,s in ipairs(pack.shots) do
            if s.pair then s.pair.element=suits[suit] end
        end
        for _,e in ipairs(pack.events) do
            if e.kind=="fire" and not e.drone then e.element=suits[suit] end
        end
        changed=true
    end
    if pack.result then
        title.Visible=false
        pack.phase,pack.showAt="result",workspace:GetServerTimeNow()+timing.lead
    end
    if changed then view.display(pack) end
end
enter(selected)
run.Heartbeat:Connect(function()
    local now=workspace:GetServerTimeNow()
    if phase=="loading" then
        if prepared() or now-pendingAt>=9 then roll(now) end
        return
    end
    local age=now-start
    if phase=="cards" then drawPair(age) return end
    if phase=="intro" and age>=timing.intro(choices) then
        phase="ready"
        start=now
        view.display({field=field,generation=generation,choices=choices,looks=looks,phase="launch",seat=1})
    elseif phase=="ready" and age>.32 and pushDemo then
        -- Lead into the original ultimate demo with one live normal shot.
        phase,start="fight",now
        pack=rules.new(choices,{0,math.pi})
        local a,b=pack.balls[1],pack.balls[2]
        a.x,b.x,a.nextShot=36,161,1
        a.vx,a.vy,b.vx,b.vy=0,0,-40,0
        title.Text="椰子炮    ·    直击护体坚果"
        previewFight()
    elseif phase=="ready" and age>.32 and take=="Nut" then
        phase,start="fight",now
        pack=rules.new(choices,{0,math.pi})
        local a,b=pack.balls[1],pack.balls[2]
        a.x,b.x,b.hp,b.nextShot=49,113,200,.92
        a.vx,a.vy,b.vx,b.vy=0,0,rules.speed,0
        title.Text="坚果墙    ·    三相护体"
        previewFight()
    elseif phase=="ready" and age>.32 and take=="Melon" then
        phase,start="fight",now
        pack=rules.new(choices,{0,math.pi})
        local a,b=pack.balls[1],pack.balls[2]
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.x,b.x,a.nextShot,b.nextShot=74,150,.61,math.huge
        a.load,b.hp="whole",219
        title.Text="西瓜投手    ·    整瓜抛投"
        previewFight()
    elseif phase=="ready" and age>.32 and rules.plants[take].custom then
        phase,start="fight",now
        pack=rules.new(choices,{0,math.pi})
        local a,b=pack.balls[1],pack.balls[2]
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.x,b.x,a.nextShot,b.nextShot=78,138,.41,math.huge
        if take=="Boxer" then b.x=107 a.focus=2
        elseif take=="Loop" then b.x=187
        elseif take=="Husk" then
            -- The setup shot banks five real chips. No simulated extra damage.
            a.x,b.x,a.aim,a.nextShot=42,rules.width-rules.radius,2.9,.11
        elseif take=="Torch" then
            a.x,a.y,b.x,b.y=52,84,146,92
            a.vx,a.vy,b.vx,b.vy=32,26,-28,-32
            a.hp=221
            rules.special(pack,1,0)
        elseif take=="Leaf" then a.series=1
        elseif take=="FirePea" then
            a.x,a.y,a.vy,b.x=47,134,-rules.speed,171
            rules.fireControl(pack,1,"manual")
        elseif take=="Frost" then a.x,b.x=51,174
        elseif take=="Corn" then a.series=2 end
        b.hp=({FirePea=420,Loop=20,Boxer=50,Husk=72,Frost=535,Corn=25,Leaf=37,Torch=267,Puff=17})[take]
        title.Text=rules.plants[take].name.."   ·   "..rules.plants[take].info
        previewFight()
    elseif phase=="fight" then
        local a,b=pack.balls[1],pack.balls[2]
        while not pack.result and pack.time+1/60<=age do
            if take=="Nut" then
                local tick=math.floor(pack.time*60+.5)+1
                if tick==35 then rules.special(pack,1,0) end
                -- Let the first roll recharge and hit again past the old seven-second limit.
                if tick==106 or tick==245 or tick==590 then rules.bowl(pack,1,"auto") end
                b.aim=math.atan2(a.y-b.y,a.x-b.x)
            end
            if pushDemo then
                if pack.time>=.25 and not b.aegisUsed then rules.special(pack,2,0) end
            elseif take=="Husk" and pack.time>=1 then
                a.aim=math.atan2(b.y-a.y,b.x-a.x)
                if pack.time>=2.14 and not a.drillUsed then rules.special(pack,1,a.aim) end
            end
            if take=="FirePea" then
                local frame=math.floor(pack.time*60+.5)
                local dx=b.x-a.x
                if frame>=79 and frame<=149 then
                    a.aim=math.atan2(10-b.y-a.y,dx)
                elseif frame>=198 and frame<=325 then
                    a.aim=math.atan2(2*(rules.height-14.3)+b.y-a.y,dx)
                elseif frame>=471 then
                    -- Unfold three banks with the expanding collision radii.
                    local rise=4*rules.height-rules.firePea.radius[3]*(1+2.2+2.4+1.3)
                    a.aim=math.atan2(rise-a.y-b.y,dx)
                else a.aim=math.atan2(b.y-a.y,dx) end
                if frame==29 or frame==84 or frame==200 or frame==474 then rules.fireControl(pack,1,"down") end
                if frame==32 or frame==148 or frame==324 or frame==598 then rules.fireControl(pack,1,"up") end
                if frame==378 then rules.special(pack,1,a.aim) end
            elseif take=="Frost" then
                if pack.time>=3.01 and pack.time<3.61 then a.vx,a.vy=44,0
                elseif pack.time>=3.61 and pack.time<4.41 then a.vx,a.vy=0,41
                else a.vx,a.vy=0,0 end
                if pack.time>=4.66 and not a.swapped then rules.swap(pack,1) end
                if rules.canFrost(a) and pack.time>=6.24 then rules.special(pack,1,0) end
                if a.frostUsed and pack.time>=9.52 then rules.swap(pack,1) end
                a.aim=math.atan2(b.y-a.y,b.x-a.x)
            elseif take=="Torch" then
                a.aim=math.atan2(b.y-a.y,b.x-a.x)
            end
            rules.step(pack,1/60)
            if take=="Melon" then
            if a.thrown=="giant" then pack.firedGiant=true end
            if pack.firedGiant then a.load="whole"
            elseif pack.time>.64 and a.rounds<3 then a.load="slice" end
            end
        end
        if pack.result then
            phase,start="result",now+timing.lead
            title.Text=rules.plants[take].name.."    ·    "..(take=="Frost" and winter<=2 and (winter==2 and "镜湖葬月" or "霜尽天明") or take=="Torch" and azure and "苍焰龙陨" or moves[selected])
        elseif pushDemo then
            if pack.time>=3 then enter(selected,true) return end
            if b.aegis then
                title.Text=b.wallRush and "椰子炮    ·    直击推墙"
                    or b.hp<rules.plants.Nut.life and "撞墙    ·    护体仍在    ·    反击 +"..rules.points(b.aegis.bonus)
                    or "坚果墙    ·    三相护体已开启"
            end
        elseif take=="Nut" then
            local g=a.aegis
            if g then
                title.Text="三相护体   ·   全场持续   ·   下一击 +"..rules.points(g.bonus)
            end
        elseif take=="FirePea" then
            title.Text="火焰豌豆射手　·　"..(pack.time<1.3 and "点射　黄色火焰豌豆"
                or pack.time<3.3 and "第二阶段　借墙折射" or pack.time<6.3 and "第三阶段　流光双折"
                or pack.time<7.85 and "烈阳禁环　三连发" or "三次折射　烈阳贯穿")
        elseif take=="Frost" then
            title.Text=frostNames[winter].."　·　"..(a.swapped and pack.time-a.swapped<.6 and "最远换位" or winter<=2 and a.mirror and a.mirror.awake and pack.time-a.mirror.awake<=1.15 and (winter==2 and "霜镜双生　·　月下离影" or "霜镜双生　·　晨露分光") or a.echo and "霜镜双生　·　三株齐射" or a.frostUsed and "霜镜双生　·　常驻分身"
                or a.mirror and "冰镜幻身" or pack.ice.a and "冰锥　·　冰道减速" or "冰晶弹")
                .."　失温 "..(b.frost or 0).."/6"
        elseif take=="Torch" then
            local d=a.serpent
            if d and (d.phase=="rise" or d.phase=="dive") then
                title.Text="焚天龙陨   ·   "..(d.phase=="rise" and "盘旋升空" or "锁定落点")
            elseif d then
                title.Text=string.format("%s   ·   吞珠 %d/5   ·   触龙回复 %d/3   ·   召龙能量 %d%%",
                    d.phase=="hunt" and (azure and "苍焰追击" or "赤金追击") or (azure and "五阶苍焰" or "炎龙逐珠"),d.level,d.gifts,a.heat)
            else title.Text="焚天龙陨   ·   落地爆燃" end
        elseif take=="Husk" then
            local d=a.drill
            title.Text="螺旋破城炮   ·   "..(not d and "普通炮弹碎壳钉墙" or d.phase=="charge" and (b.drawIn and "吸向中场" or "炮口锁定")
                or d.phase=="flight" and "出膛" or ("吸壳 %d/5   ·   %.1fs 后撞墙"):format(d.n,rules.spiralSeconds(d.at+d.duration,pack.time)))
        elseif take~="Melon" then title.Text=rules.plants[take].name.."   ·   "..rules.plants[take].info
        elseif b.inJuice then title.Text="大西瓜    ·    瓜汁减速 35%"
        elseif a.thrown=="giant" then title.Text="大西瓜    ·    单颗抛投"
        elseif a.rounds==3 then title.Text="三轮完成    ·    大瓜就绪"
        elseif age>1.34 then title.Text="瓜片破碎    ·    连投 "..a.rounds.."/3" end
        previewFight()
    elseif phase=="ready" and age>.32 then
        phase="result"
        start=now+timing.lead
        pack=rules.new(choices,{0,math.pi})
        local a,b=pack.balls[1],pack.balls[2]
        a.vx,a.vy,b.vx,b.vy=0,0,0,0
        a.x,b.x=77,147
        b.hp=0
        local e={id=1,seat=2,kind="hit",x=b.x,y=b.y,t=1,
            amount=12,nx=1,ny=0,lethal=true,force=1}
        title.Text=rules.plants[take].name.."    ·    "..moves[selected]
        view.display({field=field,generation=generation,phase=phase,seat=1,balls=pack.balls,
            time=1,events={e},shots={},result=1,showAt=start})
    elseif phase=="result" and age>=timing.finish(take,looks and looks[1]) then
        phase="victory"
        title.Text=rules.plants[take].name.."    ·    胜利"
    elseif phase=="victory" and age>=timing.finish(take,looks and looks[1])+1.56 then
        enter(auto and selected%#kinds+1 or selected)
    end
end)
