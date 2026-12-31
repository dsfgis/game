-- One instance per client. No network traffic or per-court preference resets.
local Display={modelMode=1,mode=2,flash=3,effects=2,shadows=2,reduce=false}
local modes={
    {sun=.94,rays=.002,glare=.003,softness=1,contrast=.003,saturation=.028,peak=.45,trail=.52},
    {sun=1,rays=.003,glare=.004,softness=.95,contrast=.010,saturation=.043,peak=1,trail=.72},
    {sun=1.04,rays=.013,glare=.016,softness=.89,contrast=.020,saturation=.066,peak=1.1,trail=.82},
}

local light,sky,rays,grade,baseSun
function Display.apply()
    local m=modes[Display.mode]
    -- Changing palettes must never undo an explicit flash or motion limit.
    local amount=Display.flash==1 and 0 or Display.flash==2 and .5 or 1
    Display.peak=Display.reduce and 0 or amount*m.peak
    Display.trail=Display.reduce and math.min(.45,m.trail) or m.trail
    Display.sparse=Display.effects==1
    if light then
        light.Brightness=baseSun*m.sun
        light.ShadowSoftness=m.softness
        light.GlobalShadows=Display.shadows==2
        sky.Glare=m.glare
        rays.Intensity=m.rays
        grade.Contrast=m.contrast
        grade.Saturation=m.saturation
    end
end
function Display.bind(lighting)
    -- Studio converts the saved brightness on import. Scale the imported value once.
    if light==lighting then return end
    local atmosphere=lighting:WaitForChild("MorningSky")
    local sun=lighting:WaitForChild("Sunbeams")
    local correction=lighting:WaitForChild("Spring")
    sky,rays,grade=atmosphere,sun,correction
    light,baseSun=lighting,math.min(2.60,lighting.Brightness)
    Display.apply()
end
function Display.strength(heavy)
    return Display.peak*(heavy and .85 or .7)
end
-- Retain the first peak of a run of hits. The next run needs a quiet gap.
-- Timers belong to each target (or HUD), never to a global player preference.
function Display.beginHit(target,now)
    local last=target.lastImpactAt
    target.lastImpactAt=now
    return not last or now-last>=.18
end
function Display.count(n)
    return Display.sparse and math.ceil(n*.5) or n
end
Display.apply()
return Display
