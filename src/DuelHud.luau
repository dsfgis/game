-- Vector ornaments for the in-match controls. Everything is non-interactive.
-- Parents own the input and visibility, including when switching back to selection.
local Hud={}
local rgb,scale=Color3.fromRGB,UDim2.fromScale
local ink,cream,gold=rgb(22,49,42),rgb(255,241,198),rgb(244,193,100)
local fern,lime,mint=rgb(52,135,73),rgb(170,218,74),rgb(126,230,192)
local melon,shadow,muted=rgb(247,89,94),rgb(13,37,34),rgb(68,98,88)
local function spot(parent,name,x,y,w,h,tint,angle)
    local p=Instance.new("Frame")
    p.Name,p.Active,p.BorderSizePixel=name,false,0
    p.AnchorPoint=Vector2.new(.5,.5)
    p.Position,p.Size=scale(x,y),scale(w,h)
    p.Rotation=angle or 0
    p.BackgroundColor3=tint or ink
    if not tint then p.BackgroundTransparency=1 end
    p.ZIndex=parent.ZIndex+1
    p.Parent=parent
    if tint then
        local edge=Instance.new("UICorner")
        edge.CornerRadius=UDim.new(.5,0)
        edge.Parent=p
    end
    return p
end
local function disc(parent,name,x,y,w,h,tint)
    local p=spot(parent,name,x,y,w,h,tint)
    Instance.new("UIAspectRatioConstraint",p).AspectRatio=1
    return p
end
local function light(o,hi,lo)
    local g=Instance.new("UIGradient")
    g.Rotation=90
    g.Color=ColorSequence.new(hi,lo)
    g.Parent=o
end
local function leaf(parent,x,y,size,tint,tilt)
    local p=spot(parent,"Leaf",x,y,size,.49*size,tint,tilt)
    spot(p,"Vein",.48,.47,.68,.13,cream).BackgroundTransparency=.48
end
local function eye(parent,x,y,size)
    local pupil=spot(parent,"Eye",x,y,size,.15,ink)
    spot(pupil,"Catchlight",.36,.28,.36,.29,cream)
end
-- Portraits are deliberately built from a few simple shapes. They never clone
-- the character rig, render a second camera or depend on downloadable images.
local function portrait(slot,id)
    local head=spot(slot,"Portrait",.5,.5,1,1,nil)
    if id=="Nut" then
        local shell=spot(head,"Shell",.5,.5,.71,.87,rgb(235,160,82),-6)
        light(shell,cream,rgb(201,154,123))
        spot(head,"Fold",.32,.33,.045,.26,rgb(165,88,46),26)
        for _,x in ipairs({.41,.66}) do
            spot(head,"White",x,.49,.215,.27,cream)
            eye(head,x+.035,.49,.09)
        end
        spot(head,"Smile",.54,.709,.16,.053,ink,-4)
    elseif id=="Melon" then
        leaf(head,.39,.82,.59,fern,-22)
        leaf(head,.65,.82,.48,lime,16)
        spot(head,"Peel",.5,.49,.87,.66,lime)
        for i=-1,1 do spot(head,"Band",.5,.32+i*.077,.52-.15*math.abs(i),.045,fern,-6) end
        eye(head,.34,.56,.104)
        eye(head,.66,.56,.104)
        spot(head,"Smile",.50,.65,.104,.046,ink)
    else
        local double=id=="Double"
        leaf(head,.207,.26,.36,fern,32)
        if double then
            leaf(head,.29,.168,.35,lime,52)
            leaf(head,.18,.41,.32,mint,12)
        end
        leaf(head,.47,.83,.51,fern,14)
        spot(head,"Pod",.45,.49,.67,.62,double and rgb(116,198,70) or lime)
        spot(head,"Nozzle",.734,.53,.36,.31,lime,-7)
        spot(head,"Lip",.81,.495,.218,.42,lime,-7)
        spot(head,"Mouth",.85,.49,.135,.304,ink,-7)
        eye(head,.45,.466,.114)
        if double then spot(head,"Brow",.437,.331,.209,.068,ink,19) end
        spot(head,"Cheek",.358,.619,.125,.059,rgb(251,166,86))
    end
    return head
end

function Hud.healthBar(bar)
    local plaque=bar.plaque
    local badge=disc(plaque,"GardenBadge",.103,.49,.174,.93,bar.tint)
    bar.icon=disc(badge,"PortraitWell",.5,.5,.9,.9,shadow)
    bar.title.Position,bar.title.Size=scale(.201,.031),scale(.467,.52)
    bar.hp.Position,bar.hp.Size=scale(.67,.061),scale(.30,.455)
    local track=bar.fill.Parent
    track.Position,track.Size=scale(.199,.61),scale(.766,.24)
    light(bar.fill,rgb(255,255,227),rgb(171,191,181))
    spot(bar.fill,"JuicyShine",.5,.22,.943,.15,cream).BackgroundTransparency=.50
end
function Hud.portrait(bar,id,fraction)
    if bar.kind~=id then
        if bar.face then bar.face:Destroy() end
        bar.kind=id
        if id~="Pea" and id~="Double" and id~="Nut" and id~="Melon" then
            bar.face=require(game:GetService("ReplicatedStorage"):WaitForChild("GardenUI")).portrait(bar.icon,id)
        else bar.face=portrait(bar.icon,id) end
        bar.critical=nil
    end
    local critical=fraction<=.25
    if bar.critical~=critical then
        bar.critical=critical
        bar.face.Rotation=critical and -14 or 0
        bar.icon.Parent.BackgroundColor3=critical and rgb(255,117,80) or bar.tint
        bar.icon.BackgroundColor3=critical and rgb(106,45,43) or shadow
        bar.fill.BackgroundColor3=critical and rgb(252,128,77) or bar.tint
    end
end
function Hud.clock(timer)
    for _,s in ipairs({-1,1}) do
        local wing=disc(timer,"ClockSprig",.5+s*.44,.88,.28,.32)
        leaf(wing,.5,.43,.93,s==1 and fern or lime,-34*s)
        spot(wing,"Brass",.5-.28*s,.6,.34,.34,gold)
    end
    spot(timer,"Crown",.5,0,.23,.078,gold)
end

function Hud.skill(button,title,sub,kind,tint)
    title.Position,title.Size=scale(.29,.086),scale(.68,.39)
    sub.Position,sub.Size=scale(.281,.515),scale(.70,.275)
    local icon=disc(button,"SkillDial",.154,.464,.248,.816,shadow)
    local marks={}
    for i=1,12 do
        local a=(i-1)*math.pi/6
        marks[i]=spot(icon,"Tick",.5+.455*math.sin(a),.5-.455*math.cos(a),.153,.064,tint,30*(i-1))
    end
    if kind=="PeaSquad" then
        spot(icon,"SeedLeaf",.35,.65,.35,.17,mint,28)
        spot(icon,"SeedLeaf",.65,.65,.35,.17,mint,-28)
        spot(icon,"Pea",.5,.405,.40,.40,rgb(154,222,63))
        spot(icon,"PeaHeart",.50,.407,.27,.27,gold)
        spot(icon,"PeaGlint",.446,.346,.11,.11,cream)
    elseif kind=="Aegis" then
        spot(icon,"Shell",.5,.51,.286,.327,gold,-16)
        for j,color in ipairs({rgb(199,141,255),rgb(255,129,70),rgb(103,225,255)}) do
            local a=(j-1)*math.pi*2/3
            local x,y=.5+.274*math.sin(a),.5-.274*math.cos(a)
            spot(icon,"Satellite",x,y,.216,.216,color)
            spot(icon,"Glint",x-.027,y-.025,.086,.086,cream)
        end
    elseif kind=="Spiral" then
        spot(icon,"Coconut",.5,.5,.47,.47,rgb(142,73,35))
        for j=1,5 do
            local a=j*2*math.pi/5
            spot(icon,"Rind",.5+.219*math.cos(a),.5+.219*math.sin(a),.277,.10,tint,math.deg(a)+58)
        end
        spot(icon,"Milk",.5,.5,.221,.221,cream)
        spot(icon,"Pit",.5,.5,.094,.094,rgb(116,50,21))
    elseif kind=="EmberSerpent" then
        for j=0,8 do
            local a=-.9+.54*j
            local w=.058+.016*j
            spot(icon,"Spine",.49-.265*math.sin(a),.51+.268*math.cos(a),w,w,j%2==0 and tint or gold)
        end
        spot(icon,"Horn",.532,.222,.21,.058,cream,36)
        spot(icon,"Eye",.598,.27,.065,.065,shadow)
        spot(icon,"Pearl",.59,.543,.227,.227,rgb(255,87,27))
        spot(icon,"Fire",.574,.512,.121,.121,cream)
    elseif kind=="MelonRain" then
        for j=-1,1 do
            spot(icon,"Tail",.59+j*.078,.35+j*.076,.38-.09*math.abs(j),.055,j==0 and gold or mint,-53)
        end
        spot(icon,"Rind",.429,.573,.47,.47,rgb(91,186,54))
        spot(icon,"Pith",.429,.573,.39,.39,cream)
        spot(icon,"Juice",.429,.573,.32,.32,melon)
        for j=-1,1 do spot(icon,"Pip",.429+j*.081,j==0 and .502 or .597,.039,.069,shadow,j*36) end
    elseif kind=="DroneDeploy" then
        for j,color in ipairs({mint,rgb(120,226,255),rgb(255,156,77)}) do
            local a=(j-1)*math.pi*2/3
            spot(icon,"Pod",.5+.195*math.sin(a),.5-.195*math.cos(a),.263,.263,color)
        end
        spot(icon,"Core",.5,.5,.155,.155,cream)
    elseif kind=="flight" then
        for _,y in ipairs({.34,.55}) do
            spot(icon,"Wing",.39,y,.32,.094,tint,-36)
            spot(icon,"Wing",.61,y,.32,.094,tint,36)
        end
    elseif kind=="ice" then
        for i=0,2 do spot(icon,"Crystal",.5,.5,.64,.071,tint,i*60) end
        spot(icon,"Frost",.5,.5,.205,.205,cream)
    elseif kind=="blast" then
        spot(icon,"Fuse",.617,.325,.28,.087,cream,-52)
        spot(icon,"Bomb",.473,.554,.46,.46,tint)
        spot(icon,"Glint",.414,.491,.117,.117,cream)
    elseif kind=="Turn" then
        for i=0,8 do
            local a=(i-2)*.5
            spot(icon,"Curve",.5+.231*math.sin(a),.5-.231*math.cos(a),.181,.099,mint,math.deg(a))
        end
        spot(icon,"Return",.43,.644,.26,.094,mint,-42)
        spot(icon,"Return",.43,.799,.26,.094,mint,41)
    else
        spot(icon,"Shell",.544,.48,.46,.58,gold,-16)
        spot(icon,"Seam",.515,.43,.062,.43,rgb(156,85,48),-16)
        if kind=="FlipShell" then
            spot(icon,"Arc",.274,.47,.075,.33,mint,6)
            spot(icon,"Tip",.312,.348,.195,.069,mint,35)
            spot(icon,"Tip",.23,.339,.168,.07,mint,-39)
        else
            for j=-1,1 do spot(icon,"Motion",.29,.51+j*.13,j==0 and .32 or .204,.057,cream,-7) end
        end
    end
    return function(fraction,accent)
        local n=math.floor(math.clamp(fraction,0,1)*12+.0001)
        for i,p in ipairs(marks) do p.BackgroundColor3=i<=n and (accent or tint) or muted end
    end
end

-- The one-shot skill occupies the existing hint strip between flip and roll.
function Hud.aegis(make,keys,C)
    local tint=rgb(196,172,255)
    local key,title,sub=make("Aegis",.343,tint)
    local dialFill=Hud.skill(key,title,sub,"Aegis",tint)
    key.Size,key.Position=scale(.314,.061),scale(.343,.846)
    local dial=key:FindFirstChild("SkillDial")
    dial.Position,dial.Size=scale(.073,.5),scale(.108,.92)
    title.Position,title.Size=scale(.132,.125),scale(.373,.74)
    sub.Position,sub.Size=scale(.522,.18),scale(.45,.62)
    local bar=spot(key,"CounterPower",.54,.91,.80,.052,tint)
    bar.AnchorPoint=Vector2.new(0,.5)
    bar.Position=scale(.142,.91)
    local cfg=C.nut.aegis
    local function update(b)
        key.Visible=b and b.kind=="Nut" or false
        if not key.Visible then return end
        local ready,g=C.canAegis(b),b.aegis
        local lock=b.drillHeld and "压制" or b.sealUntil and "冰封" or b.stunUntil and "麻痹"
        key.AutoButtonColor=ready
        title.TextColor3=ready and tint or g and cream or muted
        title.Text=g and "全场护体" or "三相护体"..(keys and not b.aegisUsed and "  F" or "")
        sub.Text=g and (lock and lock.." · 暂停攻击" or "反击 +"..C.points(g.bonus).." / "..cfg.cap)
            or b.aegisUsed and "本场已用" or lock and lock.."中" or "开启后持续至终场"
        sub.TextColor3=g and g.bonus>0 and gold or b.aegisUsed and not g and muted or mint
        dialFill((g or ready) and 1 or 0)
        bar.Visible=g~=nil and g.bonus>0
        if g then bar.Size=scale(.82*g.bonus/cfg.cap,.052) end
    end
    return {key=key,update=update}
end

-- The meter replaces the empty underline on the active button. No separate
-- floating window is needed to count armour, pearls or completed waves.
local function steps(button,count,tint)
    local chips={}
    for i=1,count do
        local bar=spot(button,"Phase"..i,.291+.675*(i-.5)/count,.88,.63/count,.048,muted)
        bar.Visible=false
        chips[i]=bar
    end
    return function(n,accent)
        for i,bar in ipairs(chips) do
            bar.Visible=n~=nil
            bar.BackgroundColor3=n and i<=n and (n==count and cream or accent or tint) or muted
        end
    end
end

function Hud.spiral(factory,keys,rules)
    local tint=rgb(255,197,111)
    local button,title,hint=factory("Spiral",.023,tint)
    local dial=Hud.skill(button,title,hint,"Spiral",tint)
    local cfg=rules.spiral
    local armour=steps(button,cfg.cap,tint)
    return {button=button,update=function(b,t)
        button.Visible=b and b.kind=="Husk" or false
        if not button.Visible then return end
        local d,ready=b.drill,rules.canSpiral(b)
        armour(d and d.phase=="push" and d.n or nil)
        button.AutoButtonColor=not not ready
        title.Text="螺旋破城炮"..(keys and not b.drillUsed and "  E" or "")
        title.TextColor3=(ready or d) and tint or rgb(166,179,168)
        local f=ready and 1 or 0
        if b.drillHeld then hint.Text="压制中 · 无法开火"
        elseif not d then
            hint.Text=b.drillUsed and "本场已用" or ready and "就绪 · 每场一次" or "受控中"
        elseif d.phase=="charge" then
            f=math.clamp(1-(b.wind-t)/cfg.charge,0,1)
            hint.Text=b.lockAim and "方向锁定" or d.origin and "吸向中场 · 可转向" or "蓄力 · 可调整方向"
        elseif d.phase=="flight" then hint.Text="重炮出膛" f=1
        else
            f=d.n/cfg.cap
            hint.Text=d.n==cfg.cap and "满层 · 钻头成形" or string.format("吸壳 %d/%d  ·  +%d",d.n,cfg.cap,d.n*cfg.bonus)
        end
        dial(f)
    end}
end
function Hud.serpent(factory,keys,rules)
    local tint=rgb(255,158,66)
    local button,title,hint=factory("EmberSerpent",.023,tint)
    local dial=Hud.skill(button,title,hint,"EmberSerpent",tint)
    local cfg=rules.serpent
    local pearls=steps(button,cfg.total,tint)
    local lastBlue
    local function update(b,t,look)
        button.Visible=b and b.kind=="Torch" or false
        if not button.Visible then return end
        local d=b.serpent
        local blue=look and look.tier==5 and look.effects==true or false
        local color=blue and rgb(93,207,255) or tint
        if lastBlue~=blue then
            lastBlue=blue
            local border=button:FindFirstChildOfClass("UIStroke")
            if border then border.Color=color end
            for _,p in ipairs(button.SkillDial:GetChildren()) do
                if p.Name=="Spine" then
                    if not p:GetAttribute("Default") then p:SetAttribute("Default",p.BackgroundColor3) end
                    local c=p:GetAttribute("Default")
                    p.BackgroundColor3=blue and (c==gold and rgb(52,128,253) or color) or c
                elseif p.Name=="Pearl" then p.BackgroundColor3=blue and rgb(28,141,255) or rgb(255,87,27)
                elseif p.Name=="Fire" then p.BackgroundColor3=blue and rgb(188,245,255) or cream end
            end
        end
        pearls(d and d.level,color)
        local ready=rules.canSerpent(b)
        button.AutoButtonColor=ready
        hint.TextColor3=cream
        if d then
            local left=math.max(0,cfg.duration+d.at-t)
            local air=d.phase=="rise" or d.phase=="dive"
            local stage=air and "焚天龙陨" or d.phase=="hunt" and (blue and "苍焰追击" or "赤金追击") or string.format("吞珠 %d/%d",d.level,cfg.total)
            title.Text=string.format("%s · %.1fs",stage,left)
            title.TextColor3=d.level==cfg.total and (blue and rgb(181,243,255) or gold) or color
            local remaining=cfg.gifts-d.gifts
            if air then
                hint.Text=string.format("%d 级 · %s",d.level,d.phase=="rise" and "盘旋蓄力" or "落点锁定")
            elseif d.giftAt and t-d.giftAt<.8 then
                hint.Text=string.format("生命 +%s  能量 +%d%%",rules.points(d.heal),d.energy)
                hint.TextColor3=mint
            elseif remaining==0 then hint.Text="回复已用完"
            elseif d.available then
                hint.Text=string.format("触龙回复 · 余 %d 次",remaining)
                hint.TextColor3=mint
            elseif t<d.ready then hint.Text=string.format("回复 %.1fs · 余 %d 次",d.ready-t,remaining)
            else hint.Text="离开龙身再触碰" end
            dial(left/cfg.duration,color)
        else
            title.Text="炎龙逐珠"..(keys and ready and "  E" or "")
            title.TextColor3=b.serpentUsed and rgb(151,167,161) or color
            hint.Text=b.serpentUsed and "本场已用" or ready and "触龙回血 · 每场一次" or "受控中"
            dial(ready and 1 or 0,color)
        end
    end
    return {button=button,update=update}
end

function Hud.rain(factory,keys,rules)
    local tint=rgb(195,246,103)
    local button,title,hint=factory("MelonRain",.023,tint)
    local dial=Hud.skill(button,title,hint,"MelonRain",tint)
    local waves=rules.melon.rain
    local rounds=steps(button,#waves,tint)
    local total=0
    for _,w in ipairs(waves) do total=total+#w.spread end
    local function update(b)
        button.Visible=b and b.kind=="Melon" or false
        if not button.Visible then return end
        local ready=rules.canRain(b)
        local r=b.rain
        local n,left=0,r and r.landed or 0
        for _,w in ipairs(waves) do
            if left<=0 then break end
            n=n+1
            left=left-#w.spread
        end
        rounds(r and (r.landed==total-1 and #waves or n))
        button.AutoButtonColor=ready
        title.Text="爆裂瓜雨"..(keys and ready and "  E" or "")
        title.TextColor3=r and gold or b.rainUsed and rgb(151,167,161) or tint
        hint.Text=r and (r.landed==total-1 and "巨瓜压轴" or string.format("已落地  %d / %d",r.landed,total))
            or b.rainUsed and "本场已用" or ready and "四轮空袭 · 每场一次" or "受控中"
        dial(r and 1-r.landed/total or ready and 1 or 0)
    end
    return {button=button,update=update}
end

-- Three independent magazines. The dial and count always come from the
-- current seat's confirmed state, including after switching to a new duel.
function Hud.drones(factory,keys,rules)
    local open,heading,hint=factory("DroneDeploy",.023,gold)
    local progress=Hud.skill(open,heading,hint,"DroneDeploy",gold)
    heading.Text="三相浮游炮"..(keys and "  E" or "")
    local cfg=rules.droneSkill
    local flight=string.format("加速 %d%% · 减伤 %d%%",math.floor(100*(cfg.speed-1)+.5),math.floor(100*cfg.reduction+.5))
    local slots={
        {id="flight",name="飞行",key="Z",color=mint,help=flight},
        {id="ice",name="冰冻",key="X",color=rgb(129,229,255),help="空袭直击 · 冰封 1 秒"},
        {id="blast",name="高爆",key="C",color=rgb(255,171,89),help="蓝火命中 · 重炮空袭"},
    }
    for j,p in ipairs(slots) do
        p.button,p.title,p.hint=factory("Drone_"..p.id,.169+(j-1)*.228,p.color)
        p.button.Position=scale(.169+(j-1)*.228,.843)
        p.button.Size=scale(.205,.094)
        p.dial=Hud.skill(p.button,p.title,p.hint,p.id,p.color)
    end
    local function update(b,t)
        local double=b and b.kind=="Double"
        local d=double and b.drones
        open.Visible=double and not d or false
        if open.Visible then
            local ready=rules.canDeploy(b)
            open.AutoButtonColor=ready
            hint.Text=ready and "每场一次 · 三种各两发" or "受控中"
            progress(ready and 1 or 0)
        end
        for _,p in ipairs(slots) do
            p.button.Visible=d and true or false
            if d then
                local n=d[p.id]
                local left=math.max(0,(d.readyAt[p.id] or 0)-t)
                local buff=p.id=="flight" and math.max(0,(d.flightUntil or 0)-t) or 0
                local active=buff>1e-8
                local cooling=n>0 and left>1e-8
                local ready=rules.canDrone(b,p.id,t)
                p.button.AutoButtonColor=ready
                p.title.Text=p.name.." ×"..n..(keys and "  "..p.key or "")
                p.title.TextColor3=(ready or active) and p.color or rgb(159,176,169)
                -- Round upward so the final locked frame never reads 0.0.
                local remaining=math.ceil(left*10-1e-7)*.1
                local duration=math.ceil(buff*10-1e-7)*.1
                if active and cooling then
                    p.hint.Text=string.format("减伤 %.1f · 冷却 %.1f 秒",duration,remaining)
                elseif active then
                    p.hint.Text=string.format("加速减伤  %.1f 秒",duration)
                elseif n==0 then
                    p.hint.Text="本场用尽"
                elseif cooling then
                    p.hint.Text=string.format("冷却  %.1f 秒",remaining)
                else
                    p.hint.Text=ready and p.help or "受控中"
                end
                p.dial(cooling and 1-left/cfg.cooldown[p.id] or active and buff/cfg.duration or n>0 and 1 or 0)
            end
        end
    end
    return {open=open,slots=slots,update=update}
end

local orbColors={thunder=rgb(210,154,255),ice=rgb(132,222,255),fire=rgb(255,134,66),flame=rgb(255,134,66),blue=rgb(89,161,255)}
local function wedge(parent,lit)
    spot(parent,"Peel",.5,.51,.91,.80,lit and fern or muted)
    spot(parent,"Pith",.5,.458,.82,.737,lit and cream or ink)
    spot(parent,"Flesh",.5,.418,.725,.636,lit and melon or muted)
    local cut=spot(parent,"Cut",.5,.175,.98,.344,ink)
    cut:FindFirstChildOfClass("UICorner").CornerRadius=UDim.new(0,0)
    if lit then
        for s=-1,1 do spot(parent,"Pip",.5+.176*s,.528-.052*math.abs(s),.086,.11,shadow,-18*s) end
    end
end
-- Repaint on a change of ammunition, not on every aim packet.
function Hud.counter(charge)
    local group=spot(charge.Parent,"GardenCounter",0,0,.086,.04,nil)
    group.AnchorPoint=Vector2.new(0,0)
    local padding=Instance.new("UIPadding",charge)
    padding.PaddingRight=UDim.new(.018,0)
    local last
    return function(b,activeOrbs)
        group.Visible=charge.Visible and b~=nil
        if not group.Visible or not b then padding.PaddingLeft=UDim.new(.018,0) last=nil return end
        local id=b.kind
        local ammo=activeOrbs or b.orbs or {}
        local code=id
        if id=="Melon" then code=id..b.rounds..(b.load or "")
        elseif id=="Nut" then code=id..table.concat(ammo)
        elseif id=="Double" then code=id..tostring(b.lastElement) end
        group.Position=charge.Position+scale(.004,.001)
        if last==code then return end
        last=code
        group:ClearAllChildren()
        local triple=id=="Nut" or (id=="Melon" and b.load~="giant")
        padding.PaddingLeft=UDim.new(triple and .309 or .124,0)
        for i=1,triple and 3 or 1 do
            local cell=disc(group,"Charge"..i,(i-.5)/3,.5,.314,.98)
            if id=="Melon" and triple then
                wedge(cell,i<=b.rounds)
            elseif id=="Melon" then
                spot(cell,"BigMelon",.5,.5,.96,.82,lime,-18)
                for s=-1,1 do spot(cell,"Stripe",.5+.21*s,.5-.07*s,.104,s==0 and .86 or .68,fern,-18-9*s) end
            else
                local element=id=="Nut" and ammo[i] or id=="Double" and b.lastElement
                local c=orbColors[element] or (id=="Nut" and muted or lime)
                spot(cell,"Orb",.5,.5,.74,.74,c)
                if id~="Nut" or ammo[i] then spot(cell,"Glint",.379,.372,.234,.156,cream,-32) end
            end
        end
    end
end
-- Reuse the same arc on every frame. Coordinates are local to MatchHud.
function Hud.reticle(root)
    local ring=spot(root,"ShotDial",.5,.5,0,0)
    ring.Visible=false
    ring.Size=UDim2.fromOffset(42,42)
    local ticks={}
    for i=1,16 do
        local a=(i-1)*math.pi/8
        local x,y=.5+.441*math.sin(a),.5-.441*math.cos(a)
        local shade=spot(ring,"Rim",x,y,.139,.098,ink,math.deg(a))
        shade.BackgroundTransparency=.19
        ticks[i]=spot(ring,"Charge",x,y,.108,.056,mint,math.deg(a))
    end
    local last,bright
    return function(pointer,fraction,press)
        ring.Visible=pointer~=nil
        if not pointer then return end
        local p=pointer-root.AbsolutePosition
        ring.Position=UDim2.fromOffset(p.X,p.Y)
        local n=math.floor(16*math.clamp(fraction,0,1)+.00001)
        if n==last and bright==press then return end
        last,bright=n,press
        local tint=press and cream or n==16 and mint or gold
        for i,tick in ipairs(ticks) do
            tick.BackgroundColor3=tint
            tick.BackgroundTransparency=i<=n and .06 or .86
        end
    end
end
-- Kept below both health plaques and out of the skill-button hit targets.
function Hud.squad(root,reward)
    local shade=spot(root,"SquadShade",.5,.5,1,1,nil)
    shade.BackgroundColor3=shadow
    shade.Visible=false
    local plaque=spot(shade,"SquadRibbon",.5,.879,.31,.052,ink)
    local caption=Instance.new("TextLabel")
    caption.Name,caption.Text="SquadTitle","撒豆成兵 · 万豆归一"
    caption.Active,caption.BackgroundTransparency=false,1
    caption.Font,caption.TextColor3,caption.TextScaled=Enum.Font.GothamBold,rgb(255,222,89),true
    caption.Size,caption.Position=scale(.81,.83),scale(.095,.085)
    caption.ZIndex,caption.Parent=plaque.ZIndex+1,plaque
    Instance.new("UITextSizeConstraint",caption).MaxTextSize=27
    local lines={}
    for _,sign in ipairs({-1,1}) do
        local edge=.5+sign*.455
        local bud=disc(plaque,"SquadBud",edge,.5,.045,.48,gold)
        leaf(bud,.19,.94,.92,lime,32)
        leaf(bud,.81,.94,.92,fern,-32)
        for i=-2,2 do
            local line=spot(shade,"SpeedLine",.5+.474*sign,.5+i*.17,.12,.004,i%2==0 and gold or mint,sign*i*17)
            lines[#lines+1]={part=line,side=sign,row=i}
        end
    end
    return function(age,r,now,display)
        shade.Visible=age~=nil
        if age then
            local t=math.clamp(age/.42,0,1)
            local fade=math.clamp((t-.68)/.32,0,1)
            local strength=(1-fade)*display.peak
            shade.BackgroundTransparency=1-strength*.17
            plaque.BackgroundTransparency=.15+.85*fade
            caption.TextTransparency=fade
            local pop=display.reduce and 0 or math.sin(math.min(1,t*2.5)*math.pi)
            plaque.Size=scale(.31+.039*pop,.052+.008*pop)
            for _,line in ipairs(lines) do
                line.part.Position=scale(.5+line.side*(.51-.112*t),.5+line.row*(.183-.027*t))
                line.part.BackgroundTransparency=1-math.sin(t*math.pi)*strength*.65
            end
        end
        local n=r and r.squad
        local punch=n and not display.reduce and math.sin(math.clamp((now-r.at)/.145,0,1)*math.pi) or 0
        reward.Size=scale(.29,.046+(r and r.perfect and .007 or 0)+.006*punch)
        if n then
            reward.TextColor3=r.perfect and rgb(255,230,96) or n>=7 and rgb(255,167,83) or n>=5 and gold or lime
            if r.perfect then reward.Text="✦ 9 连击 · 完美齐射 ✦"
            elseif n>=5 then reward.Text="✦ "..r.text end
        end
    end
end
return Hud
