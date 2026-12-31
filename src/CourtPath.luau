-- Interpolate the two moving roots on a single presentation clock. Keep
-- the server's turn points between packets, even if a packet arrives early.
local Combat=require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"))
local Path={}
local eps=1e-6

local function world(field,x,y)
    local wx,wz=Combat.toWorld(field,x,y)
    return Vector3.new(wx,field.y+.055,wz)
end

local function append(u,t,p,corner)
    local points=u.path
    local last=points[#points]
    if last and t<=last.t+eps then
        -- A second bounds pass in the same tick can slightly compress a
        -- pinned pair. Preserve the shared point of first contact on screen.
        if last.corner~="body" then last.p,last.corner=p,corner or last.corner end
    else
        points[#points+1]={t=t,p=p,corner=corner}
    end
end

-- The bounce packet contains the position AFTER the remainder of its tick.
-- Unfold that remainder to find where the center touched the actual sideline.
local function wall(u,field,e)
    local last=u.path[#u.path]
    if last.t>=e.t-eps and last.corner=="body" then return e.t end
    local x,y=Combat.fromWorld(field,last.p.X,last.p.Z)
    local r=Combat.radius
    local dx,dy=e.x-x,e.y-y
    local cuts={}
    if e.nx~=0 then
        local edge=e.nx>0 and r or Combat.width-r
        dx=2*edge-e.x-x
        cuts[1]={k=math.abs(dx)>eps and (edge-x)/dx or 1,x=edge}
    end
    if e.ny~=0 then
        local edge=e.ny>0 and r or Combat.height-r
        dy=2*edge-e.y-y
        cuts[#cuts+1]={k=math.abs(dy)>eps and (edge-y)/dy or 1,y=edge}
    end
    if #cuts==2 and cuts[1].k>cuts[2].k then cuts[1],cuts[2]=cuts[2],cuts[1] end
    local t0,first=last.t,nil
    local sx,sy
    for _,cut in ipairs(cuts) do
        local k=math.min(1,math.max(0,cut.k))
        local px,py=x+dx*k,y+dy*k
        if sx then px=2*sx-px end
        if sy then py=2*sy-py end
        local t=t0+(e.t-t0)*k
        first=first or t
        append(u,t,world(field,px,py),true)
        sx,sy=cut.x,cut.y
    end
    return first
end

function Path.time(scene,progress)
    return scene.beginTime+(scene.endTime-scene.beginTime)*progress
end

function Path.record(scene,v,progress)
    local now=v.time or 0
    local last=scene.endTime
    if last and math.abs(now-last)<eps and v.balls then
        -- A retransmission must not skip the remaining part of a turn.
        -- A corrected position at an already played timestamp blends from
        -- the displayed pose without replaying the old contact.
        scene.beginTime=Path.time(scene,progress)
        local corrected=false
        for i,u in ipairs(scene.actors) do
            local b=v.balls[i]
            local latest=world(scene.field,b.x,b.y)
            if not u.to or u.to.X~=latest.X or u.to.Z~=latest.Z then corrected=true end
        end
        if not corrected then return now-scene.beginTime end
        scene.beginTime=now-scene.blend
        for i,u in ipairs(scene.actors) do
            local b=v.balls[i]
            u.to=world(scene.field,b.x,b.y)
            if b.swapped and b.swapped~=u.swapped then u.now,u.swapped=u.to,b.swapped end
            u.path={{t=scene.beginTime,p=u.now or u.to},{t=now,p=u.to}}
        end
        return
    end
    local continuing=last and now>last+eps and now-last<=.32
    scene.beginTime=continuing and Path.time(scene,progress) or now
    scene.endTime=now
    scene.crossings={}
    for i,u in ipairs(scene.actors) do
        local b=v.balls and v.balls[i]
        local x,y=Combat.startPosition(i)
        if b then x,y=b.x,b.y end
        u.to=world(scene.field,x,y)
        if not continuing then
            u.path={}
            u.now=u.to
        end
    end
    if continuing then
        for _,e in ipairs(v.events or {}) do
            if e.t>last+eps and e.t<=now+eps and e.nx and e.ny then
                if e.kind=="contact" then
                    local half=(e.reach or 2*Combat.radius)*.5
                    local rx=Combat.radius+half*math.abs(e.nx)
                    local ry=Combat.radius+half*math.abs(e.ny)
                    local x=math.max(rx,math.min(Combat.width-rx,e.x))
                    local y=math.max(ry,math.min(Combat.height-ry,e.y))
                    for i,u in ipairs(scene.actors) do
                        local offset=i==1 and -half or half
                        append(u,e.t,world(scene.field,x+offset*e.nx,y+offset*e.ny),"body")
                    end
                elseif e.kind=="bowl" or e.kind=="turn" then
                    append(scene.actors[e.seat],e.t,world(scene.field,e.x,e.y))
                elseif e.kind=="bounce" then
                    scene.crossings[e.id]=wall(scene.actors[e.seat],scene.field,e)
                end
            end
        end
    end
    for i,u in ipairs(scene.actors) do
        local stamp=v.balls and v.balls[i].swapped
        if stamp and u.swapped~=stamp then u.path,u.now={},u.to end
        u.swapped=stamp
        append(u,now,u.to)
    end
    return now-scene.beginTime
end

function Path.draw(scene,progress)
    local time=Path.time(scene,progress)
    for _,u in ipairs(scene.actors) do
        local points=u.path
        local crossing
        while points[2] and points[2].t<=time+eps do
            table.remove(points,1)
            if points[1].corner then crossing=points[1] end
        end
        local a,b=points[1],points[2]
        -- Give a reversal between two low-rate frames a single contact frame.
        -- The next frame samples the original clock without extending its path.
        if crossing and time-crossing.t<.034 then
            u.now=crossing.p
        elseif b then
            u.now=a.p:Lerp(b.p,math.max(0,(time-a.t)/(b.t-a.t)))
        else
            u.now=a.p
        end
    end
    return time
end
return Path
