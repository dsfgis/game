-- No Roblox service calls. Use the project's real mesh groups and pose code.
function mat:PointToWorldSpace(v) return self*v end
local function make(compact)
    local m=model()
    local r={groups={},height=2.706,id="FirePea",variant="FirePeaCourt",style=1,court=true,fine=true,compact=compact,preference=1}
    local lips,heads={},{}
    for _,g in ipairs(Skin.build("FirePea",true,nil,compact)) do
        if Skin.frostFace[g.joint] then heads[#heads+1]=g end
        if Skin.frostLip[g.joint] then lips[#lips+1]=g end
        local item=bounds(g)
        if g.yaw then item.cf=A(0,-g.yaw,0)*item.cf end
        local p=obj(item.Name,item.cf,item.Size,0)
        p.Parent=m
        m.list[#m.list+1]=p
        r.groups[item.joint]={{p=p,cf=item.cf,original=item.Size}}
        assert(#g.faces<10000,g.name)
    end
    assert(#heads>1 and #lips>1)
    for _,h in ipairs(heads) do
        for _,mouth in ipairs(lips) do
            local seg=(#mouth.points-2)/52
            assert(seg==72)
            for i=1,seg do
                local a,b=h.points[1+35*seg+i],mouth.points[i]
                for _,k in ipairs({1,2,3,5,6,7}) do
                    assert(a[k] and b[k] and math.abs(a[k]-b[k])<.00001,
                        table.concat({h.name,mouth.name,i,k,tostring(a[k]),tostring(b[k])},' '))
                end
                for _,v in ipairs({1,256,65536}) do
                    assert(math.abs(math.floor(a[4]/v)%256-math.floor(b[4]/v)%256)<=1,"seam color")
                end
            end
        end
    end
    print("PASS seam",compact and "compact" or "full",#heads,#lips,#heads*#lips*72)
    Cast.rigs[m]=r
    return {model=m,light={},sim=0,phase=0,kind="FirePea",speed=0,turnLoad=0}
end
local function pose(u,b,t,clock,pos,angle,fire,id,save)
    u.sim,u.snapshot,u.fire=t,b,fire
    u.speed=math.sqrt((b.vx or 0)^2+(b.vy or 0)^2)/C.speed
    Cast.pose(u.model,F(pos)*A(0,-angle,0),clock,u,false)
    local face,lip=0,0
    local size
    for _,p in ipairs(u.model.list) do
        if p.Transparency<.998 and p.LocalTransparencyModifier<.99 then
            if p.Name:find("^SolarIce") then
                if p.Name:match("Pod$") or p.Name:find("Breath") or p.Name:find("RoundFace") or p.Name:match("Full$") or p.Name:match("Fill$") or p.Name:match("Cheeks$") then face=face+1
                elseif not p.Name:find("Lid") then lip=lip+1 size=p.Size.X end
            end
            if id then save(id,p.Name,p.Size,p.CFrame-pos,p.Transparency,p.Color) end
        end
    end
    assert(face==1 and lip==1,"seats "..face.." "..lip)
    return size
end
return function(log)
    local hero=make(false)
    local light=make(true)
    for i=0,156 do
        local t=i/60
        local b={fireStage=t>=2 and 3 or t>=1 and 2 or 1,fireSince=t<2.15 and 0 or nil}
        pose(light,b,t,12+t,V(),0,t>=2.15 and 14.15 or nil)
    end
    for i,age in ipairs({-1,.43,1.1,2.01,-2}) do
        local b={fireStage=age>1 and 3 or 1,fireSince=age>=0 and 0 or nil}
        local t=3*i
        pose(hero,b,age,t,V(),0,age==-2 and t-.046 or nil,i-1,log)
    end
    return function(b,t,clock,x,y,z,angle,fire,id)
        pose(hero,b,t,clock,V(x,y,z),angle,fire,id,log)
        return hero.solarHead,hero.solarPort,hero.firePlume,hero.solarWicks
    end
end