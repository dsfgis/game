-- Offline source for export-audio.ps1. Roblox plays the exported files.
local clips=dofile("src/PeaClips.luau")
local shell=dofile("src/NutClip.lua")
shell.thunder=dofile("src/ThunderClip.lua")
local seconds={fire=.124,hit=.108,leaf=.115}
for id,data in pairs(shell) do
    clips[id]=data
    seconds[id]=#data/4/24000
end
seconds.clash=seconds.nut/.9+.019
local Audio={seconds=seconds}
local decoded={}
local function sample(id,n,rate,sourceRate)
    local raw=decoded[id]
    if not raw then
        raw={}
        local hex=clips[id]
        for i=1,#hex,4 do
            local x=tonumber(hex:sub(i,i+3),16)
            raw[#raw+1]=(x>=32768 and x-65536 or x)/32768
        end
        decoded[id]=raw
    end
    local pcm={}
    local step=(sourceRate or 24000)/rate
    for i=1,n do
        local t=sourceRate and (i-1)*step or (i-1)*24000/rate
        local j=math.floor(t)
        local a=raw[j+1] or 0
        pcm[i]=a+((raw[j+2] or 0)-a)*(t-j)
    end
    pcm[n]=0
    return pcm
end

local sin,exp,tau=math.sin,math.exp,2*math.pi
-- Original studio foley. A common wooden rail, a plant-specific resonant
-- body, and a light brush of foliage / shell. Render once, never on a client.
local walls={
    brushPea={.096,311,.132}, wallPea={.126,379,.197},
    brushDouble={.110,683,.139}, wallDouble={.137,823,.194},
}
for id,spec in pairs(walls) do seconds[id]=spec[1] end

local function wallSample(id,n,rate)
    local cfg=walls[id]
    local light=id:sub(1,5)=="brush"
    local double=id:find("Double")~=nil
    local pcm,seed,peak={},cfg[2],0
    local air,fiber,grain,dc=0,0,0,0
    local function pole(hz) return 1-exp(-tau*hz/rate) end
    local top,mid,bass,cut=pole(5100),pole(1480),pole(340),pole(52)
    local function tap(t,hz,decay,drop)
        if t<=0 then return 0 end
        local phase=hz*t+drop*(1-exp(-158*t))
        return sin(tau*phase)*(1-exp(-1800*t))*exp(-decay*t)
    end
    local function brush(t,at,width) return exp(-((t-at)/width)^2) end
    for i=1,n do
        local t=(i-1)/rate
        seed=(seed*109)%32749
        local noise=seed/16374.5-1
        air=air+top*(noise-air)
        fiber=fiber+mid*(air-fiber)
        grain=grain+bass*(fiber-grain)
        local edge,soft=air-fiber,fiber-grain
        local rail=.59*tap(t,329,72,.18)+.29*tap(t,694,111,.11)
            +.19*tap(t,1212,165,.08)+(.6*edge+.74*soft)*exp(-187*t)
        -- Soft cheek compression, then the leaves catch up with the rim.
        local hz=double and 238 or 181
        local body=.95*tap(t,hz,51,double and .64 or 1.01)
            +.4*tap(t,hz*1.84,69,.33)+.21*tap(t,hz*3.13,112,.37)
            +(.52*edge+.93*soft)*(brush(t,.006,.004)+.57*brush(t,.026,.011))
        if double then
            local q=t-.022
            body=body+.5*tap(q,296,76,.49)+.26*tap(q,715,112,.12)
                +(.48*edge+.69*soft)*brush(q,.006,.005)
        else
            body=body+.24*tap(t-.016,214,67,.43)
        end
        local s
        if light then
            -- A glancing blow has a longer brush and less weight at the front.
            local rub=brush(t,.009,.008)+.58*brush(t,.03,.014)+.21*brush(t,.049,.011)
            s=.24*rail+.38*body+(.68*edge+1.14*soft)*rub
        else
            s=.44*rail+body
        end
        dc=dc+cut*(s-dc)
        local dry=(s-dc)*(1-exp(-2200*t))
        -- Round off the short spikes and make the last 14 ms click-free.
        local v=dry/math.sqrt(1+.49*dry*dry)*math.min(1,(n-i)/(.014*rate))
        pcm[i]=v
        peak=math.max(peak,math.abs(v))
    end
    for i,v in ipairs(pcm) do pcm[i]=v*cfg[3]/peak end
    return pcm
end

-- Only the first 40 ms contain pea foley. Do not filter, compress,
-- time-stretch or normalize the recording after that short overlay.
local originals=dofile("src/ElementClips.lua")
local elements={freeze="freeze",burn="burn",blueBurn="burn"}
for name,source in pairs(elements) do
    clips[source]=originals[source]
    seconds[name]=#originals[source]/4/44100
end
seconds.peaTick=.040
local function contact(n,rate)
    local hit=sample("hit",n,rate)
    for i,v in ipairs(hit) do
        hit[i]=v*math.min(1,(n-i)/(.010*rate))
    end
    return hit
end

function Audio.generate(id,rate)
    local n=math.floor(rate*seconds[id]+1e-7)
    if elements[id] or id=="peaTick" then
        local hit=contact(math.floor(rate*seconds.peaTick),rate)
        if id=="peaTick" then
            for i,v in ipairs(hit) do hit[i]=v*.20 end
            return hit
        end
        local layer=sample(elements[id],n,rate,44100)
        -- The fire take is louder. In-game volume settings compensate.
        local gain=id=="freeze" and .15 or .42
        for i,v in ipairs(hit) do layer[i]=layer[i]+gain*v end
        return layer
    end
    if id=="clash" then
        -- The same shell answers at a lower pitch across the contact.
        local take=sample("nut",n,rate,21600)
        local delay=math.floor(.019*rate)
        for i=n,1,-1 do take[i]=.89*take[i]+.24*(take[i-delay] or 0) end
        return take
    end
    if clips[id] then return sample(id,n,rate) end
    if walls[id] then return wallSample(id,n,rate) end
    local pcm,seed,low,slow={},317,0,0
    for i=1,n do
        local t=(i-1)/rate
        seed=(seed*109)%32749
        local noise=seed/16374.5-1
        low=low+(1-exp(-13900/rate))*(noise-low)
        slow=slow+(1-exp(-2700/rate))*(low-slow)
        local rustle=low-slow
        -- Two leaf edges brush in quick succession over a soft, hollow tap.
        local flutter=exp(-((t-.009)/.006)^2)+.42*exp(-((t-.039)/.012)^2)
        local body=.114*sin(tau*(168*t+.8*(1-exp(-t*162))))*exp(-49*t)
            +(.18*rustle+.08*slow)*flutter
        pcm[i]=body*(1-exp(-t*1260))*math.min(1,(n-i)/(.014*rate))
    end
    return pcm
end

return Audio
