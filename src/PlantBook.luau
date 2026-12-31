-- The catalogue describes species. Nothing in it grants a plant.
local Book = {}
Book.order = {"Pea","Melon","Double","Nut","Husk","Torch","Frost","FirePea"}
Book.quality = {Pea=1,Melon=2,Double=4,Nut=3,Husk=4,Torch=5,Frost=5,FirePea=4}
-- Core colour, deep border, warm paper tint, light power, range and spark count.
Book.grades = {
    {name="白",color="FFFFFF",edge="687987",wash="EAF1F0",light=.24,range=4.0,sparks=2},
    {name="绿",color="9AF864",edge="3B8138",wash="E0F6B6",light=.39,range=4.6,sparks=3},
    {name="蓝",color="6BDDFF",edge="2868AA",wash="D3F1FF",light=.56,range=5.1,sparks=4},
    {name="紫",color="D7A0FF",edge="8045AD",wash="F3DBFF",light=.76,range=5.6,sparks=5},
    {name="橙",color="FFB135",edge="B75518",wash="FFE4AA",light=1.02,range=6.1,sparks=6},
    {name="棱彩",color="FFFFFF",edge="7865AD",wash="FFF5FA",light=1.32,range=6.6,sparks=8,prism=true},
}
-- Keep a neutral badge for ungraded test species.
Book.grades[0]={name="待定",edge="486D68",color="D6E3DB",wash="DAE7DD",light=0,range=0,sparks=0,unrated=true}
local rules=script and require(script.Parent:WaitForChild("Combat"))
if rules and rules.testRoster then
    for _,id in ipairs(rules.order) do
        if Book.quality[id]==nil then
            table.insert(Book.order,id)
            Book.quality[id]=0
        end
    end
end
-- A cap is an outfit for Pea, never a separate fighter or starting item.
local natural={"原生"}
-- Outfit rarity and plant quality are separate. A flavour is one outfit's
-- saved colour, never another roster entry or another unlock.
Book.skinGrades={
    {name="白",color="F7F7EB",edge="657275"},
    {name="蓝",color="75CAFF",edge="2465A9"},
    {name="橙",color="FFB34B",edge="AB500D"},
    {name="红",color="FF6579",edge="B12045"},
    {name="棱彩",color="FFF1FF",edge="8352AF",prism=true},
}
Book.forms={
    {name="草莓",color="FF6694",edge="AC2151"},
    {name="薄荷",color="56E69E",edge="087753"},
    {name="蓝莓",color="63BEFF",edge="2356AC"},
}
Book.frostForms={
    {name="白昼",color="D4F6FF",edge="337BB7"},
    {name="永夜",color="80B8FF",edge="182C68"},
}
local frostOutfits={"原生","永夜白昼"}
function Book.palettes(id,skin)
    if id=="Frost" and skin==2 then return Book.frostForms end
    if id=="Pea" and skin==3 then return Book.forms end
end
local doubleOutfits={"原生","王牌绅士 K","王牌绅士 A"}
local doubleKeys={[2]="AceDouble",[3]="AceDoubleA"}
local peaOutfits={"原生","棒球帽","糖果派对"}
function Book.skinGrade(id,index)
    if id=="Double" and doubleKeys[index] then return Book.skinGrades[4] end
    return Book.skinGrades[Book.palettes(id,index) and 5 or 1]
end
function Book.skins(id)
    return id=="Frost" and frostOutfits or id=="Pea" and peaOutfits or id=="Double" and doubleOutfits or natural
end
function Book.hasSkinEffects(id,skin)
    return Book.palettes(id,skin)~=nil or id=="Double" and doubleKeys[skin]~=nil
end
function Book.available(id,r,index)
    if index==1 then return true end
    if not r or type(r.skins)~="table" then return false end
    if id=="Double" then return doubleKeys[index]~=nil and r.skins[doubleKeys[index]]==true end
    if id=="Frost" then return index==2 and r.skins.FrostSwan==true end
    if id~="Pea" then return false end
    return index==2 and r.skins.PeaCap==true or index==3 and r.skins.PeaCandy==true
end
Book.steps = {0,100,250,450,700}
Book.participation,Book.victory = 20,10
local function integer(v,lo,hi)
    return type(v)=="number" and v>=lo and v<=hi and v%1==0
end
function Book.rank(xp)
    for tier=#Book.steps,2,-1 do
        if xp>=Book.steps[tier] then return tier end
    end
    return 1
end
function Book.progress(xp)
    local tier=Book.rank(xp)
    if tier==#Book.steps then return 1 end
    return (xp-Book.steps[tier])/(Book.steps[tier+1]-Book.steps[tier])
end
-- tier 0 follows the highest unlocked rank. A lower loadout never reduces XP.
function Book.read(data,id)
    local r=type(data)=="table" and data or {}
    local xp=integer(r.xp,0,math.huge) and math.min(r.xp,Book.steps[5]) or 0
    local skins={}
    if id=="Double" then
        for index,key in pairs(doubleKeys) do
            if Book.available(id,r,index) then skins[key]=true end
        end
    elseif id=="Frost" and Book.available(id,r,2) then
        skins.FrostSwan=true
    elseif id=="Pea" then
        if Book.available(id,r,2) then skins.PeaCap=true end
        if Book.available(id,r,3) then skins.PeaCandy=true end
    end
    return {xp=xp,tier=integer(r.tier,0,Book.rank(xp)) and r.tier or 0,skins=skins,
        form=(skins.PeaCandy or skins.FrostSwan) and integer(r.form,1,skins.FrostSwan and 2 or #Book.forms) and r.form or 1,
        skin=Book.available(id,r,r.skin) and r.skin or 1,effects=r.effects~=false,skinEffects=r.skinEffects~=false}
end
function Book.look(row)
    if not row then return {tier=1,skin=1,effects=true,skinEffects=true} end
    return {tier=row.tier==0 and Book.rank(row.xp) or row.tier,skin=row.skin,effects=row.effects,
        skinEffects=row.skinEffects~=false,
        form=row.skins and (row.skin==3 and row.skins.PeaCandy or row.skin==2 and row.skins.FrostSwan) and row.form or nil}
end
function Book.configure(records,v)
    if type(v)~="table" or type(v.id)~="string" or not Book.quality[v.id] then return false end
    local r=records and records[v.id]
    if not r or not integer(v.tier,0,Book.rank(r.xp)) or not Book.available(v.id,r,v.skin)
        or type(v.effects)~="boolean" then return false end
    local options=Book.palettes(v.id,v.skin)
    if v.form~=nil and not integer(v.form,1,options and #options or #Book.forms) then return false end
    -- Older clients omit this field. Keep any saved preference in that case.
    if v.skinEffects~=nil and type(v.skinEffects)~="boolean" then return false end
    if v.skinEffects~=nil then r.skinEffects=v.skinEffects end
    if options then r.form=v.form or r.form or 1 end
    r.tier,r.skin,r.effects=v.tier,v.skin,v.effects
    return true
end
function Book.chooseForm(r,form,id)
    id=id or "Pea"
    local options=r and Book.palettes(id,r.skin)
    if not options or not Book.available(id,r,r.skin) or not integer(form,1,#options) then return false end
    r.form=form
    return true
end
function Book.reward(r,won)
    if not r or r.xp>=Book.steps[5] then return nil end
    local before=r.xp
    r.xp=math.min(Book.steps[5],before+Book.participation+(won and Book.victory or 0))
    return {xp=r.xp-before,rank=Book.rank(r.xp),up=Book.rank(r.xp)>Book.rank(before)}
end
return Book
