-- Seed packets use the same model factory as CourtView. Purchases and locks are server-authoritative.
local S=game:GetService("ReplicatedStorage")
local C=require(S:WaitForChild("Combat"))
local League=require(S:WaitForChild("SunLeague"))(C)
local Models=require(S:WaitForChild("PlantModels"))
local Cast=require(S:WaitForChild("GardenCast"))
local Audio=require(S:WaitForChild("CourtAudio"))
local Display=require(S:WaitForChild("DisplaySettings"))
local P=C.plants
local rgb,scale=Color3.fromRGB,UDim2.fromScale
local fir,shadow,green,gold,paper,mint,coral=rgb(29,66,57),rgb(18,45,41),rgb(52,114,78),rgb(255,205,87),rgb(255,246,200),rgb(154,244,181),rgb(255,157,112)
local colors={FirePea=rgb(255,144,52),Husk=rgb(211,153,89),Torch=rgb(231,139,89),Frost=rgb(110,209,222),Puff=rgb(197,145,201),
    Corn=rgb(227,191,65),Loop=rgb(102,199,177),Nut=rgb(212,148,80),Melon=rgb(236,139,121),Double=rgb(99,189,131)}
local function box(p,name,x,y,w,h,color,click)
    local e=Instance.new(click and "TextButton" or "Frame")
    e.Name,e.BorderSizePixel=name,0
    e.Size,e.Position=scale(w,h),scale(x,y)
    e.BackgroundColor3=color or fir
    e.BackgroundTransparency=color and 0 or 1
    if click then e.Text="" e.Activated:Connect(click) end
    if color then Instance.new("UICorner",e).CornerRadius=UDim.new(.119,0) end
    e.Parent=p
    return e
end
local function text(p,msg,x,y,w,h,col,size)
    local t=Instance.new("TextLabel")
    t.TextScaled,t.BackgroundTransparency=true,1
    t.Size,t.Position=scale(w,h),scale(x,y)
    t.Text,t.TextColor3,t.Font=msg,col or paper,Enum.Font.GothamBold
    t.Name="Title"
    Instance.new("UITextSizeConstraint",t).MaxTextSize=size or 23
    t.Parent=p
    return t
end
local function edge(p,color)
    local u=Instance.new("UIStroke")
    u.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    u.Color,u.Thickness,u.Parent=color,1.64,p
    return u
end
local function action(p,k,label,x,y,w,h,cb,accent)
    local b=box(p,k,x,y,w,h,accent and gold or green,cb)
    local t=text(b,label,.039,.082,.922,.836,accent and shadow or paper,21)
    return b,t
end
local function flower(p,x,y,d,active)
    local f=box(p,"Sunflower",x,y,d,d,nil)
    local ar=Instance.new("UIAspectRatioConstraint",f)
    ar.DominantAxis=Enum.DominantAxis.Height
    local function seed(cx,cy,r,col)
        local v=box(f,"Petal",cx-r/2,cy-r/2,r,r,col)
        v.UICorner.CornerRadius=UDim.new(.5,0)
    end
    for j=1,9 do seed(.5+.323*math.sin(j*.698),.5+.323*math.cos(j*.698),.339,active and gold or rgb(123,129,91)) end
    seed(.5,.5,.59,active and rgb(171,91,36) or shadow)
    for _,s in ipairs({-1,1}) do seed(.5+s*.114,.476,.092,shadow) end
    seed(.518,.606,.071,paper)
    return f
end
local V=Vector3.new
local G={}
function G.portrait(p,id,card,skin,form)
    local w=Instance.new("ViewportFrame")
    w.Name="View_"..id
    w.Size=card and scale(.98,.706) or scale(1,1)
    w.Position=card and scale(.01,.066) or scale(0,0)
    w.Ambient,w.LightColor,w.LightDirection=rgb(171,178,156),rgb(241,232,210),V(-.58,-.91,-.43)
    w.BackgroundTransparency=1
    local camera=Instance.new("Camera")
    local m=Models.clone(id,false,skin,form)
    m.Parent=w
    local center,size=m:GetBoundingBox()
    local target=center.Position
    if id=="Melon" then target=V(-.82,1.68,0) end
    local view=V(id=="Husk" and .58 or id=="Torch" and .647 or id=="Boxer" and 1.78 or 1.08,
        id=="Husk" and .166 or (id=="Puff" or id=="Loop") and .287 or .454,1.06).Unit
    if id=="Double" and (skin==2 or skin==3) then view=V(.64,.28,1.14).Unit end
    if id=="Pea" and skin==3 then view=V(.706,.355,1.172).Unit end
    if id=="FirePea" or id=="Frost" then view=V(.659,.326,1).Unit end
    local dist=8.5
    camera.CFrame=CFrame.lookAt(target+view*dist,target)
    camera.Parent=w
    w.CurrentCamera=camera
    w.Parent=p
    local function fit()
        local ratio=w.AbsoluteSize.Y/math.max(1,w.AbsoluteSize.X)
        local height=math.max(2.63,size.Y+.21*size.Z)
        local width=.88*size.X+.53*size.Z
        camera.FieldOfView=math.clamp(math.deg(2*math.atan(math.max(height,width*ratio)*.598/dist)),20,106)
    end
    fit()
    w:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    local function refit()
        if not m.Parent then return end
        center,size=m:GetBoundingBox()
        target=center.Position
        camera.CFrame=CFrame.lookAt(target+view*dist,target)
        fit()
    end
    if P[id].custom then
        m:GetAttributeChangedSignal("Sculpted"):Connect(refit)
    elseif Models.watchCard then
        Models.watchCard(m,id,skin,form,refit)
    end
    return w,m
end
local difficulties={"新手","简单","普通","困难","大师"}
local function list(a)
    local b={}
    for i,k in ipairs(a) do b[i]=P[k].name end
    return table.concat(b,"  ·  ")
end
local function score(m)
    local a,b=m.sides[1],m.sides[2]
    return string.format("第 %d 轮   %d – %d   第 %d 局",m.round,a.wins,b.wins,m.game)
end
local function sun(b)
    return string.format("阳光 %d   %s",b.sun,b.life>0 and ("向日葵 "..b.life.."/3") or "停产")
end
function G.attach(root,emit)
    local ui={team={},enemy=table.clone(League.presets[1]),level=3,preset=1,fixed=true,quick=false,duel={"Pea","Husk"}}
    local panel=box(root,"GardenDeck",.029,.106,.942,.867,shadow)
    local report=box(root,"GardenResult",.195,.399,.61,.379,shadow)
    -- A low scoreboard stays between the two thumbs. Three columns prevent
    -- either resource count from pushing the round number off centre.
    local strip=box(root,"GardenScore",.244,.916,.512,.061,shadow)
    strip.BackgroundTransparency=.065
    strip.UICorner.CornerRadius=UDim.new(.26,0)
    edge(strip,rgb(90,135,104)).Transparency=.32
    local sideLabels={}
    for i,tint in ipairs({mint,coral}) do
        local x=i==1 and 0 or .685
        local stripe=box(strip,"Team"..i,x+.015,.215,.006,.57,tint)
        stripe.UICorner.CornerRadius=UDim.new(.5,0)
        sideLabels[i]=text(strip,"",x+.029,.126,.278,.748,tint,17)
        sideLabels[i].Name="Resource"..i
    end
    local band=box(strip,"Round",.317,.083,.366,.834,fir)
    local summary=text(band,"",.026,.063,.948,.874,paper,18)
    local function resources(b,small)
        return small and ("阳 %d   花 %d"):format(b.sun,b.life)
            or ("阳光 %d   %s"):format(b.sun,b.life>0 and ("花 "..b.life.."/3") or "停产")
    end
    panel.Visible,report.Visible,strip.Visible=false,false,false
    local result,clock,motion,sprout,deal
    local peaSkin,peaCard,peaForm=1,nil,1
    local doubleSkin,doubleCard=1,nil
    local switchCard
    local Book=require(S:WaitForChild("PlantBook"))
    local forms=Book.forms
    local frostSkin,frostForm,frostCard,focus,showFrost=1,1,nil,nil,false
    local picker=box(root,"CandyForms",.52,.765,.433,.067,shadow)
    picker.Visible=false
    local formTitle=text(picker,"糖果形态",.008,.03,.216,.94,paper,18)
    local controls={}
    local current,detailsText
    local function syncPicker()
        local v=current
        local launch=v and v.phase=="launch"
        local choice=v and v.phase=="choose" and v.season and (v.season.stage=="team" or v.season.stage=="shop")
        local look=launch and v.looks and v.looks[v.seat]
        showFrost=launch and look and v.choices and v.choices[v.seat]=="Frost" or choice and frostSkin==2 and (focus=="Frost" or peaSkin~=3)
        picker.Visible=v~=nil and not v.locked and (choice and (showFrost or peaSkin==3)
            or launch and look and look.form~=nil) or false
        if detailsText and detailsText.Parent then
            detailsText.Size=scale(picker.Visible and choice and .489 or .964,.055)
        end
        if not picker.Visible then return end
        picker.Position=launch and scale(.263,.101) or scale(.514,.759)
        picker.Size=launch and scale(.474,.076) or scale(.441,.068)
        local options=showFrost and Book.frostForms or forms
        formTitle.Text=showFrost and "冰霜形态" or "糖果形态"
        for i,b in ipairs(controls) do
            local option=options[i]
            b.box.Visible=option~=nil
            if option then
                local stride=.759/#options
                b.box.Position,b.box.Size=scale(.24+(i-1)*stride,.092),scale(stride-.016,.816)
                local on=i==(look and look.form or showFrost and frostForm or peaForm)
                b.line.Color=on and gold or Color3.fromHex(option.edge)
                b.line.Thickness=on and 2.8 or 1
                b.t.Text=(on and "✓ " or "")..option.name
                b.t.TextColor3=on and shadow or paper
                b.box.BackgroundColor3=Color3.fromHex(on and option.color or option.edge)
            end
        end
    end
    for i,form in ipairs(forms) do
        local b,t=action(picker,"Form"..i,form.name,.24+(i-1)*.253,.092,.237,.816,function()
            if picker.Visible and not (showFrost and i>2) then emit(showFrost and "frostForm" or "peaForm",i) end
        end)
        controls[i]={box=b,t=t,line=edge(b,shadow)}
    end
    -- Swap only the portrait so an outfit change keeps pending team picks.
    function ui.outfits(rows)
        local snow=rows.Frost or {}
        if frostSkin~=(snow.skin or 1) or frostForm~=(snow.form or 1) then
            frostSkin,frostForm=snow.skin or 1,snow.form or 1
            if frostCard and frostCard.window.Parent then
                local old=frostCard.window
                local win,model=G.portrait(old.Parent,"Frost",true,frostSkin,frostForm)
                win.ImageTransparency,win.ZIndex=old.ImageTransparency,old.ZIndex
                old:Destroy()
                frostCard.window,frostCard.model=win,model
            end
            syncPicker()
        end
        local ace=rows.Double and rows.Double.skin or 1
        if ace~=doubleSkin then
            doubleSkin=ace
            if doubleCard and doubleCard.window.Parent then
                local old=doubleCard.window
                local nextWindow,nextModel=G.portrait(old.Parent,"Double",true,ace)
                nextWindow.ImageTransparency,nextWindow.ZIndex=old.ImageTransparency,old.ZIndex
                old:Destroy()
                doubleCard.window,doubleCard.model=nextWindow,nextModel
            end
        end
        local skin=rows.Pea and rows.Pea.skin or 1
        local form=rows.Pea and rows.Pea.form or 1
        if peaSkin==skin and peaForm==form then return end
        local changing=skin==3 and peaSkin==3 and peaForm~=form
        peaSkin,peaForm=skin,form
        syncPicker()
        if peaCard and peaCard.window.Parent then
            local old=peaCard.window
            local nextWindow,nextModel=G.portrait(old.Parent,"Pea",true,peaSkin,peaForm)
            nextWindow.ImageTransparency=old.ImageTransparency
            nextWindow.ZIndex=old.ZIndex
            old:Destroy()
            peaCard.window,peaCard.model=nextWindow,nextModel
            switchCard=nil
            if changing then
                local kit=require(S:WaitForChild("CandyPea")).kit(form,false)
                switchCard=kit.fx.switch(nextWindow,kit)
            end
        end
    end
    local audio={}
    local compact=false
    local function deck(v)
        peaCard,switchCard,doubleCard,frostCard=nil,nil,nil,nil
        panel:ClearAllChildren()
        edge(panel,green)
        motion=nil
        local m=v.season
        local stage=m.stage
        local mine=m.sides[v.seat]
        local team=stage=="team"
        local draft=stage=="draft"
        local ai=team and v.practice
        local need=draft and math.min(League.draftSize,#m.offers) or League.teamSize
        local selected={}
        local edit=1
        local buy,keep=nil,false
        local cards={}
        local choices=team and C.order or draft and m.offers or table.clone(m.pool)
        if stage=="shop" then table.sort(choices,function(a,b) return table.find(C.order,a)<table.find(C.order,b) end) end
        local function pins()
            if team then return edit==1 and ui.team or ui.enemy end
            return selected
        end
        local function tryLock()
            if v.locked then return end
            if team then
                if ai and ui.quick then
                    emit("team",{quick=true,player=ui.duel[1],bot=ui.duel[2],level=ui.level})
                else
                    local a=League.fill(ui.team)
                    local b=League.fill(ui.enemy)
                    if a and b then emit("team",{picks=a,ai=b,level=ui.level,fixed=ui.fixed}) end
                end
            elseif draft and #selected==need then emit("draft",selected)
            elseif stage=="shop" and buy then emit("deploy",{id=buy,keep=keep}) end
        end
        local title=text(panel,"",.018,.014,.43,.067,gold,27)
        title.TextXAlignment=Enum.TextXAlignment.Left
        clock=text(panel,"",.884,.014,.1,.061,gold,22)
        sprout=flower(panel,.814,.006,.081,mine.life>0)
        text(panel,team and "每轮先拿三胜 · 停产后可翻盘" or sun(mine),.454,.018,.354,.052,mint,19)
        local line=text(panel,"",.018,.094,.964,.055,paper,20)
        local helper=text(panel,"",.018,.767,.964,.054,mint,20)
        detailsText=helper
        syncPicker()
        local function details(id)
            local p=P[id]
            helper.Text=p.name.."   ·   "..C.points(C.battleHP(p.life)).." 生命上限   ·   "..p.info
            helper.TextColor3=mint
            motion=cards[id]
        end
        local primary,caption=action(panel,"Confirm","",.746,.862,.232,.104,tryLock,true)
        local teamLabel,mode,lock
        local function refresh()
            if team then
                title.Text=ai and ui.quick and "单局练习" or "阳光对战   /   选择主战植物"
                local t=pins()
                local side=edit==1 and "我方" or "AI"
                line.Text=ai and ui.quick and ("我方  "..P[ui.duel[1]].name.."     对阵     AI  "..P[ui.duel[2]].name)
                    or side.."主战  "..#t.."/"..need.."     "..(#t>0 and list(t) or "任选两株不同的植物，公共植物和补卡另计")
                local complete=#ui.team==need and (not ai or #ui.enemy==need)
                caption.Text=ai and ui.quick and "开始练习" or complete and "确认阵容" or "补齐并开始"
                if ai then
                    teamLabel.Text=edit==1 and "编辑我方" or "编辑 AI"
                    mode.Text=ui.quick and "切换阳光赛" or "切换单局"
                    lock.Text=ui.fixed and "固定 AI 阵容" or "AI 自由补卡"
                    lock.Parent.Visible=not ui.quick
                end
            elseif draft then
                title.Text="抽取补给   /   选 "..need.." 株"
                caption.Text="加入卡池   "..#selected.."/"..need
                line.Text=score(m).."     公共植物   "..list(m.public).."     补卡免费，出战时付费"
            else
                title.Text="选择出战   /   "..score(m)
                caption.Text=buy and (keep and "免费继承" or "支付 "..P[buy].price.." 阳光") or "请选一株"
                line.Text=mine.life==0 and "向日葵已停产，剩余阳光或继承植物仍可出战"
                    or "对方  "..sun(m.sides[3-v.seat]).."     ·     换株会放弃上局存活植物"
            end
            if v.locked then caption.Text="已锁定" line.Text="等待对手确认选择" end
            local can=team or draft and #selected==need or buy~=nil
            primary.BackgroundColor3=can and not v.locked and gold or rgb(129,145,111)
            for id,c in pairs(cards) do
                local on
                if ai and ui.quick then on=id==ui.duel[edit]
                elseif stage=="shop" then on=id==buy and not keep
                else on=table.find(pins(),id) end
                c.edge.Color=on and gold or c.disabled and fir or shadow
                c.edge.Thickness=on and 3.4 or 1.24
                c.badge.Visible=on~=nil and on~=false
                c.cost.TextColor3=on and gold or c.disabled and coral or paper
            end
        end
        local function warning(s) helper.Text,helper.TextColor3=s,coral end
        local function pick(id)
            if v.locked then return end
            focus=id
            syncPicker()
            details(id)
            if team and ai and ui.quick then ui.duel[edit]=id
            elseif stage=="shop" then
                if cards[id].disabled then warning("阳光不足，差 "..(P[id].price-mine.sun).." 点") return end
                buy,keep=id,false
            else
                local t=pins()
                local n=table.find(t,id)
                if n then table.remove(t,n)
                else
                    if #t>=need then warning("已选满，点已选卡片可取消") return end
                    t[#t+1]=id
                end
            end
            Audio.play(audio,id=="FirePea" and "sunStep" or P[id].custom and "bud"..id or "leaf",os.clock(),.46,1.09,"card")
            refresh()
        end
        if team then
            if ai then
                local _,t=action(panel,"EditSide","",.019,.846,.153,.06,function() edit=3-edit refresh() end)
                teamLabel=t
                local _,a=action(panel,"Mode","",.019,.918,.153,.058,function() ui.quick=not ui.quick edit=1 refresh() end)
                mode=a
                local _,b=action(panel,"Fixed","",.185,.918,.149,.058,function() ui.fixed=not ui.fixed refresh() end)
                lock=b
                action(panel,"Presets","换 AI 预设",.185,.846,.149,.06,function()
                    ui.preset=ui.preset%#League.presets+1
                    ui.enemy=table.clone(League.presets[ui.preset])
                    edit=2 ui.quick=false refresh()
                end)
                local _,level=action(panel,"Difficulty","难度 · "..difficulties[ui.level],.349,.846,.172,.13,function()
                    ui.level=ui.level%5+1
                    panel.Difficulty.Title.Text="难度 · "..difficulties[ui.level]
                end)
            end
            action(panel,"Random","随机补满",.536,.846,.189,.06,function()
                if ui.quick and ai then ui.duel[edit]=C.order[math.random(#C.order)]
                else
                    local filled=League.fill(#pins()==League.teamSize and {} or pins())
                    if edit==1 then ui.team=filled else ui.enemy=filled end
                end
                refresh()
            end)
            action(panel,"Clear","清空选择",.536,.918,.189,.058,function()
                if ui.quick and ai then ui.duel[edit]="Pea"
                elseif edit==1 then ui.team={} else ui.enemy={} end
                refresh()
            end)
            if not ai then text(panel,"随机补满会保留已选卡片，满两株时可重新随机",.022,.869,.48,.092,paper,19) end
        elseif mine.carry and not draft then
            local k=mine.carry.id
            action(panel,"Carry","继承  "..P[k].name.."   "..C.points(mine.carry.hp/P[k].life*100).."%".."    ·    0 阳光",.023,.862,.65,.104,function()
                if not v.locked then buy,keep=k,true details(k) refresh() end
            end)
            buy,keep=k,true
        else
            text(panel,draft and "第 1、3、5 局可补卡，卡池满后自动跳过" or "胜者下局可免费继承，最低保留 50% 生命",.016,.859,.698,.103,paper,19)
        end
        local cols=math.min(compact and (#choices>=7 and 4 or 3) or 8,#choices)
        local rows=math.ceil(#choices/math.max(1,cols))
        local w=math.min(.956/math.max(1,cols),compact and .32 or draft and .193 or .169)
        local h=math.min(.591/rows,.464)
        local colStart=(1-cols*w)/2
        deal={}
        for i,id in ipairs(choices) do
            local p=P[id]
            local disabled=stage=="shop" and p.price>mine.sun
            local offset=math.floor((i-1)/cols)*cols
            local x=colStart+((cols-math.min(cols,#choices-offset))*.5+(i-1)%cols)*w+.006
            local y=.458-rows*h*.5+math.floor((i-1)/cols)*h+.008
            local base=colors[id] or rgb(153,203,90)
            local c=box(panel,"Seed_"..id,x,y,w-.012,h-.016,disabled and rgb(83,107,91) or base,function() pick(id) end)
            local grad=Instance.new("UIGradient",c)
            grad.Color=ColorSequence.new(rgb(255,252,228),rgb(168,193,178))
            grad.Rotation=72
            local border=edge(c,shadow)
            local window,model=G.portrait(c,id,true,id=="Pea" and peaSkin or id=="Double" and doubleSkin or id=="Frost" and frostSkin or 1,id=="Frost" and frostForm or peaForm)
            window.ImageTransparency=disabled and .61 or 0
            local band=box(c,"Ribbon",.027,.76,.946,.219,shadow)
            text(band,p.name,.02,.042,.96,.91,disabled and rgb(176,190,156) or paper,19)
            local price=box(c,"Cost",.025,.024,.39,.183,shadow)
            local cost=text(price,tostring(p.price),.025,.051,.95,.889,gold,19)
            local badge=box(c,"Chosen",.681,.024,.287,.183,gold)
            text(badge,"已选",.036,.045,.928,.91,shadow,16)
            cards[id]={edge=border,badge=badge,cost=cost,disabled=disabled,id=id,model=model}
            if id=="Pea" then peaCard=cards[id] peaCard.window=window end
            if id=="Frost" then frostCard=cards[id] frostCard.window=window end
            if id=="Double" then doubleCard=cards[id] doubleCard.window=window end
            c.MouseEnter:Connect(function() details(id) end)
            if not Display.reduce then
                deal[#deal+1]={card=c,x=x,y=y,start=os.clock()+i*.022}
                c.Position=scale(x,y+.104)
                c.Visible=false
            end
        end
        details(buy or choices[1] or C.order[1])
        refresh()
    end
    local function tally(v)
        report:ClearAllChildren()
        edge(report,gold)
        local m=v.season
        local title=m.champion and (m.champion==v.seat and "最终胜利" or "本场落败")
            or m.tie and "平局 · 原生命免费重赛" or m.won and (m.won==v.seat and "拿下本轮" or "本轮失利") or "小局结算"
        text(report,title.."    "..score(m),.017,.044,.966,.149,gold,25)
        for i,b in ipairs(m.sides) do
            local y=.231+(i-1)*.364
            local col=i==1 and mint or coral
            local card=box(report,"Ledger"..i,.025,y,.95,.33,fir)
            flower(card,.022,.169,.65,b.life>0)
            local badge=b.life==0 and "已停产" or "向日葵 "..b.life.."/3"
            local side=i==v.seat and "我方" or v.practice and "电脑" or "对手"
            text(card,side.."    "..badge.."    阳光 "..b.sun.."  (+"..b.income..")    已赢 "..b.rounds.." 轮",.123,.044,.86,.431,col,21)
            local detail
            if m.champion then
                detail="累计伤害 "..C.points(b.damage).."   最高单击 "..C.points(b.best).."   最长连胜 "..b.longest.."   花费 "..b.spent
            elseif m.tie then detail="保留本局出战组合和开场生命"
            else
                local income=b.life>0 and ("基础 "..b.base.."   补助 "..(b.aid+b.bonus)..(b.over>0 and "   溢出 "..b.over or "")) or "无新增阳光"
                detail=income..(b.carry and ("   可保留 "..P[b.carry.id].name.."  "..C.points(C.battleHP(b.carry.hp)).." 生命") or "   下局重新选卡")
            end
            text(card,detail,.112,.503,.869,.385,paper,18)
        end
    end
    function ui.sync(v)
        current=v
        syncPicker()
        local m=v.season
        panel.Visible=m~=nil and v.phase=="choose"
        strip.Visible=m~=nil and v.phase=="fight"
        result=m and v.phase=="result" or false
        report.Visible=false
        if not m then ui.key=nil return end
        if strip.Visible then
            local slots=v.balls[v.seat].drones
            strip.Position=slots and scale(.162,.946) or scale(.244,.916)
            strip.Size=slots and scale(.676,.047) or scale(.512,.061)
            local small=root.AbsoluteSize.X<940
            for i,side in ipairs(m.sides) do
                sideLabels[i].Text=resources(side,small)
            end
            summary.Text=(small and "%d轮  %d–%d  %d局" or "第%d轮   %d – %d   第%d局")
                :format(m.round,m.sides[1].wins,m.sides[2].wins,m.game)
        end
        local key=v.generation..m.stage..tostring(v.locked)..v.phase
        if ui.key==key then return end
        ui.key=key
        deal,motion,sprout=nil,nil,nil
        if panel.Visible then
            compact=root.AbsoluteSize.X<root.AbsoluteSize.Y*1.07
            deck(v)
            ui.untilAt=v.untilAt
        else
            panel:ClearAllChildren()
            if result then tally(v) end
        end
    end
    function ui.tick(show)
        report.Visible=result and show or false
        if not panel.Visible then return end
        local t=os.clock()
        if switchCard and (not peaCard or not peaCard.window.Parent or switchCard(t,peaCard.window.CurrentCamera)) then switchCard=nil end
        clock.Text=math.max(0,math.ceil((ui.untilAt or 0)-workspace:GetServerTimeNow())).." 秒"
        if deal then
            local done=true
            for _,it in ipairs(deal) do
                local f=math.clamp((t-it.start)/.226,0,1)
                if f>0 then
                    it.card.Visible=true
                    it.card.Rotation=-5*(1-f)^2
                    it.card.Position=scale(it.x,it.y+.104*(1-f)^3)
                end
                if f<1 then done=false end
            end
            if done then deal=nil end
        end
        if not Display.reduce and t>=(ui.nextPose or 0) then
            ui.nextPose=t+.045
            sprout.Rotation=math.sin(t*3)*8
            if motion and P[motion.id].custom then
                Cast.pose(motion.model,CFrame.Angles(0,math.sin(t*2)*.165,0),t)
            end
        end
    end
    return ui
end
function G.meter(b,v)
    local k=b.kind
    local n=b.series
    local wait=math.max(0,b.nextShot-v.time)
    local timer=wait>0 and string.format("   %.1fs",wait) or "   就绪"
    if b.frozen then return "冰冻中" elseif b.butterUntil then return "黄油减速 · 无法转向" end
    if k=="FirePea" then
        if b.sunAt then return "烈阳禁环 · 三连发" end
        if b.fireSince then
            local k=C.flareLevel(v.time-b.fireSince)
            return ({"黄色火焰豌豆","大火焰豌豆","黄色火焰流光"})[k].."  ·  可反弹 "..k.." 次"
        end
        return "长按蓄力 · 松开发射"..timer
    end
    if k=="Frost" then
        local z=v.balls[3-v.seat]
        local stage=z.frost and (z.frost==0 and "挂霜" or "失温 "..z.frost.."/6") or "未挂霜"
        return (b.pending=="Spike" and "冰锥蓄力" or ("冰锥 "..(n%4+1).."/4")).."  ·  "..stage
    end
    if k=="Puff" then return "孢子  "..(v.balls[3-v.seat].spores or 0).."/3"..(b.swift and "   加速中" or timer) end
    if k=="Torch" then
        if b.pending=="Wyrm" then return string.format("火龙腾空   %.1fs 后俯冲",math.max(0,b.wind-v.time)) end
        return "召龙能量  "..math.floor(b.heat).."%    龙息命中 +20%"
    end
    if k=="Loop" then return b.loop and "在途  ·  反弹 "..b.banks.."/2" or b.parryEnd and "接镖减伤中" or "回旋镖"..timer end
    if k=="Boxer" then return "连拳  ·  蓄势 "..b.focus.."/2"..timer end
    if k=="Husk" then
        if b.drillHeld then return "重炮压制中" end
        if b.drill then
            if b.drill.phase=="push" then
                local d=b.drill
                return ("破城炮 · %d 层 · %.1fs 后撞墙"):format(d.n,C.spiralSeconds(d.at+d.duration,v.time))
            end
            return b.wind and (b.lockAim and "方向锁定" or b.drill.origin and "吸向中场" or "螺旋蓄力") or "螺旋破城炮"
        end
        return b.wind and (b.lockAim and "方向锁定" or "引线已点燃") or "椰子炮"..timer
    end
    local step=k=="Leaf" and 3 or 4
    return (k=="Leaf" and "菜心" or k=="Corn" and "黄油" or "冰锥").."  "..(n%step+1).."/"..step..timer
end
return G
