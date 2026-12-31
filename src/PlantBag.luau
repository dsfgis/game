-- Plant case. Quality lighting lives entirely on this screen.
local Storage=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Book=require(Storage:WaitForChild("PlantBook"))
local PeaFive=require(Storage:WaitForChild("PeaFive"))
local Candy=require(Storage:WaitForChild("CandyPea"))
local Garden=require(Storage:WaitForChild("GardenUI"))
local Display=require(Storage:WaitForChild("DisplaySettings"))
local Rules=require(Storage:WaitForChild("Combat"))
local Bag={}
local hex,px=Color3.fromHex,UDim2.fromOffset
local cream,ink,leaf,wood="FFF9DC","3F3026","245B42","86502A"
local function block(parent,name,x,y,w,h,color,radius,class)
    local f=Instance.new(class or "Frame")
    f.Name=name
    f.Position,f.Size=px(x,y),px(w,h)
    f.BorderSizePixel=0
    if color then f.BackgroundColor3=hex(color) else f.BackgroundTransparency=1 end
    if radius then
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,radius)
        c.Parent=f
    end
    f.Parent=parent
    return f
end
local function outline(f,col,width)
    local s=Instance.new("UIStroke")
    s.Color,s.Thickness=hex(col),width
    s.LineJoinMode=Enum.LineJoinMode.Round
    s.Parent=f
    return s
end
local function shade(f,a,b,angle)
    f.BackgroundColor3=Color3.new(1,1,1)
    local g=Instance.new("UIGradient")
    g.Color=ColorSequence.new(hex(a),hex(b))
    g.Rotation=angle or 90
    g.Parent=f
    return g
end
local function prismatic(f)
    local g=shade(f,"FCBDFF","8EE9FF",28)
    local stops={}
    for i,c in ipairs({"FFA2D1","FFE483","B3FBA4","9AF6FC","D6ACFF","FFFFFF"}) do
        table.insert(stops,ColorSequenceKeypoint.new((i-1)/5,hex(c)))
    end
    g.Color=ColorSequence.new(stops)
end
-- Sizes use the same design pixels as the board. Its UIScale handles the viewport once.
-- A size constraint alone cannot size a single-line label with TextScaled disabled.
local typeSize={title=38,plant=32,section=26,action=24,card=23,body=21,caption=19,small=18}
local function label(p,name,x,y,w,h,text,col,size,left)
    local f=block(p,name,x,y,w,h,nil,nil,"TextLabel")
    f.Font=Enum.Font.GothamBold
    f.TextColor3=hex(col)
    f.TextScaled=false
    f.TextWrapped=false
    -- Give small captions and body copy more of their existing slot on a phone.
    if size<=typeSize.body then
        local book=f:FindFirstAncestor("Book")
        if book and book:GetAttribute("CompactText") then
            size=size==typeSize.body and typeSize.card or typeSize.body
        end
    end
    f.TextSize=size
    f.Text=text
    f.TextYAlignment=Enum.TextYAlignment.Center
    f.TextXAlignment=left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    return f
end
local function hit(p,name,fn)
    local f=block(p,name,0,0,0,0,nil,nil,"TextButton")
    f.Size=UDim2.fromScale(1,1)
    f.Text=""
    f.ZIndex=9
    f.AutoButtonColor=false
    f.Activated:Connect(fn)
    return f
end
local palettes={
    green={"A8E646","52AA28","286122","264E1C"},
    jade={"52B896","268263","144D3C",cream},
    tan={"FFF3C3","EBCC85","AE7741","63421F"},
    orange={"FFE371","F69D29","A55C24","633713"},
    grey={"DCDAC0","B9B698","90866F","625E52"},
    red={"FF9267","D4422A","822F29",cream},
}
local function button(p,name,x,y,w,h,title,style,func,size)
    local c=palettes[style]
    local bottom=block(p,name,x,y,w,h,c[3],12)
    outline(bottom,"593B25",1.45)
    local face=block(bottom,"Face",1,1,w-2,h-5,c[1],11)
    shade(face,c[1],c[2])
    block(face,"Glint",9,2,w-18,2,"FFFFFF",2).BackgroundTransparency=.5
    if title~="" then label(face,"Title",4,1,w-10,h-7,title,c[4],size or typeSize.action) end
    if func then
        local b=hit(bottom,"Press",func)
        b.MouseButton1Down:Connect(function() face.Position=px(1,3) end)
        local function up() face.Position=px(1,1) end
        b.MouseButton1Up:Connect(up)
        b.MouseLeave:Connect(up)
    end
    return bottom
end
local function spot(p,x,y,w,h,col,opacity,rotation)
    local s=block(p,"Petal",x,y,w,h,col,math.min(w,h)*.5)
    s.BackgroundTransparency=1-(opacity or 1)
    if rotation then s.Rotation=rotation end
    return s
end
local function sprout(p,x,y,k)
    spot(p,x+15*k,y+9*k,4*k,23*k,"5C8028",1,-6)
    spot(p,x,y+6*k,20*k,11*k,"BCE354",1,34)
    spot(p,x+15*k,y,24*k,13*k,"80C638",1,-38)
    spot(p,x+19*k,y,14*k,4*k,"DBF56C",1,-37)
    spot(p,x+4*k,y+26*k,30*k,8*k,"A76A32")
end
local function corners(p,w,h,col,k)
    for _,sx in ipairs({0,1}) do
        for _,sy in ipairs({0,1}) do
            local function bracket(c,n,m)
                local x,y=sx*w,sy*h
                local d=16*k
                block(p,"Corner",x-sx*d-m,y-sy*n-m,d+2*m,n+2*m,c,n*.5)
                block(p,"Corner",x-sx*n-m,y-sy*d-m,n+2*m,d+2*m,c,n*.5)
            end
            bracket("DD7122",4*k,1.55*k)
            bracket(col,4*k,0)
        end
    end
end
-- A rounded cap and two sloped shoulders form the shield silhouette.
local function badge(p,x,y,h,tier,selected)
    local b=block(p,"Rank"..tier,x,y,h,h)
    local five=tier==5
    local function plate(inset,c,high)
        local w,ht=h*.78-inset*2,h*.9-inset*2
        local left,top=(h-w)*.5,(h-ht)*.5
        local d=ht*.24
        local a=math.atan2(d,w*.5)
        local len=math.sqrt(w*w*.25+d*d)+1
        for _,s in ipairs({-1,1}) do
            local cx=h*.5+s*(w*.25-ht*.166*math.sin(a))
            local cy=top+ht-d*.5-ht*.166*math.cos(a)
            block(b,"Bevel",cx-len*.5,cy-ht*.166,len,ht*.332,c,h*.025).Rotation=-s*math.deg(a)
        end
        local cap=block(b,"Cap",left,top,w,ht*.764,c,h*.096)
        if high then shade(cap,high,c) end
        block(b,"Shoulder",left,top+ht*.645,w,ht*.118,c)
    end
    plate(0,"321E1D")
    plate(h*.036,five and "DC8B18" or "888585",five and "FFF4A5" or "FFFCEE")
    plate(h*.085,five and "724110" or "382D2D",five and "402110" or "544943")
    local n=label(b,"Numeral",0,h*.042,h,h*.73,tostring(tier),five and "FFDC40" or "F8F5ED",math.round(h*.65))
    n.Font=Enum.Font.GothamBlack
    outline(n,"291B1C",math.max(1,h*.035))
    if selected then corners(b,h,h,"FFDB49",h/78) end
    return b
end
local function mark(p,q,x,y,w,h)
    local panel=block(p,"Quality",x,y,w,h,q.edge,h*.38)
    if q.unrated then
        label(panel,"Label",0,0,w,h,q.name,"FFFFFF",h>26 and typeSize.body or typeSize.small)
        return
    end
    if q.prism then prismatic(panel) end
    local stone=block(panel,"Gem",9,h*.5-5,10,10,q.color,2)
    stone.Rotation=45
    label(panel,"Label",23,0,w-27,h,q.name,q.prism and ink or "FFFFFF",h>26 and typeSize.body or typeSize.small)
end
local function skinIcon(p,x,y,i,id)
    if i==1 then sprout(p,x+1,y+2,.78) return end
    if id=="Frost" then
        for j=-1,1 do
            local gem=block(p,"Facet",x+11+8*j,y+3+math.abs(j)*5,11,26,j==1 and "1C3A81" or "D1F9FF",3)
            gem.Rotation=j*32
            outline(gem,"3F86C8",1.5)
            block(gem,"Glint",3,3,2,15,"FFFFFF",1)
        end
        return
    end
    if id=="Double" then
        local white=i==3
        local hat=block(p,"Hat",x+5,y+2,26,21,white and "F8FBFF" or "231C2D",5)
        outline(hat,white and "6576B6" or "21122B",1.1)
        block(p,"Silk",x+5,y+16,26,6,white and "265DCA" or "C02142",2)
        spot(p,x,y+20,36,8,white and "DFE8FF" or "241829")
        spot(p,x+10,y+20,18,2,white and "8DAEFF" or "EBB956")
        return
    end
    if i==3 then
        spot(p,x+3,y+4,31,30,"9D2648")
        spot(p,x+5,y+4,27,26,"FF6D90")
        for j=1,5 do
            local a=j*math.pi*.4
            spot(p,x+16+math.sin(a)*7,y+11+math.cos(a)*7,5,13,"FFF4D7",1,-math.deg(a)+30)
        end
        spot(p,x+15,y+14,7,7,"FFF7ED")
        return
    end
    spot(p,x+6,y+4,28,24,"20755E")
    spot(p,x+14,y+4,17,21,"F5F9DC")
    spot(p,x+16,y+2,7,4,"508942")
    block(p,"Band",x+6,y+17,29,7,"409A69",3)
    spot(p,x-2,y+20,26,7,"235D47",1,-14)
    spot(p,x-2,y+19,26,4,"AFEBBF",1,-14)
    spot(p,x+23,y+13,6,6,"65B64A")
end
-- Layered paper landscape behind a real 3D specimen. Nothing is parented to Workspace.
local function landscape(p,w,h)
    local sky=block(p,"Greenhouse",0,0,w,h,"BCECEF",17)
    shade(sky,"85D8E9","FFF4BC")
    local function cloud(x,y,k)
        spot(sky,x,y,76*k,15*k,"FFFCE9",.87)
        spot(sky,x+13*k,y-10*k,32*k,23*k,"FFFCE9",.87)
        spot(sky,x+30*k,y-18*k,35*k,31*k,"FFFCE9",.87)
    end
    cloud(20,51,.81)
    cloud(w-103,39,1.04)
    local bank=block(sky,"Meadow",0,h-84,w,84)
    bank.ClipsDescendants=true
    spot(bank,-33,13,w*.54,111,"96CC64")
    spot(bank,w*.39,1,w*.76,122,"A8D959")
    spot(bank,-97,37,w+187,85,"76BA4A")
    spot(bank,-48,46,w+104,93,"ACD94F")
    block(bank,"Earth",0,78,w,6,"75A439")
    for j=1,11 do
        local x=15+(j*79)%(w-40)
        local y=39+(j*13)%34
        spot(bank,x,y,5,12,"538F37",.65,-37)
        spot(bank,x+6,y+1,4,9,"538F37",.65,30)
        if j%3==0 then
            spot(bank,x-3,y-2,13,6,"FFFAEA")
            spot(bank,x+1,y-6,6,13,"FFFAEA")
            spot(bank,x+1,y-2,5,5,"FFB525")
        end
    end
    return sky
end
local function aura(parent,cx,cy,q)
    local petals={}
    local r=70+q.range*6
    for i=1,8 do
        local d=2*r*(1.1-.074*i)
        local layer=spot(parent,cx-d*.5,cy-d*.5,d,d,q.color,.04+.089*q.light)
        if q.prism then prismatic(layer) end
    end
    for i=1,q.sparks do
        local s=6+q.light*4
        local a=block(parent,"Spark"..i,0,0,s,s)
        local horizontal=spot(a,-.45*s,.325*s,1.9*s,.35*s,q.color)
        local vertical=spot(a,.325*s,-.45*s,.35*s,1.9*s,q.color)
        block(a,"Core",.25*s,.25*s,.5*s,.5*s,"FFFFFF",2).Rotation=45
        petals[i]={a,horizontal,vertical}
    end
    return function(t)
        for i,s in ipairs(petals) do
            local phase=(i*.618+t*.26)%1
            local x=math.sin(i*1.76+t*.96)*13+(i%2==1 and -1 or 1)*(79+15*math.cos(i*.71))
            s[1].Position=px(cx+x,cy+68-146*phase)
            s[1].Rotation=12*math.sin(t*2.5+i)
            s[2].BackgroundTransparency=.7-.7*math.sin(phase*math.pi)
            s[3].BackgroundTransparency=s[2].BackgroundTransparency
            if q.prism then
                s[2].BackgroundColor3=Color3.fromHSV((i*.1+t*.2)%1,.46,1)
                s[3].BackgroundColor3=s[2].BackgroundColor3
            end
        end
    end
end
local function specimen(parent,id,look,x,y,w,h,stage)
    local frame=block(parent,"Plant",x,y,w,h)
    local window,model=Garden.portrait(frame,id,false,look.skin,look.form)
    if stage and Book.quality[id]~=0 then
        local q=Book.grades[Book.quality[id]]
        window.LightColor=hex("FFF4DD"):Lerp(hex(q.color),.09+.17*q.light)
        window.Ambient=window.Ambient:Lerp(hex(q.color),.055+.144*q.light)
    end
    return window,model
end
local function packet(parent,id,row,x,y,w,h,selected,choose)
    local q=Book.grades[Book.quality[id]]
    local look=Book.look(row)
    local small=h<160
    local f=block(parent,"Card_"..id,x,y,w,h,q.edge,14)
    outline(f,selected and "E88326" or "805733",selected and 4 or 1.5)
    local face=block(f,"Packet",4,4,w-8,h-11,q.wash,11)
    shade(face,"FFFDE5",q.wash)
    if q.prism then prismatic(face) end
    local base=small and 32 or 43
    local mid=h-base
    if row and not small then
        local tier=Book.rank(row.xp)
        local progress=Book.progress(row.xp)
        local track=block(f,"Experience",16,mid-16,w-32,10,"674D39",5)
        if progress>0 then
            local fill=block(track,"Fill",2,2,math.max(5,(w-36)*progress),6,"B5EC4B",3)
            shade(fill,tier==5 and "FFF48A" or "D7FF78",tier==5 and "FFB022" or "6ACA39")
        end
    end
    specimen(f,id,look,5,small and 2 or 16,w-10,mid-(small and 5 or 28))
    local ribbon=block(f,"NamePlate",4,mid,w-8,base-5,q.edge,8)
    label(ribbon,"Species",0,1,w-8,base-7,Rules.plants[id].name,"FFFFF3",small and typeSize.body or typeSize.card)
    mark(f,q,7,7,q.prism and 84 or 50,24)
    if row then
        badge(f,w-44,4,41,Book.rank(row.xp),false)
    else
        local lock=block(f,"Preview",w-65,7,58,24,"574D44",7)
        label(lock,"Hint",1,0,56,24,"未拥有",cream,typeSize.small)
    end
    if selected then corners(f,w,h,"FFF38A",1.16) end
    hit(f,"Select",choose)
end
local function legend(p,w,y)
    local stride=(w-48)/6
    for i,q in ipairs(Book.grades) do
        local x=17+(i-1)*stride
        local stone=block(p,"Gem"..i,x+7,y+8,17,17,q.color,4)
        stone.Rotation=45
        outline(stone,q.edge,1.8)
        if q.prism then prismatic(stone) end
        spot(stone,3,3,7,4,"FFFFFF",.77)
        label(p,"Grade"..i,x+30,y-1,stride-(q.prism and 8 or 26),34,q.name,ink,typeSize.small,true)
    end
end
local function bare(parent,w,h,openAtlas)
    local y=h>400 and h*.45 or h*.4
    local size=h>400 and 1 or .68
    local cx=w*.5
    spot(parent,cx-100*size,y+38*size,200*size,24*size,"A3733D",.21)
    local pot=block(parent,"Planter",cx-50*size,y-15*size,100*size,65*size,"BF6230",18*size)
    shade(pot,"F39952","BA5A2A")
    local rim=block(parent,"Rim",cx-62*size,y-32*size,124*size,29*size,"F6AE62",9)
    outline(rim,"954924",3*size)
    sprout(parent,cx-48*size,y-93*size,2.46*size)
    label(parent,"EmptyTitle",16,y+67*size,w-32,36,"还没有获得植物",wood,typeSize.section)
    label(parent,"EmptyHint",18,y+105*size+(size<1 and 9 or 0),w-36,28,"获得后即可在这里管理阶级与皮肤",wood,typeSize.body)
    button(parent,"Browse",cx-93,y+152*size+(size<1 and 18 or 0),186,49,"浏览植物图鉴","green",openAtlas)
end
local function effectSwitch(foot,x,name,title,key,chosen,opts,unavailable)
    local on=chosen[key]
    label(foot,name.."Label",x,5,134,30,title,unavailable and wood or ink,typeSize.body)
    local switch=block(foot,name,x+21,36,92,40,unavailable and "DDC99E" or on and "31844D" or "897460",20)
    outline(switch,unavailable and "B69B6B" or on and "205D39" or "625037",2)
    if unavailable then
        label(switch,"State",0,0,92,40,unavailable,wood,typeSize.small)
        return
    end
    spot(switch,on and 56 or 4,4,32,32,"FFFAE4")
    label(switch,"State",on and 5 or 39,0,48,40,on and "开" or "关",cream,typeSize.body)
    local toggle=hit(switch,"Toggle",function() opts.edit(key,not on) end)
    toggle.Position,toggle.Size=px(-20,-31),px(132,77)
end
local function detailPanel(p,id,row,chosen,opts)
    -- The saved record, unlocked rank and current preview are intentionally distinct.
    local q=Book.grades[Book.quality[id]]
    local level=row and Book.rank(row.xp) or 0
    local rank=chosen.tier==0 and math.max(1,level) or chosen.tier
    local sweet=id=="Pea" and chosen.skin==3
    local forms=Book.palettes(id,chosen.skin)
    local special=Book.hasSkinEffects(id,chosen.skin)
    local dressed=special and chosen.skinEffects
    local look={skin=chosen.skin,tier=rank,effects=chosen.effects,form=chosen.form}
    local skins=Book.skins(id)
    local skinLocked=not Book.available(id,row,chosen.skin)
    local locked=rank>level or skinLocked
    local changed=row and (row.skin~=chosen.skin or row.tier~=chosen.tier or row.effects~=chosen.effects
        or (row.skinEffects~=false)~=chosen.skinEffects or forms and row.form~=chosen.form)
    local sky=landscape(p,610,238)
    local sparkle=opts.glow and not q.unrated and aura(sky,143,117,q)
    spot(sky,44,193,206,27,"47712B",.46)
    spot(sky,54,195,183,17,"AEF160",.75)
    local window,model=specimen(sky,id,look,3,0,284,forms and 193 or 214,opts.glow)
    local twin=id=="Double"
    local torch=id=="Torch"
    local snow=id=="Frost"
    local available=id=="Pea" or twin or torch or snow
    local active=available and rank==5 and look.effects
    local play
    local round=chosen.sampleRound or 1
    local ace=twin and (chosen.skin==2 or chosen.skin==3)
    local cape=ace and require(Storage:WaitForChild("AceWear")).preview(model,chosen.skin)
    local doubleFX=ace and dressed and require(Storage:WaitForChild("AceCards")) or twin and active and require(Storage:WaitForChild("DoubleFive"))
    if doubleFX then play=doubleFX.preview(window,round,active,chosen.skin)
    elseif sweet and dressed then play=Candy.preview(window,model,chosen.form,active,chosen.salvo,chosen.morph)
    elseif snow and (active or dressed) then
        play=require(Storage:WaitForChild("GardenFX")).frostPreview(window,model,chosen.salvo,dressed and chosen.form or nil,active)
    elseif torch and active then play=require(Storage:WaitForChild("GardenFX")).torchPreview(window,model,chosen.salvo)
    elseif active then play=PeaFive.preview(window,model,chosen.salvo) end
    local info=block(sky,"Tag",290,16,302,203,"FFF6CE",16)
    outline(info,"88663C",2.5)
    label(info,"Species",17,9,182,42,Rules.plants[id].name,leaf,typeSize.plant,true)
    mark(info,q,q.prism and 197 or 221,16,q.prism and 91 or 65,31)
    label(info,"Earned",17,55,130,29,row and "经验等级 "..level.."阶" or "图鉴预览",ink,typeSize.body,true)
    local cap=level==5
    local xp=not row and "未拥有" or cap and row.xp.." · 满阶" or
        (row.xp-Book.steps[level]).." / "..(Book.steps[level+1]-Book.steps[level])
    label(info,"XP",151,55,135,29,xp,wood,typeSize.body).TextXAlignment=Enum.TextXAlignment.Right
    local meter=block(info,"Track",16,91,270,17,"805630",9)
    local fill=row and Book.progress(row.xp) or 0
    local inside=block(meter,"Bed",3,3,264,11,"543C2C",6)
    if fill>0 then
        local bar=block(inside,"Progress",0,0,math.max(6,264*fill),11,"B6E94F",6)
        shade(bar,cap and "FFF574" or "D6FD65",cap and "F6931C" or "58AC22")
    end
    local saved=row and Book.look(row)
    local attached=saved and ("已携带 "..saved.tier.."阶  ·  "..(id=="Pea" and saved.skin==3 and (Book.forms[saved.form or 1].name.."糖果") or snow and saved.skin==2 and Book.frostForms[saved.form or 1].name.." · 霜羽" or skins[saved.skin])) or "未拥有  ·  仅可预览"
    label(info,"Loadout",17,117,270,32,attached,wood,typeSize.body,true)
    local description=not row and "可试览阶级与皮肤" or cap and "五阶特效待开放" or
        "总经验 "..row.xp.."  ·  还差 "..(Book.steps[level+1]-row.xp).." 升阶"
    if doubleFX then
        local names=ace and dressed and chosen.skin==3 and doubleFX.lightLabels or doubleFX.labels
        label(info,"Description",12,152,135,37,names[round],leaf,typeSize.body,true)
        button(info,"PreviewMode",148,149,138,42,"切换预览","jade",function()
            opts.edit("sampleRound",round%#doubleFX.labels+1)
        end,typeSize.caption)
    elseif (active or dressed) and snow then
        local title=chosen.salvo and "极光冰锥" or "流光冰棱"
        if dressed then
            title=(chosen.form==2 and "夜霜" or "银霜")..(chosen.salvo and "冰锥" or active and "冰棱" or "冰珠")
        end
        label(info,"Description",12,152,135,37,title,"165492",typeSize.body,true)
        button(info,"PreviewMode",148,149,138,42,chosen.salvo and "查看冰棱" or "查看冰锥","jade",
            function() opts.edit("salvo",not chosen.salvo) end,typeSize.caption)
    elseif active and torch then
        label(info,"Description",12,152,135,37,chosen.salvo and "苍焰飞龙" or "苍焰龙息","164B99",typeSize.body,true)
        button(info,"PreviewMode",148,149,138,42,chosen.salvo and "查看龙息" or "查看飞龙","jade",
            function() opts.edit("salvo",not chosen.salvo) end,typeSize.caption)
    elseif active or dressed then
        local mode=dressed and (chosen.salvo and "风车大糖果" or active and "螺旋糖球" or "水果糖珠") or (chosen.salvo and "军帽齐射" or "荧光豌豆")
        label(info,"Description",12,152,135,37,mode,dressed and "B0204E" or leaf,typeSize.body,true)
        button(info,"PreviewMode",148,149,138,42,chosen.salvo and "查看普攻" or "预览大招","jade",
            function() opts.edit("salvo",not chosen.salvo) end,typeSize.caption)
    else
        if special and not dressed then
            description="保留装扮 · 原生攻击特效"
        elseif available and cap then
            description=look.effects and (snow and "携带五阶可开启流光冰棱" or torch and "携带五阶可开启苍焰特效" or twin and "携带五阶可开启元素弹特效" or "携带五阶可开启荧光豌豆") or "五阶特效已关闭"
        end
        label(info,"Description",17,155,270,30,description,leaf,typeSize.caption,true)
    end
    local caption=not row and "图鉴预览" or locked and "未解锁 · 预览" or changed and "搭配预览" or "当前搭配"
    if forms then
        local stride=279/#forms
        for i,form in ipairs(forms) do
            local selected=i==chosen.form
            local b=button(sky,"Form"..i,8+(i-1)*stride,192,stride-4,41,"",selected and "orange" or "tan",function() opts.edit("form",i) end)
            local pearl=spot(b,8,9,18,18,form.color)
            outline(pearl,form.edge,1.4)
            spot(b,12,12,6,5,"FFFFFF")
            label(b,"Fruit",28,0,stride-37,36,form.name,ink,typeSize.caption)
            if selected then b.UIStroke.Color=hex(form.edge) b.UIStroke.Thickness=3 end
        end
    else
        local plate=block(sky,"Caption",51,198,188,32,"214F36",11)
        label(plate,"Preview",2,1,184,30,caption.."  ·  "..rank.."阶","FFFBDB",typeSize.caption)
    end

    label(p,"TierTitle",21,251,125,36,"携带阶级",ink,typeSize.section,true)
    local hint=skinLocked and row and ("未拥有"..skins[chosen.skin]) or rank>level and row and
        ("还差 "..(Book.steps[rank]-row.xp).." 经验") or opts.message or
        (row and (chosen.tier==0 and "升级后自动跟随" or "固定携带 "..rank.." 阶") or "点击徽章试览")
    label(p,"TierHint",153,251,266,35,hint,locked and "A05026" or leaf,typeSize.body)
    if row then
        button(p,"Follow",436,247,151,43,chosen.tier==0 and "跟随最高  ✓" or "跟随最高",
            chosen.tier==0 and "green" or "tan",function() opts.edit("tier",0) end,typeSize.body)
    end
    for n=1,5 do
        local x=38+(n-1)*114
        local b=badge(p,x,300,78,n,n==rank)
        if row then
            local status=n>level and "未解锁" or n==saved.tier and "已携带" or "可携带"
            local c=n>level and "886F5B" or n==saved.tier and leaf or "675331"
            label(b,"State",-11,78,100,26,status,c,typeSize.small)
        end
        hit(b,"Pick",function() opts.edit("tier",n) end)
    end
    block(p,"Divider",20,407,570,2,"E0BF83",1)
    label(p,"SkinsTitle",9,417,79,34,"皮肤",ink,typeSize.section,true)
    local rarityStrip=block(p,"SkinGrades",10,454,78,18,nil)
    for n,g in ipairs(Book.skinGrades) do
        local gem=block(rarityStrip,"Grade"..n,(n-1)*15+2,2,10,10,g.color,2)
        gem.Rotation=45
        outline(gem,g.edge,1.2)
        if g.prism then prismatic(gem) end
    end
    for i,name in ipairs(skins) do
        local on=chosen.skin==i
        local g=Book.skinGrade(id,i)
        local width=#skins==1 and 200 or 161
        local b=button(p,"Skin"..i,88+(i-1)*171,416,width,66,"",on and "orange" or "tan",function()
            opts.edit("skin",i)
        end)
        b.UIStroke.Color=hex(g.edge)
        b.UIStroke.Thickness=on and 3.2 or 1.7
        skinIcon(b,5,14,i,id)
        label(b,"SkinName",43,1,width-47,31,name,g.prism and "52255D" or ink,typeSize.body)
        local chipWidth=g.prism and 44 or 32
        local left=g.prism and 42 or 48
        local chip=block(b,"Rarity",left,34,chipWidth,23,g.prism and "FFFFFF" or g.edge,7)
        if g.prism then
            prismatic(chip)
            outline(chip,g.edge,1.3)
        end
        label(chip,"Name",0,0,chipWidth,23,g.name,g.prism and "3D244E" or "FFFFFF",typeSize.small)
        local wear=not Book.available(id,row,i) and "仅预览" or row and row.skin==i and "已穿戴" or on and "已选择" or "可穿戴"
        local wearX=left+chipWidth+1
        label(b,"Wearing",wearX,31,width-wearX-3,29,wear,wood,typeSize.small)
    end
    if #skins==1 then
        label(p,"Default",315,425,260,44,"当前仅有原生外观","775836",typeSize.caption)
    end
    local foot=block(p,"Controls",12,490,586,86,"E9CE91",13)
    block(foot,"Inner",2,3,582,81,"F6E5B1",12)
    effectSwitch(foot,5,"Effects","五阶特效","effects",chosen,opts,not available and "待开放" or rank<5 and "需五阶" or nil)
    block(foot,"Divider",142,13,2,60,"DFC487",1)
    effectSwitch(foot,147,"SkinEffects","装扮特效","skinEffects",chosen,opts,not special and "无专属" or nil)
    if not row then
        button(foot,"Locked",344,14,226,57,"未拥有 · 仅预览","grey",nil,typeSize.body)
    else
        local enabled=not locked and not opts.pending
        if opts.demo then
            button(foot,"Try",292,14,131,57,changed and "保存试战" or "试战",enabled and "jade" or "grey",
                enabled and function() opts.save(true) end or nil,typeSize.action)
        end
        local content=skinLocked and "未拥有皮肤" or locked and "阶级未解锁" or opts.pending and "正在保存" or changed and "保存搭配" or "已穿戴"
        button(foot,"Save",opts.demo and 434 or 326,14,opts.demo and 139 or 244,57,content,
            enabled and changed and "green" or "grey",enabled and changed and function() opts.save(false) end or nil,typeSize.action)
    end
    return function(t)
        if sparkle then sparkle(t) end
        if cape then cape(t) end
        if play then play(t) end
    end
end

function Bag.attach(gui,emit,focus)
    local ui={}
    local scene=Instance.new("ScreenGui")
    scene.Name,scene.DisplayOrder,scene.ResetOnSpawn="PlantInventory",gui.DisplayOrder+5,false
    scene.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    scene.Parent=gui.Parent
    local entry=block(scene,"OpenBag",0,0,0,0,"1C553F",11)
    outline(entry,"F2D587",2)
    shade(entry,"45885B","164839")
    local entryText=label(entry,"Label",0,0,0,0,"植物背包",cream,typeSize.action)
    entryText.Position,entryText.Size=UDim2.fromScale(.04,.02),UDim2.fromScale(.92,.95)
    -- This shortcut is outside the scaled book. Size it to the available HUD slot.
    local function sizeShortcut()
        local area=entryText.AbsoluteSize
        local units=entryText.Text=="植物背包" and 4.2 or 5.8
        entryText.TextSize=math.clamp(math.floor(math.min(area.Y*.62,area.X/units)),8,28)
    end
    entryText:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeShortcut)
    entry.Visible=false
    local scrim=block(scene,"Curtain",0,0,0,0,"11251F")
    scrim.Size=UDim2.fromScale(1,1)
    scrim.Visible,scrim.Active,scrim.BackgroundTransparency=false,true,.19
    scrim.ZIndex=2
    local board=block(scrim,"Book",0,0,0,0)
    board.AnchorPoint,board.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
    local zoom=Instance.new("UIScale")
    zoom.Parent=board
    local owned,choice={},{}
    local id,all,glow,demo,autoDemo,seenDemo=nil,false,true,false,false,false
    local tall,pending,launch,feedback,allowed,phase,untilAt,clock,canTry
    local surface,detail,animate
    local paint,refresh,open,close,save
    local waitingSuit
    local function selectPlant(key)
        id=key
        local r=owned[id]
        choice={tier=r and r.tier or 1,form=r and r.form or 1,skin=r and r.skin or 1,
            effects=not r or r.effects,skinEffects=not r or r.skinEffects~=false}
        feedback=nil
    end
    local function first()
        for _,key in ipairs(Book.order) do
            if all or owned[key] then return key end
        end
        return Book.order[1]
    end
    local function tab(flag)
        if pending then return end
        all=flag
        selectPlant((all or owned[id]) and id or first())
        paint()
    end
    local function resize()
        local sz=scrim.AbsoluteSize
        local portrait=sz.X<sz.Y*1.04
        local w,h=portrait and 646 or 1140,portrait and 1080 or 688
        zoom.Scale=math.max(.05,math.min((sz.X-16)/w,(sz.Y-16)/h,1.48))
        board.Size=px(w,h)
        local compact=zoom.Scale<.70
        if portrait~=tall or compact~=board:GetAttribute("CompactText") then
            board:SetAttribute("CompactText",compact)
            tall=portrait
            if scrim.Visible then paint() end
        end
    end
    refresh=function()
        animate=nil
        if not scrim.Visible then return end
        detail:ClearAllChildren()
        animate=detailPanel(detail,id,owned[id],choice,{
            glow=glow,pending=pending,demo=demo and canTry,
            edit=function(key,v)
                if pending then return end
                if key=="sampleRound" then
                    choice.sampleRound=v
                    refresh()
                    return
                end
                if key~="salvo" and key~="form" then choice.salvo=false end
                choice.morph=key=="form" and choice.form~=v
                choice[key]=v
                choice.dirty=true
                feedback=nil
                refresh()
                choice.morph=nil
            end,
            save=save,message=feedback,
        })
        waitingSuit=nil
        if id=="Double" and choice.skin>1 then
            local formal=require(Storage:WaitForChild("AceWear"))
            if not formal.readyFor(choice.skin) then waitingSuit=formal end
        end
        animate(Display.reduce and 0 or os.clock())
    end
    paint=function()
        animate=nil
        if surface then surface:Destroy() end
        local w,h=board.Size.X.Offset,board.Size.Y.Offset
        surface=block(board,"Binding",0,0,w,h,"3D271E",26)
        outline(surface,"271C17",3)
        local surround=block(surface,"Oak",4,4,w-8,h-13,"B57236",23)
        shade(surround,"E8AC56","855432")
        outline(surround,"FFC879",2)
        local header=block(surface,"Header",12,11,w-24,62,"22513D",16)
        shade(header,"397D57","1F523D")
        outline(header,"513620",2)
        sprout(header,19,13,1.06)
        label(header,"Title",69,5,154,52,"植物背包","FFF5B3",typeSize.title,true)
        if demo then
            local stamp=block(header,"Demo",tall and 225 or 246,13,115,35,"F8CE66",9)
            label(stamp,"Title",0,0,115,35,"测试全解锁","6B411A",typeSize.caption)
        end
        clock=label(header,"Timer",tall and 317 or 378,9,tall and 69 or 256,44,"",cream,typeSize.body)
        button(header,"Glow",w-255,9,150,45,glow and "品质光效  开" or "品质光效  关",
            glow and "green" or "tan",function()
                glow=not glow
                paint()
            end,typeSize.body)
        button(header,"Close",w-87,7,50,48,"×","red",close,36)
        local lw,lh=tall and 610 or 478,tall and 382 or 584
        local left=block(surface,"Collection",18,83,lw,lh,"F3D89E",16)
        outline(left,"714327",3)
        shade(left,"FCEABE","F0D194")
        local right=block(surface,"Detail",tall and 18 or 512,tall and 476 or 83,610,584,"FFF1C2",16)
        outline(right,"714327",3)
        detail=block(right,"Content",0,0,610,584)
        local count,items=0,{}
        for _,key in ipairs(Book.order) do
            if owned[key] then count=count+1 end
            if all or owned[key] then table.insert(items,key) end
        end
        -- Page follows the selected card, including after a resize, save, or reopening the bag.
        local perPage=6
        local pages=math.ceil(#items/perPage)
        local page=math.ceil((table.find(items,id) or 1)/perPage)
        local tabWidth=pages>1 and (lw-186)*.5 or (lw-40)*.5
        local function pickTab(caption,flag,x)
            local chosen=all==flag
            button(left,flag and "Atlas" or "Owned",x,13,tabWidth,47,caption,
                chosen and "jade" or "tan",function() tab(flag) end,pages>1 and typeSize.body or typeSize.action)
        end
        pickTab("已拥有  "..count,false,13)
        pickTab((pages>1 and "图鉴  " or "植物图鉴  ")..#Book.order,true,13+tabWidth+(pages>1 and 8 or 14))
        if pages>1 then
            local function arrow(name,x,caption,delta)
                local start=(page+delta-1)*perPage+1
                local key=items[start]
                button(left,name,x,13,42,47,caption,key and "jade" or "grey",key and function()
                    if pending then return end
                    selectPlant(key)
                    paint()
                end or nil,31)
            end
            arrow("PrevPage",lw-157,"‹",-1)
            label(left,"Page",lw-115,13,60,44,page.." / "..pages,wood,typeSize.caption)
            arrow("NextPage",lw-55,"›",1)
        end
        if #items==0 then
            bare(left,lw,lh,function() tab(true) end)
        else
            local cw,ch=(lw-54)/3,tall and 116 or 211
            local start=(page-1)*perPage+1
            for i=start,math.min(#items,start+perPage-1) do
                local key,n=items[i],i-start
                local x,y=15+n%3*(cw+12),77+math.floor(n/3)*(ch+14)
                packet(left,key,owned[key],x,y,cw,ch,id==key,function()
                    if pending or key==id then return end
                    selectPlant(key)
                    paint()
                end)
            end
        end
        block(left,"Divider",14,lh-52,lw-28,2,"C39B61",1)
        legend(left,lw,lh-43)
        refresh()
    end
    close=function()
        if not scrim.Visible then return end
        scrim.Visible=false
        entry.Visible=allowed
        animate=nil
        clock=nil
        if surface then surface:Destroy() surface=nil end
        focus(false)
    end
    open=function()
        if not allowed or scrim.Visible then return end
        resize()
        all=false
        selectPlant((id and owned[id] and id) or first())
        entry.Visible,scrim.Visible=false,true
        focus(true)
        paint()
    end
    save=function(test)
        if pending or not owned[id] then return end
        pending,launch=true,test
        emit("bagSave",{id=id,tier=choice.tier,skin=choice.skin,effects=choice.effects,skinEffects=choice.skinEffects,
            form=Book.palettes(id,choice.skin) and choice.form or nil})
        refresh()
    end
    local function startDemo()
        if allowed and autoDemo then autoDemo,seenDemo=false,true open() end
    end
    function ui.receive(v)
        owned,demo=v.owned or {},v.demo==true
        local snow=owned.Frost and Book.look(owned.Frost)
        if snow and snow.skin==2 then
            local cast=require(Storage:WaitForChild("GardenCast"))
            cast.winter(snow.form)
            cast.winter(3-snow.form)
            if snow.skinEffects then
                local effects=require(Storage:WaitForChild("GardenFX"))
                effects.prepare("Dawn")
                effects.prepare("Night")
            end
        end
        if snow and snow.tier==5 and snow.effects then
            require(Storage:WaitForChild("GardenFX")).prepare("FrostFive")
        end
        local torch=owned.Torch and Book.look(owned.Torch)
        if torch and torch.tier==5 and torch.effects then
            require(Storage:WaitForChild("GardenFX")).prepare("AzureTorch")
        end
        autoDemo=demo and v.openBag==true and not seenDemo
        local run=pending and launch and v.saved and demo and scrim.Visible
        if v.saved~=nil then pending,launch=nil,nil end
        if run then
            close()
            emit("bagTry",id)
            return
        end
        if scrim.Visible then
            -- A late sync may arrive while the player is trying on a skin.
            local keep=choice.dirty and v.saved==nil and owned[id]
            if not owned[id] and not all then id=first() end
            if not keep then selectPlant(id) end
            if v.saved~=nil then feedback=v.saved and "搭配已保存" or "未保存，请重新选择" end
            paint()
        end
        startDemo()
    end
    function ui.sync(v,inGarden)
        phase,untilAt=v.phase,v.untilAt
        canTry=phase=="house" or phase=="garden" or (phase=="choose" and v.practice)
        allowed=inGarden or (phase=="choose" and v.season~=nil and v.season.stage=="team" and not v.locked)
        if not allowed then close() end
        entry.Visible=allowed and not scrim.Visible
        if allowed then
            entry.Position=inGarden and UDim2.fromScale(.018,.183) or UDim2.fromScale(.156,.015)
            entry.Size=inGarden and UDim2.fromScale(.163,.073) or UDim2.fromScale(.14,.073)
            entryText.Text=(inGarden and Input.KeyboardEnabled) and "植物背包  [B]" or "植物背包"
            sizeShortcut()
        end
        startDemo()
    end
    function ui.isOpen() return scrim.Visible end
    function ui.input(e,used)
        if not used and not Input:GetFocusedTextBox() and e.KeyCode==Enum.KeyCode.B and allowed then
            if scrim.Visible then close() else open() end
            return true
        end
        if scrim.Visible then
            if e.KeyCode==Enum.KeyCode.Escape or e.KeyCode==Enum.KeyCode.ButtonB then close() end
            return true
        end
        return false
    end
    hit(entry,"Press",open)
    scrim:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    Run.RenderStepped:Connect(function()
        if not scrim.Visible then return end
        if waitingSuit and waitingSuit.readyFor(choice.skin) then refresh() end
        if clock then
            local seconds=untilAt and math.max(0,math.ceil(untilAt-workspace:GetServerTimeNow()))
            clock.Text=seconds and ((tall and "" or "选队剩余  ")..seconds.." 秒") or ""
        end
        if animate and not Display.reduce then animate(os.clock()) end
    end)
    return ui
end
return Bag
