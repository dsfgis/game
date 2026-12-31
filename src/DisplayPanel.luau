local Display=require(game:GetService("ReplicatedStorage"):WaitForChild("DisplaySettings"))
local rgb,scale=Color3.fromRGB,UDim2.fromScale
local ink,muted,leaf,cream=rgb(27,55,50),rgb(52,85,77),rgb(192,225,147),rgb(243,241,214)

local function box(parent,class,name,x,y,w,h,tint,z)
    local obj=Instance.new(class)
    obj.Name=name
    obj.Position,obj.Size=scale(x,y),scale(w,h)
    obj.BorderSizePixel=0
    obj.BackgroundColor3=tint
    obj.ZIndex=z
    if class~="Frame" then
        obj.Text=""
        obj.TextScaled=true
        obj.Font=Enum.Font.GothamMedium
        obj.TextColor3=cream
        Instance.new("UITextSizeConstraint",obj).MaxTextSize=17
        if class=="TextLabel" then
            obj.TextXAlignment=Enum.TextXAlignment.Left
            obj.BackgroundTransparency=1
        end
    end
    if class~="TextLabel" and name~="DisplayBackdrop" then
        Instance.new("UICorner",obj).CornerRadius=UDim.new(0,10)
    end
    obj.Parent=parent
    return obj
end

return function(gui,cancelAim,getShake,setShake,controls)
    local toggle=box(gui,"TextButton","DisplayOptions",.986,.02,.126,.065,ink,15)
    toggle.AnchorPoint=Vector2.new(1,0)
    toggle.Text="画面设置"
    toggle.TextColor3=leaf
    local limits=Instance.new("UISizeConstraint",toggle)
    limits.MinSize,limits.MaxSize=Vector2.new(52,26),Vector2.new(134,40)
    local shade=box(gui,"Frame","DisplayBackdrop",0,0,1,1,ink,20)
    shade.Visible=false
    shade.BackgroundTransparency=1
    local dismiss=box(shade,"TextButton","Dismiss",0,0,1,1,ink,20)
    dismiss.AutoButtonColor,dismiss.BackgroundTransparency=false,.64
    local card=box(shade,"Frame","Preferences",.5,.5,.92,.94,ink,21)
    card.AnchorPoint=Vector2.new(.5,.5)
    card.Active=true
    Instance.new("UISizeConstraint",card).MaxSize=Vector2.new(430,546)
    local title=box(card,"TextLabel","Heading",.055,.026,.44,.078,ink,22)
    title.Text,title.Font="画面设置",Enum.Font.GothamBold
    local done=box(card,"TextButton","Done",.716,.023,.234,.081,muted,22)
    done.Text="完成"
    local info=box(card,"TextLabel","Hint",.055,.922,.89,.058,ink,22)
    info.TextColor3=rgb(191,213,197)
    local choices={}
    local aim=box(card,"TextLabel","Sensitivity",.055,.831,.56,.084,ink,22)
    local lower=box(card,"TextButton","AimDown",.621,.829,.155,.086,muted,22)
    local higher=box(card,"TextButton","AimUp",.791,.829,.155,.086,muted,22)
    lower.Text,higher.Text="−","+"
    local unavailable=box(card,"TextLabel","MotorOff",.395,.739,.55,.084,muted,22)
    unavailable.Text="设备不支持振动"
    unavailable.TextColor3=rgb(186,207,196)
    local ui={button=toggle,backdrop=shade}
    local function draw()
        local rate=controls and controls.aim() or 1
        aim.Text=("瞄准灵敏度  %d%%"):format(rate*100)
        lower.TextColor3=rate>.5 and cream or muted
        higher.TextColor3=rate<2 and cream or muted
        local motor=controls and controls.motor()
        unavailable.Visible=motor==nil
        for _,c in ipairs(choices) do
            local value=c.key=="shake" and getShake()+1 or Display[c.key]
            if c.key=="reduce" then value=Display.reduce and 2 or 1 end
            if c.key=="motor" then
                c.button.Visible=motor~=nil
                value=motor and motor+1
            end
            local selected=value==c.index
            c.button.BackgroundColor3=selected and leaf or muted
            c.button.TextColor3=selected and ink or cream
        end
        info.Text=Display.modelMode==2 and "已启用兼容模型，保留攻击和分身提示"
            or Display.reduce and "已暂停命中闪光，保留掉血和动作提示"
            or ui.inMatch and "调整画面时对战仍在继续" or "设置立即生效，本次游戏内保留"
    end
    function ui.select(key,i)
        if key=="shake" then setShake(i-1)
        elseif key=="motor" then controls.motor(i-1)
        elseif key=="reduce" then Display.reduce=i==2
        else Display[key]=i end
        Display.apply()
        draw()
    end
    local function row(key,title,items,y)
        local left=title and .394 or .05
        if title then box(card,"TextLabel",key.."Title",.055,y,.309,.084,ink,22).Text=title end
        local span=(.96-left)/#items
        for i,text in ipairs(items) do
            local b=box(card,"TextButton",key..i,left+span*(i-1),y,span-.012,.077,muted,22)
            b.Text=text
            table.insert(choices,{key=key,button=b,index=i})
            b.Activated:Connect(function() ui.select(key,i) end)
        end
    end
    row("mode",nil,{"柔和","标准","鲜艳"},.114)
    row("flash","命中闪光",{"关","弱","标准"},.203)
    row("reduce","减少闪烁",{"关","开"},.292)
    row("effects","特效数量",{"精简","标准"},.381)
    row("modelMode","植物模型",{"自动","兼容"},.470)
    row("shadows","场景阴影",{"仅脚底","完整"},.559)
    row("shake","镜头震动",{"关","轻","标准"},.648)
    row("motor","设备振动",{"关","轻","标准"},.737)
    lower.Activated:Connect(function() if controls then controls.aim(-.25) draw() end end)
    higher.Activated:Connect(function() if controls then controls.aim(.25) draw() end end)
    function ui.open()
        cancelAim()
        draw()
        shade.Visible=true
    end
    function ui.close() shade.Visible=false end
    function ui.layout(inMatch)
        ui.inMatch=inMatch
        toggle.AnchorPoint=Vector2.new(inMatch and 0 or 1,0)
        toggle.Position=inMatch and scale(.009,.015) or scale(.986,.02)
        toggle.Size=inMatch and scale(.137,.073) or scale(.126,.065)
        limits.MinSize=inMatch and Vector2.new(0,0) or Vector2.new(52,26)
        toggle.Text=inMatch and "对战设置" or "画面设置"
        title.Text=toggle.Text
    end
    toggle.Activated:Connect(ui.open)
    done.Activated:Connect(ui.close)
    dismiss.Activated:Connect(ui.close)
    return ui
end
