local Storage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Rules = require(Storage:WaitForChild("Combat"))
local Timing = require(Storage:WaitForChild("ShowTiming"))
local Hud = require(Storage:WaitForChild("DuelHud"))
local View = require(Storage:WaitForChild("CourtView"))
task.defer(function()
    require(Storage:WaitForChild("AceWear")).warm()
    require(Storage:WaitForChild("AceCards"))
end)
local Run = game:GetService("RunService")
local Display=require(Storage:WaitForChild("DisplaySettings"))
-- Default to fewer particles on touch-only devices. The settings panel can override this.
if Input.TouchEnabled and not Input.KeyboardEnabled then Display.effects=1 end
Display.bind(game:GetService("Lighting"))
local channel = Storage:WaitForChild("PlantDuel")
local gui = Instance.new("ScreenGui")
gui.Name = "PlantDuel"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function panel(class, parent, size, pos, color)
    local obj = Instance.new(class)
    obj.Size, obj.Position = size, pos
    obj.BackgroundColor3 = color
    obj.BorderSizePixel = 0
    obj.Parent = parent
    return obj
end
local function round(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = radius
    c.Parent = obj
end
local function label(parent, size, pos, button)
    local el = panel(button and "TextButton" or "TextLabel",parent,size,pos,Color3.fromRGB(47,79,104))
    el.Font = Enum.Font.GothamMedium
    el.TextColor3 = Color3.fromRGB(246,249,220)
    el.TextScaled = true
    local cap = Instance.new("UITextSizeConstraint")
    cap.MaxTextSize = 24
    cap.Parent = el
    if button then round(el,UDim.new(0,8)) else el.BackgroundTransparency = 1 end
    return el
end
local scale = UDim2.fromScale
-- Transparent overlay only. The actual playfield, units and projectiles are in Workspace.
local root = panel("Frame",gui,scale(1,1),scale(0,0),Color3.new())
root.Name = "MatchHud"
root.BackgroundTransparency = 1
root.Active = false
View.hudBounds(root,.163,.841)
local gold = Color3.fromRGB(244,203,128)
local ink = Color3.fromRGB(32,58,56)
local function pill(obj)
    obj.BackgroundColor3 = ink
    obj.BackgroundTransparency = .12
    round(obj,UDim.new(0,12))
end
local status = label(root,scale(.64,.073),scale(.18,.015))
status.Name="MatchHeading"
pill(status)
local note = label(root,scale(.64,.06),scale(.18,.804))
note.Name="MatchTip"
pill(note)
local actions = panel("Frame",root,scale(.86,.093),scale(.07,.883),ink)
actions.BackgroundTransparency = 1
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(.018,0)
layout.Parent = actions
-- Two small garden plaques flank a separate clock. The pale strip lags only damage.
local life = {}
local function rim(obj,color)
    local edge=Instance.new("UIStroke")
    edge.Color=color
    edge.Thickness=1.5
    edge.Transparency=.23
    edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    edge.Parent=obj
end
local clockPanel=label(root,scale(.086,.074),scale(.457,.015))
pill(clockPanel)
rim(clockPanel,gold)
clockPanel.Font=Enum.Font.GothamBold
Hud.clock(clockPanel)
for i=1,2 do
    local tint=i==1 and Color3.fromRGB(88,222,203) or Color3.fromRGB(255,144,87)
    local plaque=panel("Frame",root,scale(.29,.074),scale(i==1 and .155 or .555,.015),ink)
    plaque.Name="Health"..i
    pill(plaque)
    rim(plaque,tint)
    local title=label(plaque,scale(.61,.55),scale(.035,.06))
    title.TextColor3=tint
    title.TextXAlignment=Enum.TextXAlignment.Left
    local hp=label(plaque,scale(.31,.48),scale(.65,.10))
    hp.TextXAlignment=Enum.TextXAlignment.Right
    hp.Font=Enum.Font.GothamBold
    local track=panel("Frame",plaque,scale(.926,.18),scale(.037,.68),Color3.fromRGB(20,35,33))
    round(track,UDim.new(.5,0))
    local loss=panel("Frame",track,scale(1,1),scale(0,0),Color3.fromRGB(255,242,182))
    local fill=panel("Frame",track,scale(1,1),scale(0,0),tint)
    round(loss,UDim.new(.5,0))
    round(fill,UDim.new(.5,0))
    life[i]={tint=tint,plaque=plaque,title=title,hp=hp,loss=loss,fill=fill}
    Hud.healthBar(life[i])
end
local charge=label(root,scale(.29,.042),scale(.155,.098))
charge.Name="PeaBurstProgress"
charge.Visible=false
pill(charge)
local drawCounter=Hud.counter(charge)
drawCounter(nil)
local followDamage=Rules.points(Rules.double.followDamage)
local pairLabels={
    plain={"普通双发  ·  连中 "..Rules.points(Rules.plants.Double.damage).." + "..followDamage,Color3.fromRGB(199,244,144)},
    ice={"寒冰双发  ·  降移速与攻速",Color3.fromRGB(132,234,255)},
    flame={"火焰双发  ·  "..Rules.double.fireScale.." 倍  ·  解冻",Color3.fromRGB(255,189,110)},
    blue={"蓝火双发  ·  "..Rules.double.blueScale.." 倍  ·  解冻",Color3.fromRGB(166,204,255)},
}
-- Buttons live outside the action list, so two touches can aim and roll together.
local function skillButton(name,x,tint)
    local el=label(root,scale(.205,.105),scale(x,.865),true)
    el.Name=name
    el.Text=""
    el.BackgroundColor3=ink
    el.BackgroundTransparency=.06
    el.Visible=false
    rim(el,tint)
    local title=label(el,scale(.92,.44),scale(.04,.065))
    title.Font=Enum.Font.GothamBold
    title.TextColor3=tint
    local sub=label(el,scale(.91,.29),scale(.045,.535))
    return el,title,sub
end
local mint=Color3.fromRGB(135,245,212)
local flip,flipTitle,guardHint=skillButton("FlipShell",.023,mint)
local bowl,bowlTitle,reloadHint=skillButton("Bowl",.772,gold)
local reloadBar=panel("Frame",bowl,scale(.88,.052),scale(.06,.89),gold)
round(reloadBar,UDim.new(.5,0))
local keys=Input.KeyboardEnabled
flipTitle.Text=keys and "翻面  Q" or "翻面"
local steer,steerTitle,steerHint=skillButton("Turn",.772,mint)
local special,specialTitle,specialHint=skillButton("PlantSkill",.023,gold)
local swap,swapTitle,swapHint=skillButton("MirrorSwap",.772,mint)
local drawSquadCharge=Hud.skill(special,specialTitle,specialHint,"PeaSquad",gold)
local dronePanel=Hud.drones(skillButton,keys,Rules)
local rainPanel=Hud.rain(skillButton,keys,Rules)
local serpentPanel=Hud.serpent(skillButton,keys,Rules)
local spiralPanel=Hud.spiral(skillButton,keys,Rules)
local aegisPanel=Hud.aegis(skillButton,keys,Rules)
local gardenUI=require(Storage:WaitForChild("GardenUI"))
local turnBar=panel("Frame",steer,scale(.88,.052),scale(.06,.89),mint)
round(turnBar,UDim.new(.5,0))
local drawTurnTimer=Hud.skill(steer,steerTitle,steerHint,"Turn",mint)
local drawBowlTimer=Hud.skill(bowl,bowlTitle,reloadHint,"Bowl",gold)
Hud.skill(flip,flipTitle,guardHint,"FlipShell",mint)
local bowlHold,turnHold
local preferManual=Input.MouseEnabled and keys
local modeButton=label(root,scale(.137,.057),scale(.009,.098),true)
modeButton.Name,modeButton.Visible="FireMode",false
pill(modeButton)
local shootDial=Hud.reticle(root)
local sampledAt,lastPress,stock,refillAt=0,-1,nil,-1
local turnRate=View.setSensitivity(1)
local function displayBurst(v)
    local b=v.phase=="fight" and v.balls[v.seat]
    if b and (b.drones or b.nextSquad or b.drill or b.rain or b.serpent) then note.Visible=false end
    local armed=b and b.broughtBean~=false and b
    dronePanel.update(armed,v.time)
    rainPanel.update(armed)
    serpentPanel.update(armed,v.time,v.looks and v.looks[v.seat])
    spiralPanel.update(armed,v.time)
    local nut=b and b.kind=="Nut" or false
    flip.Visible,bowl.Visible=nut,nut
    aegisPanel.update(armed)
    if nut then note.Visible=false end
    local isMelon=b and b.kind=="Melon"
    local frost=b and b.kind=="Frost"
    special.Visible=b and (((b.kind=="Pea" or b.kind=="FirePea") and b.broughtBean~=false) or b.kind=="Loop" or b.kind=="Boxer" or frost) or false
    special.Active=not (frost and not armed)
    special.Selectable=special.Active
    local aimLeft=frost and Rules.swapAimLeft(b,v.time) or 0
    swap.Visible=frost and (b.mirror~=nil or aimLeft>0) or false
    if frost then
        local z,g=v.balls[3-v.seat],b.mirror
        local n=z.frost or 0
        local ready=Rules.canFrost(b)
        special.AutoButtonColor=ready==true
        specialTitle.Text=not armed and "无豆强化" or "霜镜双生"..(keys and not b.frostUsed and "  E" or "")
        specialTitle.TextColor3=ready and gold or mint
        specialHint.Text=not armed and ("分身 %.1f 秒 · 失温 %d/6"):format(Rules.frostProfile(b).mirror,n)
            or b.frostUsed and (b.echo and ("三株同场 · %.1fs"):format(math.max(0,b.echo.ends-v.time)) or "常驻 · 冰锥命中再召唤") or ready and "就绪 · 每场一次"
            or b.frostReady and "受控中" or ("失温 "..n.."/6 · 满层解锁")
        drawSquadCharge(b.frostReady and 1 or n/Rules.frost.max)
        if g or aimLeft>0 then
            local wait=math.max(0,(b.swapAt or 0)-v.time)
            local can=Rules.canSwap(b,v.time,z)
            swap.AutoButtonColor=can==true
            local target=Rules.swapTarget(b,v.time)
            swapTitle.Text=wait>.001 and ("换位  %.1fs"):format(wait) or "最远换位"..(keys and "  Q" or "")
            swapTitle.TextColor3=can and mint or Color3.fromRGB(166,182,192)
            swapHint.Text=aimLeft>0 and ("自动瞄准 · %.1fs"):format(math.ceil(aimLeft*10-1e-6)/10)
                or wait<=.001 and not can and "最远落点暂不可用"
                or target and target.free and "最远目标 · 常驻" or target and ("最远目标 · %.1fs"):format(math.max(0,target.ends-v.time)) or ""
        end
    elseif b and b.kind=="FirePea" then
        local z=v.balls[3-v.seat]
        local ready=Rules.canSun(b)
        special.AutoButtonColor=ready
        specialTitle.Text="烈阳禁环"..(keys and not b.sunUsed and "  E" or "")
        specialTitle.TextColor3=ready and gold or Color3.fromRGB(235,161,99)
        specialHint.Text=b.sunAt and "三连发 · 拖动改向"
            or z.sunRings and ("%d 圈 · %s"):format(z.sunRings,z.kind=="Frost" and "真身显形" or "持续整局")
            or b.sunUsed and "本场已用" or ready and "整局标记 · 限制位移" or "受控中"
        drawSquadCharge(ready and 1 or (z.sunRings or 0)/#Rules.firePea.rings)
    elseif b and b.kind=="Pea" then
        local cfg=Rules.peaSquad
        local look=v.looks and v.looks[v.seat]
        local charging=look and look.skin==3 and look.skinEffects~=false and "风车糖果蓄力"
            or look and look.tier==5 and look.effects and "荧光豌豆蓄力" or "金豆蓄力"
        local n,need=#b.sprouts,cfg.seeds
        local ready=Rules.canSquad(b)
        special.AutoButtonColor=ready
        specialTitle.Text="撒豆成兵"..(keys and not b.squadUsed and "  E" or "")
        specialTitle.TextColor3=(ready or b.nextSquad) and gold or b.squadUsed and Color3.fromRGB(151,167,161) or Color3.fromRGB(205,217,205)
        specialHint.Text=b.squadUsed and not b.nextSquad and "本场已用"
            or b.drillHeld and "压制中" or b.sealUntil and "绝对冰封" or b.stunUntil and "麻痹中"
            or b.nextSquad and (b.squadIndex==cfg.count and charging or b.squadIndex>need and "第二轮 · 逆序齐射" or "第一轮 · 齐射")
            or ready and "就绪 · 每场限一次"
            or string.format("留芽 %d/%d · 每场一次",n,need)
        drawSquadCharge(b.nextSquad and 1 or n/need)
    elseif special.Visible then
        special.AutoButtonColor=true
        specialTitle.TextColor3=gold
        drawSquadCharge(1)
        specialTitle.Text=(b.kind=="Loop" and "收镖" or "突进")..(keys and "  E" or "")
        specialHint.Text=b.kind=="Loop" and (b.loop and "提前召回" or "接住时获得减伤") or "朝准星冲刺"
    end
    modeButton.Visible=b and Rules.plants[b.kind].interval~=nil or false
    if modeButton.Visible then
        modeButton.Text=(b.manual and "半自动" or "自动攻击")..(keys and "  R" or "")
        modeButton.TextColor3=b.manual and mint or gold
    end
    steer.Visible=b and Rules.hasTurn(b.kind) or false
    if steer.Visible then
        local left=math.max(0,(b.turnReadyAt or 0)-v.time)
        local ready=Rules.canTurn(b,v.time)
        steer.AutoButtonColor=ready
        steerTitle.TextColor3=ready and mint or Color3.fromRGB(189,202,198)
        local dragging=turnHold and turnHold.input
        local count=b.turnCharges or 0
        if stock and count>stock then refillAt=os.clock() end
        stock=count
        local fresh=not Display.reduce and os.clock()-refillAt<.32
        steer.BackgroundColor3=fresh and Color3.fromRGB(39,107,76) or ink
        steerTitle.Text=dragging and "松开转向" or (keys and "WASD  " or "转向  ")..count.."/"..Rules.turnCapacity
        steerHint.Text=b.sealUntil and "绝对冰封" or b.butterUntil and "黄油限制转向" or b.frozen and "冰冻中" or b.stunUntil and "麻痹中" or dragging and "拖动选择方向"
            or left>.001 and string.format("%.1f 秒恢复一格",left)
            or keys and "双键斜向 · 点此掉头" or "拖动定向 · 点按掉头"
        local progress=1-math.clamp(left/(b.kind=="Boxer" and 5 or Rules.turnCooldown),0,1)
        turnBar.Size=scale(.88*progress,.039)
        drawTurnTimer(progress)
    end
    charge.Visible=b~=nil and b~=false
    if not charge.Visible then drawCounter(nil) return end
    local skill=Rules.peaBurst
    charge.Position=scale(v.seat==1 and .155 or .555,.098)
    if Rules.plants[b.kind].custom then
        drawCounter(nil)
        charge.Text= gardenUI.meter(b,v)
        charge.TextColor3=mint
        return
    end
    drawCounter(b,b.aegis and Rules.nut.elements)
    if isMelon then
        local ready=b.load=="giant"
        local label=ready and (b.raiseAt and not b.lowerAt and "大瓜蓄力" or "大瓜就绪")
            or b.load=="slice" and "三片连投" or "整瓜投掷"
        charge.Text=string.format("连投 %d/%d  ·  %s",b.rounds,Rules.melon.needed,label)
        charge.TextColor3=ready and gold or b.load=="slice" and Color3.fromRGB(255,180,148) or Color3.fromRGB(196,246,118)
        return
    end
    if nut then
        local cfg=Rules.nut
        local ready=not b.drillHeld and not b.stunUntil and not b.rollUntil and b.charges>0
        local left=math.max(0,(b.reloadAt or v.time)-v.time)
        if b.aegis then
            charge.Text=string.format("雷 · 火 · 冰   冲刺回充 %d/%d",b.blocks,cfg.goal)
        else
            local orbs=b.orbs or {}
            local counts,names={},{}
            for _,id in ipairs(orbs) do counts[id]=(counts[id] or 0)+1 end
            for _,id in ipairs(cfg.elements) do
                if counts[id] then
                    local label=id=="thunder" and "雷" or id=="ice" and "冰" or "火"
                    names[#names+1]=counts[id]==1 and label or label.."×"..counts[id]
                end
            end
            charge.Text=string.format("%d/%d  %s  ·  回充 %d/%d",#orbs,cfg.orbCap,
                #names>0 and table.concat(names," ") or "普通 20",b.blocks,cfg.goal)
        end
        charge.TextColor3=mint
        guardHint.Text=string.format("减伤  正 %d%%  ·  背 %d%%",b.frontGuard,b.backGuard)
        guardHint.TextColor3=(b.frontGuard==0 or b.backGuard==0) and gold or mint
        bowlTitle.Text=(bowlHold and "松手冲刺  " or keys and "按住 E  " or "按住预览  ")..b.charges.."/"..cfg.charges
        bowlTitle.TextColor3=ready and gold or Color3.fromRGB(181,188,180)
        bowl.AutoButtonColor=ready
        if bowlHold then
            local _,automatic=View.bowlDirection()
            reloadHint.Text=automatic and (keys and "锁定对手 · 左键可改向" or "锁定对手 · 拖动可改向") or "手动瞄准 · 青色反弹"
        else
            reloadHint.Text=b.sealUntil and "绝对冰封" or b.stunUntil and string.format("麻痹 %.1f 秒",math.max(0,b.stunUntil-v.time)) or b.rollUntil and "高速翻滚中" or left>0 and string.format("%.1f 秒后恢复一格",left) or "保龄球 · 自动瞄准"
        end
        local progress=math.clamp(1-left/cfg.cooldown,0,1)
        if b.drillHeld then reloadHint.Text="压制中 · 无法冲刺" end
        reloadBar.Size=scale(.88*progress,.039)
        drawBowlTimer(progress)
        return
    end
    if b.kind=="Double" then
        local pair=pairLabels[b.lastElement]
        charge.Text=pair and pair[1] or "首发命中  ·  次发基础伤害 "..followDamage
        charge.TextColor3=pair and pair[2] or gold
        return
    end
    local last=b.burstIndex and b.burstIndex-1
    if not last then
        for _,e in ipairs(v.events or {}) do
            if e.kind=="fire" and e.seat==v.seat and e.burst==skill.count and v.time-e.t<skill.gap then
                last=skill.count
            end
        end
    end
    charge.TextColor3=last and gold or Color3.fromRGB(239,249,209)
    charge.Text=last and string.format("反弹五连发  ·  %d / %d",last,skill.count)
        or string.format("五连发  ·  发射 %d/%d  或  命中 %d/%d",b.fired or 0,skill.shots,b.hits or 0,skill.hits)
end
local tweens=game:GetService("TweenService")
local quit = label(root,scale(.126,.073),scale(.86,.015),true)
quit.Name="ExitMatch"
quit.Text="退出练习"
quit.BackgroundColor3=Color3.fromRGB(123,66,53)

-- Kept outside the dynamic action list and independent of launch input.
local reward=label(root,scale(.29,.047),scale(.555,.098))
reward.Name,reward.Visible,reward.Font="ImpactReward",false,Enum.Font.GothamBold
pill(reward)
local squadReadout=Hud.squad(root,reward)
local camLevel,motorLevel,supported=1,0
local function adjustFeedback(cam,motor)
    supported=View.configure(cam/2,motor/2)
    camLevel,motorLevel=cam,supported and motor or 0
end
adjustFeedback(1,0)

local state, uiKey, pendingAngle, touch = {}, "", nil, nil
local function emit(action,value)
    channel:FireServer(action,state.generation,value)
end
quit.Activated:Connect(function() emit("leave") end)
local league=gardenUI.attach(root,emit)
local function swapInput()
    if state.phase~="fight" or state.locked then return end
    local b=state.balls[state.seat]
    if Rules.canSwap(b,state.time,state.balls[3-state.seat]) then emit("swap") end
end
swap.Activated:Connect(swapInput)
local function specialInput()
    if state.phase=="fight" and state.balls[state.seat].kind=="Husk" then
        local b=state.balls[state.seat]
        if Rules.canSpiral(b) then emit("special",View.direction() or b.aim) end
        return true
    end
    if state.phase=="fight" and state.balls[state.seat].kind=="Torch" then
        local b=state.balls[state.seat]
        if Rules.canSerpent(b) then emit("special",b.aim) end
        return true
    end
    if state.phase=="fight" and state.balls[state.seat].kind=="Melon" then
        local b=state.balls[state.seat]
        if Rules.canRain(b) then emit("special",b.aim) end
        return true
    end
    if state.phase=="fight" and state.balls[state.seat].kind=="Double" then
        local b=state.balls[state.seat]
        if Rules.canDeploy(b) then emit("special",b.aim) end
        return true
    end
    if special.Visible and state.phase=="fight" then
        local b=state.balls[state.seat]
        if b.kind=="Pea" and not Rules.canSquad(b) then return true end
        if b.kind=="Frost" and not Rules.canFrost(b) then return true end
        if b.kind=="FirePea" and not Rules.canSun(b) then return true end
        emit("special",View.direction() or state.balls[state.seat].aim)
        return true
    end
end
special.Activated:Connect(specialInput)
dronePanel.open.Activated:Connect(specialInput)
rainPanel.button.Activated:Connect(specialInput)
serpentPanel.button.Activated:Connect(specialInput)
spiralPanel.button.Activated:Connect(specialInput)
local droneKeys={}
local function droneInput(id)
    if state.phase=="fight" and Rules.canDrone(state.balls[state.seat],id,state.time) then
        emit("drone",id)
    end
end
for _,slot in ipairs(dronePanel.slots) do
    local id=slot.id
    droneKeys[Enum.KeyCode[slot.key]]=id
    slot.button.Activated:Connect(function() droneInput(id) end)
end
local mouseDown,lastSent,lastAim=false,nil,0
local function sendSpot(spot,held)
    emit("melonAim",{x=spot.x,y=spot.y,held=held})
    lastAim,lastSent=os.clock(),spot
end
local function trigger(down)
    local b=state.balls[state.seat]
    local angle=View.direction() or b.aim
    if angle then
        emit("trigger",{angle=angle,down=down})
        lastAim,lastSent=os.clock(),angle
    end
end
local function release(cancel)
    local spot=View.melonSpot()
    if spot and state.phase=="fight" then
        if cancel then emit("melonAim","auto") else sendSpot(spot,false) end
        lastSent=nil
    elseif state.phase=="fight" and (mouseDown or touch) then
        if cancel then emit("trigger","cancel") else trigger(false) end
    end
    mouseDown,touch=false,nil
    View.release(not cancel)
end
local function canSteer(v)
    return v.phase=="fight" and not v.locked and Rules.canTurn(v.balls[v.seat],v.time)
end
local function startTurn(event)
    if turnHold or not canSteer(state) or not View.previewTurn(true) then return end
    turnHold={input=event,origin=event.Position,generation=state.generation}
    displayBurst(state)
end
local function finishTurn(cancel)
    local hold=turnHold
    if not hold then return end
    turnHold=nil
    local angle,reverse
    if hold.axis then
        if hold.axis.Magnitude>0 and not Input:GetFocusedTextBox() then
            angle=math.atan2(hold.axis.Y,hold.axis.X)
        end
    else
        angle,reverse=View.turnDirection()
        View.previewTurn(false)
    end
    if not cancel and angle and hold.generation==state.generation and canSteer(state) then
        emit("turn",reverse and "reverse" or angle)
    end
    displayBurst(state)
end
-- The camera faces the same way for both seats. Negative court Y is screen up.
local turnAxes={
    [Enum.KeyCode.W]=Vector2.new(0,-1), [Enum.KeyCode.S]=Vector2.new(0,1),
    [Enum.KeyCode.A]=Vector2.new(-1,0), [Enum.KeyCode.D]=Vector2.new(1,0),
}
local function startKeyTurn(code)
    if not canSteer(state) or Input:GetFocusedTextBox() then return end
    if turnHold then
        if not turnHold.axis or turnHold.code==code then return end
        turnHold.axis=turnHold.axis+turnAxes[code]
        finishTurn(false)
        return
    end
    local press={code=code,axis=turnAxes[code],generation=state.generation}
    turnHold=press
    -- A perpendicular key commits a diagonal immediately. A short tap commits
    -- on release. Holding one key never queues another turn after cooldown.
    task.delay(.05,function()
        if turnHold==press then finishTurn(false) end
    end)
end
local function canBowl()
    local b=state.phase=="fight" and state.balls[state.seat]
    return b and b.kind=="Nut" and b.hp>0 and not b.drillHeld and not b.stunUntil and not b.rollUntil and b.charges>0
end
local function startBowl(event)
    if bowlHold or not canBowl() or not View.preview(true) then return end
    local key=event.KeyCode==Enum.KeyCode.E
    bowlHold={key=key,input=event,generation=state.generation,origin=event.Position}
    displayBurst(state)
end
local function finishBowl(cancel)
    local hold=bowlHold
    if not hold then return end
    local angle,automatic=View.bowlDirection()
    bowlHold=nil
    View.preview(false)
    if not mouseDown and not touch then View.release() end
    if not cancel and angle and hold.generation==state.generation and canBowl() then
        emit("bowl",automatic and "auto" or angle)
    end
    displayBurst(state)
end
local function cancelInput()
    finishBowl(true)
    finishTurn(true)
    release(true)
end
local function toggleMode()
    if not modeButton.Visible or state.phase~="fight" then return end
    release(true)
    preferManual=not state.balls[state.seat].manual
    emit("fireMode",preferManual)
end
modeButton.Activated:Connect(toggleMode)
local displayMenu=require(Storage:WaitForChild("DisplayPanel"))(gui,cancelInput,
    function() return camLevel end,function(level) adjustFeedback(level,motorLevel) end,{
        motor=function(level)
            if level then adjustFeedback(camLevel,level) end
            return supported and motorLevel or nil
        end,
        aim=function(delta)
            if delta then turnRate=View.setSensitivity(turnRate+delta) end
            return turnRate
        end,
    })
local function button(title,callback)
    local el = label(actions,scale(.302,1),scale(0,0),true)
    el.BackgroundColor3 = Color3.fromRGB(39,94,75)
    el.Text = title
    el.Activated:Connect(callback)
    return el
end
-- Keep these choices local until the same packet that commits the launch angle.
-- Practice allows either side to test a bean independently.
local function launchButtons(v)
    local picks={true,true}
    local locked=false
    local function toggle(seat,caption)
        local own=seat==v.seat
        local frost=v.choices[seat]=="Frost"
        local control
        local function render()
            local withBean=picks[seat]
            control.Text=caption..(withBean and " · 带能量豆" or frost and " · 无豆强化" or " · 不带豆")
            control.BackgroundColor3=withBean and ink or frost and Color3.fromRGB(36,93,136) or Color3.fromRGB(75,82,94)
            control.TextColor3=withBean and gold or Color3.fromRGB(225,248,255)
            if own then
                if withBean then note.Text="拖动设定开球方向 · 点能量豆切换携带"
                elseif frost then
                    local cfg=Rules.frostProfile({kind="Frost",broughtBean=false})
                    note.Text=("本局无法开大 · 生命上限 %d · 冰锥分身 %.1f 秒"):format(cfg.maxHP,cfg.mirror)
                else note.Text="本局无法开大 · 普攻和普通技能照常使用" end
            end
        end
        control=button("",function()
            if locked then return end
            picks[seat]=not picks[seat]
            render()
        end)
        control.Name=own and "BringBean" or "BotBringBean"
        control.LayoutOrder=own and 1 or 3
        render()
    end
    toggle(v.seat,"我方")
    if v.practice then toggle(3-v.seat,"陪练") end
    local confirm=button("确认开球",function()
        if locked then return end
        locked=true
        local packet={heading=pendingAngle or (v.seat==1 and 0 or math.pi),
            manual=preferManual and v.choices[v.seat]~="Nut",bringBean=picks[v.seat]}
        if v.practice then packet.botBringBean=picks[3-v.seat] end
        emit("launch",packet)
    end)
    confirm.LayoutOrder=2
end
local plants=require(Storage:WaitForChild("PlantModels"))
plants.prepareCourt()
task.defer(function() require(Storage:WaitForChild("Melon")) end)
local profiles={
    Melon={"三轮瓜片 · 爆裂瓜雨",Color3.fromRGB(139,60,66)},
    Pea={"反弹五连发 · 撒豆成兵",Color3.fromRGB(50,106,73)},
    Double={"元素双发",Color3.fromRGB(42,91,100)},
    Nut={"三相护体 · 受击反攻",Color3.fromRGB(137,85,45)}
}
local function plantCard(id)
    local info=Rules.plants[id]
    local card=button("",function() emit("choose",id) end)
    card.Size=scale(.234,1)
    card.BackgroundColor3=profiles[id][2]
    local border=Instance.new("UIStroke")
    border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    border.Color=gold
    border.Thickness=1.5
    border.Parent=card
    local window=panel("ViewportFrame",card,scale(.96,.62),scale(.02,.015),ink)
    window.BackgroundTransparency=1
    window.Ambient=Color3.fromRGB(172,180,164)
    window.LightColor=Color3.fromRGB(235,232,207)
    window.LightDirection=Vector3.new(-.5,-.9,-.4)
    local model=plants.clone(id)
    model.Parent=window
    plants.watchCard(model,id)
    local camera=Instance.new("Camera")
    camera.CFrame=CFrame.lookAt(Vector3.new(id=="Nut" and 6 or 4.25,3.25,id=="Nut" and 3 or 5.7),Vector3.new(id=="Melon" and -.92 or 0,1.64,0))
    camera.Parent=window
    window.CurrentCamera=camera
    local function fit()
        local size=window.AbsoluteSize
        local ratio=size.Y/math.max(1,size.X)
        camera.FieldOfView=math.clamp(math.deg(2*math.atan((id=="Melon" and .363 or .315)*math.max(1,ratio))),35,110)
    end
    window:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
    local title=label(card,scale(.94,.18),scale(.03,.623))
    title.Font=Enum.Font.GothamBold
    title.Text=info.name
    local desc=label(card,scale(.94,.135),scale(.03,.823))
    desc.TextColor3=Color3.fromRGB(255,229,156)
    desc.Text=profiles[id][1].." · "..Rules.points(Rules.battleHP(info.life)).." 生命上限"
end
local gardenHint = label(gui,scale(.66,.06),scale(.17,.08))
gardenHint.BackgroundTransparency = .15
gardenHint.Visible = false
root.Visible = false
-- In Studio, audition the actual match cues before entering a duel.
local audition
if Run:IsStudio() then
    local audio=require(Storage:WaitForChild("CourtAudio"))
    local scene={root=gui}
    local order={"roll","nut","clash","freeze","burn","blueBurn","thunder","brushPea","wallPea","brushDouble","wallDouble","brushNut","wallNut","fire","hit","leaf"}
    local titles={"保龄球冲刺","坚果撞击","双壳碰撞","寒冰碎裂","火焰焚烧","蓝火迸发","雷电麻痹","豌豆轻擦","豌豆撞墙","双发轻擦","双发撞墙","坚果轻擦","坚果撞墙","豌豆发射","豌豆命中","叶片轻拍"}
    table.insert(order,"droneIce")
    table.insert(order,"droneBlast")
    table.insert(titles,"冰晶空袭")
    table.insert(titles,"高爆空袭")
    table.insert(order,"peaFive")
    table.insert(titles,"五阶豌豆发射")
    for _,pair in ipairs({{"candyFire","糖果发射"},{"candyBig","风车大糖果"},{"candyHit","碎糖命中"}}) do
        table.insert(order,pair[1])
        table.insert(titles,pair[2])
    end
    local busy=false
    audition=label(gui,UDim2.fromOffset(154,34),UDim2.new(1,-166,.17,0),true)
    audition.Name="Audition"
    audition.Text="试听战斗音效"
    audition.BackgroundColor3=ink
    audition.Activated:Connect(function()
        if busy then return end
        busy=true
        local deadline=os.clock()+4
        while audition.Visible and os.clock()<deadline and audio.pending() do
            audition.Text="正在加载音效"
            Run.Heartbeat:Wait()
        end
        if not audition.Visible then
            audition.Text="试听战斗音效"
            busy=false
            return
        end
        audition.Text="重击爆浆 · "..audio.source("hit")
        local start=os.clock()
        local layers=audio.layers({kind="hit",id=1},3,false)
        audio.peaImpact(scene,"Pea",start,1,false)
        audio.play(scene,"peaTick",start,.78,1.21,"bank")
        while audition.Visible and os.clock()-start<.84 do
            Run.RenderStepped:Wait()
            local now=os.clock()
            audio.drawLayers(scene,layers,now,now-start)
        end
        for i,id in ipairs(order) do
            if not audition.Visible then break end
            local source=audio.source(id)
            audition.Text=titles[i].." · "..source
            audition.TextColor3=(source=="缺失" or source=="兼容") and Color3.fromRGB(255,143,117) or gold
            local brush=id:sub(1,5)=="brush"
            local element=i>=4 and i<=7
            local cue=audio.play(scene,id,os.clock(),element and .96 or brush and .64 or 1,1)
            task.wait((element or id=="roll" or id=="droneIce" or id=="droneBlast") and cue and cue.TimeLength+.25 or brush and .46 or .75)
        end
        audition.Text="试听战斗音效"
        audition.TextColor3=gold
        busy=false
    end)
end
local cancel = label(gui,scale(.25,.07),scale(.38,.17),true)
cancel.Text = "取消报名"
cancel.Visible = false
cancel.Activated:Connect(function() emit("leave") end)
local trail = label(gui,scale(.32,.058),scale(.02,.9))
trail.BackgroundTransparency = .17
trail.Visible = false
local trailNames = {"风车","莲池","果园","营地","温室"}
local directions = {["风车"]="西北",["莲池"]="北侧木桥",["果园"]="东北",["营地"]="西南",["温室"]="东南"}
local previousCount = 0
-- Disable the mobile thumbstick during a match so it cannot capture the aim gesture.
local controls
local bag=require(Storage:WaitForChild("PlantBag")).attach(gui,emit,function(open)
    if open then displayMenu.close() end
    if controls then
        if open or root.Visible then controls:Disable() else controls:Enable() end
    end
end)
task.spawn(function()
    local scripts=Players.LocalPlayer:WaitForChild("PlayerScripts")
    local module=scripts:WaitForChild("PlayerModule",10)
    if not module then return end
    local ok,controller=pcall(function() return require(module):GetControls() end)
    if ok and controller then
        controls=controller
        if root.Visible or bag.isOpen() then controls:Disable() end
    end
end)
-- Both health displays use the same frame as the visible impact. The
-- authoritative packet is kept intact, including the final result.
local function refreshHealth(v)
    local fight=v.phase=="fight" or v.phase=="result"
    local waiting=false
    for i,bar in ipairs(life) do
        bar.plaque.Visible=fight
        if fight then
            local b=v.balls[i]
            local plant=Rules.plants[b.kind]
            local hp=View.health(i) or b.hp
            if hp~=b.hp then waiting=true end
            local maxHP=b.maxHP or plant.life
            local fraction=hp/maxHP
            local reset=bar.generation~=v.generation or not bar.fraction
            local chilled=View.chilled(i)
            local stunned=View.stunned(i)
            local sealed=b.sealUntil~=nil
            local pressure=b.drillHeld and (" · 禁攻 %.1fs"):format(Rules.spiralSeconds(b.drillHeld,v.time))
                or b.drawIn and " · 吸向中场" or b.drillSlow and " · 重炮减速" or ""
            if b.sunRings then pressure=pressure..(b.kind=="Frost" and " · 真身显形" or (" · 禁环 %d"):format(b.sunRings)) end
            if b.fireRate then pressure=pressure.." · 攻速降低" end
            if b.frost then pressure=pressure..(b.frost==0 and " · 挂霜" or " · 失温 "..b.frost.."层") end
            if reset or pressure~=bar.pressure or sealed~=bar.sealed or chilled~=bar.chilled or stunned~=bar.stunned or b.inJuice~=bar.inJuice then
                bar.pressure=pressure
                bar.sealed=sealed
                bar.inJuice=b.inJuice
                bar.stunned=stunned
                bar.chilled=chilled
                bar.title.Text=(v.seat==i and "我方 · " or "对方 · ")..plant.name..(v.looks and v.looks[i].tier>1 and ' · '..v.looks[i].tier..'阶' or '')..(sealed and " · 绝对冰封" or stunned and " · 麻痹" or chilled and " · 寒冰" or "")..(b.inJuice and " · 汁液减速" or "")
                bar.title.Text=bar.title.Text..(b.broughtBean==false and (b.kind=="Frost" and " · 无豆强化" or " · 无豆") or "")..pressure
                bar.title.TextColor3=b.frost and Color3.fromRGB(159,238,255) or pressure~="" and Color3.fromRGB(255,195,112) or sealed and Color3.fromRGB(176,246,255) or stunned and Color3.fromRGB(220,174,255) or chilled and Color3.fromRGB(126,227,255) or bar.tint
            end
            if reset or fraction~=bar.fraction then
                -- Flash the local plaque on the same frame as visible HP loss.
                -- A rapid series only starts the first fade.
                if reset then
                    if bar.flash then bar.flash:Cancel() bar.flash=nil end
                    bar.plaque.BackgroundColor3=ink
                    bar.lastImpactAt=nil
                elseif i==v.seat and fraction<bar.fraction and Display.beginHit(bar,os.clock()) and Display.peak>0 then
                    if bar.flash then bar.flash:Cancel() end
                    bar.plaque.BackgroundColor3=ink:Lerp(Color3.fromRGB(127,63,53),math.min(1,.84*Display.peak))
                    bar.flash=tweens:Create(bar.plaque,TweenInfo.new(.19,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundColor3=ink})
                    bar.flash:Play()
                end
                Hud.portrait(bar,b.kind,fraction)
                bar.hp.Text=Rules.points(hp).." / "..maxHP
                bar.fill.Size=scale(fraction,1)
                if bar.tween then bar.tween:Cancel() end
                if reset or fraction>=bar.fraction then
                    bar.loss.Size=bar.fill.Size
                else
                    bar.tween=tweens:Create(bar.loss,TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,false,.11),{Size=bar.fill.Size})
                    bar.tween:Play()
                end
                bar.fraction,bar.generation=fraction,v.generation
            end
        else
            bar.fraction=nil
        end
    end
    if v.phase=="result" and v.showAt then
        local duration=Timing.finish(v.balls[v.result].kind,v.looks and v.looks[v.result])
        if workspace:GetServerTimeNow()<v.showAt+duration then return true end
    end
    return waiting
end
local waitingForHit=false
Run:BindToRenderStep("GardenReadout",Enum.RenderPriority.Camera.Value+2,function()
    league.tick(actions.Visible and not waitingForHit)
    local own=state.phase=="fight" and state.balls[state.seat]
    if own and own.kind~="Nut" and Input.MouseEnabled and not touch and not displayMenu.backdrop.Visible
        and not own.stunUntil and not own.drillHeld and (mouseDown or own.manual) then
        local t=state.time+math.min(.10,os.clock()-sampledAt)
        local interval=Rules.plants[own.kind].interval/(own.iceUntil and Rules.double.attackRate or 1)
        local progress=1-math.max(0,own.nextShot-t)/interval
        if own.fireSince then progress=math.min(1,(t-own.fireSince)/Rules.firePea.hold[3]) end
        shootDial(Input:GetMouseLocation(),progress,os.clock()-lastPress<.085)
    else
        shootDial(nil)
    end
    local r=View.reward()
    reward.Visible=r~=nil
    if r then
        reward.Position=scale(state.seat==1 and .555 or .155,.098)
        reward.Text=r.text
        reward.TextColor3=r.accent and gold or Color3.fromRGB(224,255,163)
        reward.TextTransparency=math.clamp((os.clock()-r.at-.48)/.18,0,1)
    end
    squadReadout(View.squadAge(),r,os.clock(),Display)
    if waitingForHit then
        waitingForHit=refreshHealth(state)
        if not waitingForHit and state.phase=="result" then
            note.Visible,actions.Visible=true,true
        end
    end
end)
local function redraw(v)
    if v.phase=="bag" then league.outfits(v.owned) bag.receive(v) return end
    if v.phase=="observe" then View.observe(v) return end
    if state.phase~=v.phase or state.generation~=v.generation then
        displayMenu.close()
        cancelInput()
        lastSent,pendingAngle,waitingForHit=nil,nil,false
        stock,refillAt,lastPress=nil,-1,-1
        actions.Visible=true
    end
    sampledAt=os.clock()
    View.display(v)
    if v.phase=="fight" and Rules.swapAimLeft(v.balls[v.seat],v.time)>0 then
        -- A held pointer must be resent even if it returns to the exact
        -- bearing it had before the teleport.
        lastSent,lastAim=nil,0
    end
    league.sync(v)
    if bowlHold then
        local b=v.balls[v.seat]
        if b.drillHeld or b.stunUntil or b.rollUntil or b.hp<=0 or b.charges<=0 then finishBowl(true) end
    end
    if turnHold and not canSteer(v) then finishTurn(true) end
    displayBurst(v)
    local arriving = state.phase ~= "garden" and v.phase == "garden"
    trail.Visible = v.phase == "garden"
    if trail.Visible then
        local found = v.stamps or {}
        local nextStop
        for _,name in ipairs(trailNames) do
            if not table.find(found,name) then nextStop = name break end
        end
        trail.Text = nextStop and ("花印 "..#found.."/5 · "..directions[nextStop].." · "..nextStop) or "✿ 5/5 · 花园探险完成！"
        if #found > previousCount then
            local chime = Instance.new("Sound")
            chime.SoundId = "rbxasset://sounds/volume_slider.ogg"
            chime.Volume = .35
            chime.PlaybackSpeed = 1 + .1*#found
            chime.Parent = gui
            chime:Play()
            game:GetService("Debris"):AddItem(chime,3)
        end
        previousCount = #found
    end
    state = v
    local inGarden = v.phase == "house" or v.phase == "garden" or v.phase == "waiting"
    if controls and root.Visible==inGarden then
        if inGarden then controls:Enable() else controls:Disable() end
    end
    root.Visible = not inGarden
    displayMenu.layout(not inGarden)
    bag.sync(v,inGarden)
    if v.phase=="choose" then
        status.Position,status.Size=scale(.31,.015),scale(.532,.073)
    elseif not inGarden then
        status.Position,status.Size=scale(.18,.015),scale(.64,.073)
    end
    if audition then audition.Visible=inGarden end
    gardenHint.Visible = inGarden
    cancel.Visible = v.phase == "waiting"
    if inGarden then
        uiKey = ""
        pendingAngle = nil
        if v.phase == "house" then gardenHint.Text = "沿红毯出门去草坪  ·  转身看泳池和商店车"
        elseif v.phase == "waiting" then gardenHint.Text = "已报名 · 等待另一名玩家"
        elseif v.full then gardenHint.Text = "这块场地已有人，请选择其他墓碑"
        elseif arriving then gardenHint.Text = "沿斑马线过街报名  ·  踩箭头快速换场  ·  西侧红瓦屋回家"
        else gardenHint.Visible = false end
        -- Once oriented, keep the landmark visible. Waiting and indoor prompts persist.
        if v.phase == "garden" and gardenHint.Visible then
            task.delay(5,function()
                if state == v then gardenHint.Visible = false end
            end)
        end
        return
    end
    local fight = v.phase == "fight" or v.phase == "result"
    quit.Visible = v.phase ~= "result"
    quit.Text = v.practice and "退出练习" or "退出对战"
    status.Visible=not fight
    clockPanel.Visible=fight
    if fight then
        local seconds=math.ceil(math.max(0,Rules.limit-v.time))
        clockPanel.Text=string.format("%d:%02d",math.floor(seconds/60),seconds%60)
        clockPanel.TextColor3=seconds<=10 and Color3.fromRGB(255,153,102) or gold
    end
    waitingForHit=refreshHealth(v)
    if v.phase=="result" then
        actions.Visible, note.Visible=not waitingForHit,not waitingForHit
    end
    local key = tostring(v.generation)..v.phase..tostring(v.locked)..(v.season and v.season.stage or "")
    if key == uiKey then return end
    uiKey = key
    for _,el in ipairs(actions:GetChildren()) do
        if el:IsA("TextButton") then el:Destroy() end
    end
    local selecting = v.phase=="choose" and not v.locked
    actions.Position = selecting and scale(.07,.647) or scale(.07,.883)
    actions.Size = selecting and scale(.86,.308) or scale(.86,.093)
    local fighting=v.phase=="fight"
    note.Size=scale(fighting and .506 or .64,fighting and .05 or .06)
    note.Position=scale(fighting and .247 or .18,fighting and .855 or .804)
    note.Visible = v.phase~="result" or not waitingForHit
    note.Text = ""
    local side = v.practice and "人机对战 · 青方" or (v.seat == 1 and "青方" or "橙方")
    if v.phase == "waiting" or v.phase == "queue" then
        status.Text = v.phase == "queue" and "等待空余席位" or "等待另一名玩家"
    elseif v.phase == "choose" then
        pendingAngle = nil
        if v.season then
            status.Text=side.."   ·   "..(v.season.stage=="team" and "种子手册" or "阳光对战")
            note.Visible,actions.Visible=false,false
            return
        end
        status.Text = side.." · 选择本局植物"
        if not v.locked then
            note.Visible = false
            for _,id in ipairs({"Pea","Nut","Double","Melon"}) do
                plantCard(id)
            end
        else note.Text = "已锁定，等待对手" end
    elseif v.phase == "intro" then
        status.Text = Rules.plants[v.choices[1]].name.."  对阵  "..Rules.plants[v.choices[2]].name
        note.Visible=v.locked
        if v.canSkip then
            if v.locked then note.Text="等待对手跳过入场"
            else button("跳过入场",function() emit("skip") end) end
        end
    elseif v.phase == "launch" then
        status.Text = Rules.plants[v.choices[1]].name.."  对阵  "..Rules.plants[v.choices[2]].name
        if v.locked then note.Text="方向和能量豆已锁定，等待同时开球"
        else launchButtons(v) end
    elseif v.phase == "fight" then
        if v.balls[v.seat].kind=="Nut" then note.Visible=false end
        local mine=v.balls[v.seat]
        note.Text = side..(mine.kind=="FirePea" and (" · 长按蓄力，松开发射"..(mine.broughtBean~=false and (keys and " · E 烈阳禁环" or " · 点烈阳禁环") or " · 未带豆"))
            or mine.broughtBean==false and (mine.kind=="Frost" and " · 无豆强化 · 冰锥命中召唤分身 · 可与最远分身换位" or " · 未携带能量豆 · 本局无法开大")
            or v.balls[v.seat].kind=="Torch" and (keys and " · E 炎龙逐珠，WASD 转向触龙回血充能" or " · 点炎龙逐珠，转向触龙回血充能")
            or Rules.plants[v.balls[v.seat].kind].custom and (" · "..Rules.plants[v.balls[v.seat].kind].info)
            or v.balls[v.seat].kind=="Double" and (keys and " · E 开启浮游炮，Z 飞行，X 冰冻，C 高爆" or " · 点浮游炮，选择飞行、冰冻或高爆，命中后自动空袭")
            or v.balls[v.seat].manual and (keys and " · 按住左键连发，松开留弹 · R 切换自动" or " · 按住连发，松开留弹")
            or v.balls[v.seat].kind=="Melon" and (keys and " · 三轮瓜片后投大瓜，按 E 释放爆裂瓜雨" or " · 三轮瓜片后投大瓜，点爆裂瓜雨发动空袭")
            or " · 按住瞄准落点，松手保持方向，自动发射")
        local generation=v.generation
        task.delay(4,function()
            if state.phase=="fight" and state.generation==generation then note.Visible=false end
        end)
    elseif v.phase == "result" then
        local result = (v.result=="simultaneous" and "平局 · 同时倒下")
            or (v.result=="draw" and "平局")
            or (v.result==v.seat and "本局获胜" or "本局落败")
        note.Text = result..(v.timeout and " · 时间到，按剩余生命比例判定" or "")
        if v.earned then
            local e=v.earned
            note.Text=note.Text.." · "..Rules.plants[e.id].name.." +"..e.xp.." 经验"..(e.up and " · 升至 "..e.rank.." 阶" or "")
        end
        if v.locked then note.Text=note.Text.." · 等待对手再战" end
        local nextLabel=v.season and (v.season.champion and "重新开赛" or v.season.tie and "免费重赛" or v.season.won and "进入下一轮" or "下一局") or "再来一局"
        if not v.locked then button(nextLabel,function() emit("again") end) end
        button("返回庭院",function() emit("leave") end)
    end
end
local function target(pos,edge)
    if state.locked or (state.phase~="fight" and state.phase~="launch") then return end
    local angle=View.aim(pos,true,nil,mouseDown or edge=="up")
    if state.phase=="launch" then
        if angle then pendingAngle=angle end
        return
    end
    if edge=="down" then
        lastPress=os.clock()
        local spot=View.melonSpot()
        if spot then sendSpot(spot,true) else trigger(true) end
    end
end
local function nutAction(action)
    if state.phase~="fight" then return end
    local b=state.balls[state.seat]
    if b.kind~="Nut" or b.hp<=0 then return end
    if action=="aegis" then
        if Rules.canAegis(b) then emit("special",0) end
        return
    end
    if action=="flip" then
        local angle=View.flip()
        if angle then
            emit("aim",angle)
            lastSent=nil -- the heartbeat retries if a drag was sent in this same tick
        end
    end
end
flip.Activated:Connect(function() nutAction("flip") end)
aegisPanel.key.Activated:Connect(function() nutAction("aegis") end)
bowl.InputBegan:Connect(function(event)
    if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
        startBowl(event)
    end
end)
steer.InputBegan:Connect(function(event)
    if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
        startTurn(event)
    end
end)
local function beginInput(event,used)
    if bag and bag.input(event,used) then return end
    if displayMenu.backdrop.Visible then
        if event.KeyCode==Enum.KeyCode.Escape then displayMenu.close() end
        return
    end
    if event.KeyCode==Enum.KeyCode.Escape or event.UserInputType==Enum.UserInputType.MouseButton2 then
        finishBowl(true)
        finishTurn(true)
        return
    end
    if used then return end
    if state.phase=="fight" and state.balls[state.seat].drones and droneKeys[event.KeyCode] then
        if not Input:GetFocusedTextBox() then droneInput(droneKeys[event.KeyCode]) end
        return
    end
    if event.KeyCode==Enum.KeyCode.R and not Input:GetFocusedTextBox() then toggleMode() return end
    if turnAxes[event.KeyCode] then startKeyTurn(event.KeyCode) return end
    if event.KeyCode==Enum.KeyCode.Q then
        if Input:GetFocusedTextBox() then return end
        if swap.Visible then swapInput() else nutAction("flip") end
        return
    end
    if event.KeyCode==Enum.KeyCode.F and not Input:GetFocusedTextBox() then nutAction("aegis") return end
    if event.KeyCode==Enum.KeyCode.E then
        if not Input:GetFocusedTextBox() and not specialInput() then startBowl(event) end
        return
    end
    if turnHold and turnHold.input==event then return end
    if bowlHold and bowlHold.key and event.UserInputType==Enum.UserInputType.MouseButton1 then
        bowlHold.dragging=true
        View.bowlTarget(Input:GetMouseLocation())
        return
    end
    if bowlHold and bowlHold.input==event then return end
    if swap.Visible and state.phase=="fight" then
        local tap=event.UserInputType==Enum.UserInputType.Touch
        if (tap or event.UserInputType==Enum.UserInputType.MouseButton1)
            and View.mirrorAt(tap and event.Position or Input:GetMouseLocation(),tap) then
            swapInput()
            return
        end
    end
    if state.locked or touch or mouseDown or (state.phase~="launch" and state.phase~="fight") then return end
    if event.UserInputType==Enum.UserInputType.Touch and not touch then
        touch=event
        target(event.Position,"down")
    elseif event.UserInputType==Enum.UserInputType.MouseButton1 then
        mouseDown=true
        target(Input:GetMouseLocation(),"down")
    end
end
Input.InputBegan:Connect(beginInput)
local function moveAim(event)
    local mouse=event.UserInputType==Enum.UserInputType.MouseMovement
    if turnHold and turnHold.input and (event==turnHold.input or
        (mouse and turnHold.input.UserInputType==Enum.UserInputType.MouseButton1)) then
        local delta=event.Position-turnHold.origin
        View.turnStick(delta.X,delta.Y)
        return
    end
    local hold=bowlHold
    if hold and not hold.key and (event==hold.input or (mouse and hold.input.UserInputType==Enum.UserInputType.MouseButton1)) then
        -- A finger starts on the button, so use its drag vector rather than its screen position.
        local delta=event.Position-hold.origin
        View.stick(delta.X,delta.Y)
    elseif event==touch then target(event.Position)
    elseif mouse and hold and hold.dragging then
        View.bowlTarget(Input:GetMouseLocation())
    elseif mouse and mouseDown then
        target(Input:GetMouseLocation())
    end
end
Input.InputChanged:Connect(moveAim)
local function endInput(event)
    local left=event.UserInputType==Enum.UserInputType.MouseButton1
    local cancel=event.UserInputState==Enum.UserInputState.Cancel
    local drag=turnHold and turnHold.input
    if (turnHold and turnHold.code and event.KeyCode==turnHold.code)
        or (drag and (event==drag or (left and drag.UserInputType==Enum.UserInputType.MouseButton1))) then
        finishTurn(cancel)
        return
    end
    local hold=bowlHold
    if left and hold and hold.key then hold.dragging=false end
    if hold and (event==hold.input or (hold.key and event.KeyCode==Enum.KeyCode.E)
        or (left and hold.input.UserInputType==Enum.UserInputType.MouseButton1)) then
        finishBowl(event.UserInputState==Enum.UserInputState.Cancel)
    end
    if event==touch or (mouseDown and left) then
        if not cancel then target(left and Input:GetMouseLocation() or event.Position,"up") end
        release(cancel)
    end
end
Input.InputEnded:Connect(endInput)
Input.WindowFocusReleased:Connect(cancelInput)
game:GetService("GuiService").MenuOpened:Connect(function()
    displayMenu.close()
    cancelInput()
end)
Run.Heartbeat:Connect(function()
    if state.locked then return end
    local angle=View.direction()
    if state.phase=="launch" then
        if angle then pendingAngle=angle end
    elseif state.phase=="fight" and Rules.plants[state.balls[state.seat].kind].ground then
        local spot=View.melonSpot()
        if spot and spot~=lastSent and os.clock()-lastAim>=1/30 then
            sendSpot(spot,true)
        end
    elseif state.phase=="fight" and angle and angle~=lastSent and os.clock()-lastAim>=1/30 then
        emit("aim",angle)
        lastAim,lastSent=os.clock(),angle
    end
end)
channel.OnClientEvent:Connect(redraw)
emit("sync")

-- One local sign above the nearby court. Native prompts take over at the fork.
local garden = workspace:WaitForChild("Garden")
local stones = {}
local function trackStone(part)
    if part.Name == "JoinTombstone" then stones[part] = true end
end
garden.ChildAdded:Connect(trackStone)
garden.ChildRemoved:Connect(function(part) stones[part] = nil end)
for _,part in ipairs(garden:GetChildren()) do trackStone(part) end

local hint = Instance.new("BillboardGui")
hint.Name = "CourtHint"
hint.ResetOnSpawn = false
hint.Size = UDim2.fromOffset(120,44)
hint.StudsOffsetWorldSpace = Vector3.new(0,4.35,0)
hint.AlwaysOnTop = true
hint.Enabled = false
hint.Parent = Players.LocalPlayer.PlayerGui
local pointer = panel("Frame",hint,UDim2.fromOffset(13,13),UDim2.fromOffset(54,26),gold)
pointer.Rotation = 45
local badge = panel("Frame",hint,UDim2.fromOffset(116,32),UDim2.fromOffset(2,2),gold)
round(badge,UDim.new(0,10))
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(42,48,53)
outline.Thickness = 2
outline.Parent = badge
local title = label(badge,scale(.93,.72),scale(.035,.14))
title.Font = Enum.Font.GothamBold
title.TextColor3 = Color3.fromRGB(37,40,57)

local function updateHint()
    local character = Players.LocalPlayer.Character
    local origin = character and character:FindFirstChild("HumanoidRootPart")
    if state.phase == "garden" and origin then
        for stone in pairs(stones) do
            local distance = (stone.Position-origin.Position).Magnitude
            if distance <= 34 then
                local duo = stone:FindFirstChild("DuelJoin")
                local solo = stone:FindFirstChild("PracticeJoin")
                if duo and solo and (not duo.Enabled or distance > duo.MaxActivationDistance) then
                    local text, tint = "对战报名", Color3.fromRGB(255,223,111)
                    if not duo.Enabled then
                        text, tint = "对战中", Color3.fromRGB(211,211,224)
                    elseif not solo.Enabled then
                        text, tint = "还差 1 人", Color3.fromRGB(255,183,87)
                    end
                    title.Text, badge.BackgroundColor3, pointer.BackgroundColor3 = text, tint, tint
                    hint.Adornee = stone
                    hint.Enabled = true
                    return
                end
                break
            end
        end
    end
    hint.Enabled = false
    hint.Adornee = nil
end

local lastCheck = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
    lastCheck = lastCheck + dt
    if lastCheck >= .1 then
        lastCheck = 0
        updateHint()
    end
end)
