-- Shared by Studio audition and local match events. Keep a loaded template per cue.
local Audio={}
local studio=game:GetService("RunService"):IsStudio()
local bank={}
local sweet={candyFire="fire",candyBig="fire",candyHit="hit"}
local ace={aceDeal="brushDouble",aceCut="hit",aceClub="hit",aceHeart="burn",aceDiamond="freeze",aceSpade="blueBurn"}
local impactBank={droneIce=true,droneBlast=true}
local levels={melonCharge=.88,melonLift=1.03,melonThrow=.8,melonPop=.96,melonSmash=1.06,crack=.78,thunder=1.04,roll=1,freeze=1.50,burn=.46,blueBurn=.52,peaTick=1,fire=1.22,hit=1.38,leaf=1.32,nut=.95,clash=.97,
    droneIce=1.12,droneBlast=1.02,peaFive=.90,candyFire=.94,candyBig=.88,candyHit=1.06,
    brushPea=1,wallPea=1,brushDouble=1,wallDouble=1,brushNut=1,wallNut=.66}
-- Only used on a machine without the bank or a published place without assigned IDs.
-- Clip and fade the bundled cues. Never silently substitute the old slider or plastic steps.
local fallback={
    droneIce={"action_jump_land",1.17,.37,.18},
    droneBlast={"action_jump_land",.67,.46,.34},
    melonCharge={"action_swim",1.32,.13,.39},
    melonLift={"action_jump",1.16,.22,.16},
    melonThrow={"action_jump",1.45,.13,.12},
    melonPop={"impact_water",1.73,.19,.12},
    melonSmash={"impact_water",.96,.22,.28},
    thunder={"impact_water",1.85,.13,.18},
    crack={"action_jump_land",1.82,.26,.13},
    roll={"action_swim",1.3,.12,.24},
    peaTick={"impact_water",2.3,.09,.04},
    freeze={"impact_water",2.3,.16,.09},
    burn={"action_swim",1.14,.17,.18},
    blueBurn={"action_swim",.86,.18,.2},
    fire={"action_jump",1.65,.12,.095},
    hit={"impact_water",1.55,.16,.12},
    leaf={"action_swim",1.75,.10,.10},
    nut={"action_jump_land",.94,.17,.135},
    clash={"action_jump_land",.68,.21,.17},
    brushPea={"action_swim",1.87,.064,.078},
    wallPea={"action_jump_land",1.39,.12,.101},
    brushDouble={"action_swim",2.11,.069,.085},
    wallDouble={"action_jump_land",1.61,.12,.097},
    brushNut={"action_jump_land",1.27,.07,.079},
    wallNut={"action_jump_land",.91,.145,.126},
}
local drillBank={drillRotor="roll",drillGrind="brushNut",drillSnap="nut",
    drillZip="melonLift",drillCore="melonThrow",drillBreach="clash",
    drillWind="roll",drillGust="melonLift"}
for id,backup in pairs(drillBank) do
    levels[id]=1
    fallback[id]=fallback[backup]
end
-- A rail has an immediate thud and a separate release with a trimmable
-- silent lead. If release audio is missing, keep the thud and the air loop.
local solarBank={
    sunBrake={"action_jump_land",.641,.162,.146},
    sunPyre=fallback.burn,sunStep=true,sunHold=true,sunFlight=fallback.burn,sunDraw=fallback.melonLift,sunLatch=fallback.brushPea,sunRush=fallback.melonThrow,
    sunFire1={"action_jump_land",1.18,.21,.13},
    sunFire2={"action_jump_land",.91,.25,.16},
    sunFire3={"action_jump_land",.71,.32,.21},
    sunBank1={"action_jump_land",1.03,.22,.12},
    sunBank2={"action_jump_land",.93,.24,.13},
    sunBank3={"action_jump_land",.82,.26,.14},
    sunHit1={"action_jump_land",.98,.25,.15},
    sunHit2={"action_jump_land",.77,.32,.21},
    sunHit3={"action_jump_land",.60,.43,.30},
    sunBreach={"action_jump_land",.48,.25,.38},
    sunSalvo={"action_jump_land",1.11,.22,.14},
    sunSeal={"action_jump_land",.75,.32,.16},
    sunSeal2={"action_jump_land",.82,.31,.17},
    sunSeal3={"action_jump_land",.64,.35,.26},
    sunCinder={"action_jump_land",.72,.24,.21},
    sunPierce={"action_jump_land",.54,.27,.35},
    sunGraze={"action_jump_land",1.46,.18,.092},
    sunGuard={"action_jump_land",1.12,.29,.16},
}
for i=1,3 do
    solarBank["sunSpring"..i]=true
end
for id,cue in pairs(solarBank) do
    levels[id]=1
    if cue~=true then fallback[id]=cue end
end
-- The backpack still requests generic bud/pop names. Resolve them to V222 in
-- memory so Studio never attempts to preload nonexistent V74 FirePea files.
local solarAliases={budFirePea="sunFire1",popFirePea="sunHit1"}
local gardenBank={}
for id in pairs(ace) do levels[id]=1 end
local rules=require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"))
for _,name in ipairs(rules.customOrder) do
    for _,phase in ipairs({"bud","pop"}) do
        local key=phase..name
        if not solarAliases[key] then
            gardenBank[key]=true
            levels[key]=.88
            fallback[key]=fallback[name=="Frost" and "freeze" or name=="Torch" and "burn"
                or name=="Boxer" and "nut" or name=="Husk" and "clash" or phase=="bud" and "leaf" or "hit"]
        end
    end
end
local dragonBank={budTorch=true,popTorch=true,riseTorch=true,diveTorch=true,roarTorch=true}
for id in pairs(dragonBank) do
    levels[id]=.88
    fallback[id]=id=="roarTorch" and fallback.clash or fallback.burn
end
-- The same named source may be a published asset, local Studio Foley,
-- or a compatible neutral ice cue. Never request missing public WAVs.
local lakeBank={}
for _,stem in ipairs({"halo","noct"}) do
    for _,name in ipairs({"Drop","Seed","Shell","Rise","Pull","Wing","Fold","Break","Pearls","Turn","Trio","Pair","Wind","Cast","Throw","Crown","Pulse","Drive","Bite","Pierce","Weight","Wake","Hush","Glass","Chip","Foot","Guard","Answer","Shiver","Ready","Skim","Wall","Flight","Charge"}) do
        local id=stem..name
        lakeBank[id]=true
        levels[id]=.94
        fallback[id]=fallback[(name=="Break" or name=="Drive" or name=="Crown") and "hit" or "freeze"]
    end
end
local function preload(id)
    local template=Instance.new("Sound")
    template.Name="Template_"..id
    template.Parent=game:GetService("SoundService")
    local function load(uri,source)
        template.SoundId=uri
        local ok=pcall(function()
            game:GetService("ContentProvider"):PreloadAsync({template})
        end)
        if ok and template.IsLoaded and template.TimeLength>0 then
            bank[id]={sound=template,source=source}
            if studio then print("[PlantDuel V45]",id,uri,math.round(template.TimeLength*1000),"ms") end
            return true
        end
        warn("[PlantDuel V45] Failed to load",id,uri)
        return false
    end
    local asset=script:GetAttribute(id)
    if type(asset)=="string" and asset~="" and load(asset,"资产") then return end
    local folder=impactBank[id] and "PlantDuelV105/" or dragonBank[id] and "PlantDuelV78/" or (id=="budHusk" or id=="popHusk") and "PlantDuelV76/" or gardenBank[id] and "PlantDuelV74/" or id:sub(1,5)=="melon" and "PlantDuelV59/" or id=="crack" and "PlantDuelV45/" or "PlantDuelV41/"
    if id=="budFrost" or id=="popFrost" then
        folder="PlantDuelV159/"
    elseif ace[id] then
        folder="PlantDuelV141/"
    elseif sweet[id] then
        folder="PlantDuelV134/"
    elseif id=="peaFive" then
        folder="PlantDuelV132/"
    elseif lakeBank[id] then
        folder="PlantDuelV207/"
    elseif solarBank[id] then
        folder="PlantDuelV222/"
    elseif drillBank[id] then
        folder=(id=="drillWind" or id=="drillGust") and "PlantDuelV120/" or "PlantDuelV119/"
    end
    if studio and load("rbxasset://sounds/"..folder..id..".wav","本地") then return end
    warn("[PlantDuel V45]",id,studio and "Run install-studio-audio.ps1 and restart Play" or "Set the CourtAudio asset ID before publishing")
    -- A missing fifth-tier file can still use a configured ordinary shot.
    if id=="peaFive" or sweet[id] or ace[id] or solarBank[id]==true then
        template:Destroy()
        bank[id]={source="兼容"}
        return
    end
    if not load("rbxasset://sounds/"..fallback[id][1]..".mp3","兼容") then
        template:Destroy()
        bank[id]={source="缺失"}
    end
end
for id in pairs(levels) do task.spawn(preload,id) end

function Audio.pending()
    for id in pairs(levels) do if not bank[id] then return true end end
    return false
end
function Audio.source(id)
    id=solarAliases[id] or id
    return bank[id] and bank[id].source or "加载中"
end

function Audio.contact(a,b,force,front)
    local nutA,nutB=a=="Nut",b=="Nut"
    local id=nutA and nutB and "clash" or (nutA or nutB) and "nut" or "leaf"
    local intensity=math.min(1,math.max(0,force))
    local gain=.18+.82*intensity^.8
    if id=="leaf" then return id,gain*.84,1.14-.12*intensity end
    if front==false then return id,gain*.69,1.18-.09*intensity end
    if front then return id,gain,1.075-.075*intensity end
    return id,gain,1.07-.13*intensity
end

-- One cooldown per seat. A second bounce along the other axis of a corner
-- shares the first sound, but the opponent can still hit a wall at that instant.
local variations={0,.027,-.021,.014,-.033}
function Audio.wall(scene,seat,kind,force,now,simultaneous)
    local f=math.min(1,math.max(0,force))
    local light=f<.32
    local id=(light and "brush" or "wall")..kind
    if not levels[id] then id=light and "brushPea" or "wallPea" end
    local key="wall"..seat
    local stamp=scene.cueTime or {}
    local sinceContact=now-(stamp.contact or -1)
    if now-(stamp[key] or -1)<.085 or sinceContact<.048 then return end
    local gain=light and .44+.43*math.sqrt(f) or .41+.64*math.sqrt(f)
    if simultaneous then gain=gain*.78 end
    if scene.seat and seat~=scene.seat then gain=gain*.78 end
    if sinceContact<.15 or now-(stamp.hit or -1)<.11 then
        gain=gain*.61
    elseif now-(stamp.fire or -1)<.065 then
        gain=gain*.8
    end
    scene.wallTakes=scene.wallTakes or {}
    local take=(scene.wallTakes[seat] or 0)%#variations+1
    local pitch=1.058-.086*f+variations[take]
    local cue=Audio.play(scene,id,now,gain,pitch,key)
    if cue then scene.wallTakes[seat]=take end
    return cue
end

-- Keep the gameplay slots and their cooldowns separate from the actual take.
-- A ring and a piercing shot can be received and dealt at the same time.
function Audio.solarTake(id,event,gain,canPierce)
    if id=="sunSeal" then
        if event.rings==2 then return "sunSeal2",gain end
        if event.rings==3 then return "sunSeal3",gain end
    elseif event.contact=="pierce" and canPierce~=false then
        -- The dedicated recording carries the leading edge and the delayed
        -- pressure wave. Keep a little of the round's own timbre underneath.
        if id=="sunBreach" then return "sunPierce",gain and gain*1.49 end
        if id=="sunHit1" or id=="sunHit2" or id=="sunHit3" then
            return id,gain and gain*.19
        end
    end
    return id,gain
end

-- The arena owns the sound point. A wall or hit stays where it happened
-- even when the shooter recoils, the victim moves or the scene is retired.
local function impactSource(scene,event)
    local field=scene.field
    if not field or not event.x or not event.y or not scene.root then return nil end
    local x,z=rules.toWorld(field,event.x,event.y)
    local p=Instance.new("Part")
    p.Name="SolarContactSound"
    p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
    p.Transparency=1
    p.Size=Vector3.new(.05,.05,.05)
    p.Position=Vector3.new(x,field.y+(event.kind=="hit" and 1.7 or .86),z)
    p.Parent=scene.root
    return p
end

function Audio.play(scene,id,now,gain,pitch,slot,offset,winter,solar)
    id=solarAliases[id] or id
    if solar then
        local voice=bank.sunPierce
        local ready=voice~=nil and voice.sound~=nil and voice.source~="兼容"
        local take,level=Audio.solarTake(id,solar,gain,ready)
        if take==id or (bank[take] and bank[take].sound) then id,gain=take,level end
    end
    if slot=="solarFire" or slot=="solarSalvo" then Audio.endCharge(scene,.010,slot=="solarFire") end
    local entry=bank[id]
    if (id=="peaFive" or sweet[id] or ace[id]) and not (entry and entry.sound) then
        gain=gain*levels[id]
        id=ace[id] or sweet[id] or "fire"
        entry=bank[id]
    end
    if not entry or not entry.sound then return end
    local stamp=scene.cueTime or {}
    scene.cueTime=stamp
    local key=slot or id
    -- A previous heavy hit must not suppress the leading edge of a pierce.
    if id=="sunPierce" and solar then key=key.."Pierce" end
    if solar and (key=="solarSeal" or key=="solarReceiveSeal") then
        -- Separate stamp per layer so a 199 ms network interval cannot duck
        -- the second and third ignitions. Still reject duplicate events.
        key=key..tostring(solar.rings or 1)
    end
    -- Never let a lower priority whoosh mask an incoming counter-shot.
    if solarBank[id] and (key=="solarFire" or key=="solarJet" or key=="solarPing" or solarBank[id]==true) then
        if now<(scene.solarDirectUntil or 0) then gain=gain*.38
        elseif now<(scene.accentUntil or 0) then gain=gain*.61 end
    end
    -- Corner reflections can arrive together. Keep each distinct change of pitch,
    -- ducking the prior tail rather than consuming the new event.
    local rail=key=="solarPing" and solarBank[id]
    local follow=rail and now-(stamp[key] or -1)<.124 and scene.solarPingId~=id
    if not follow and id~="peaTick" and now-(stamp[key] or -1)<.052 then return end
    if rail then
        local previous=scene.solarPingSound
        if follow and previous and previous.Parent then
            game:GetService("TweenService"):Create(previous,TweenInfo.new(.027),{Volume=0}):Play()
        end
        scene.solarPingId=id
    end
    local contact=id=="leaf" or id=="nut" or id=="clash"
    if contact then
        if now-(stamp.contact or -1)<.066 then return end
        stamp.contact=now
        scene.timbre=((scene.timbre or 0)+1)%3
        pitch=(pitch or 1)*(1+.033*(scene.timbre-1))
        if now-(stamp.hit or -1)<.06 then gain=gain*.62 end
    end
    pitch=pitch or 1
    if id=="fire" or id=="hit" or id=="melonPop" or id=="melonSmash" then
        scene.tones=scene.tones or {}
        local n=((scene.tones[id] or 0)+1)%3
        scene.tones[id]=n
        pitch=pitch*(1+.012*(n-1))
    end
    local firing=id=="fire" or id=="peaFive" or sweet[id]=="fire"
    if id~="peaTick" and now-(stamp[key] or -1)<.2 then
        gain=gain*(firing and .89 or .76)
    end
    if key=="hit" and now-(stamp.contact or -1)<.055 then gain=gain*.76 end
    if firing and now-(stamp.hit or -1)<.07 then gain=gain*.78 end
    -- Reserve a short space in the mix for the existing accent or finishing sound.
    if now<(scene.gatherUntil or 0) and (key=="fire" or key=="hit" or key=="leaf" or key=="splashTail" or key=="ricochet") then
        gain=gain*.52
    end
    if id=="sunPierce" or key=="finish" or key=="bank" or key=="crack" or key=="heavy" or key=="goldShot" then
        scene.accentUntil=now+(key=="finish" and .24 or .132)
    elseif now<(scene.accentUntil or 0) and (firing or id=="leaf" or key=="ricochet" or id:sub(1,5)=="brush" or id:sub(1,4)=="wall" and key~="guard" and key~="splashBody") then
        gain=gain*.56
    end
    stamp[key]=now
    -- Leave the incoming whistle and hit cues clear during the last wind-up.
    if scene.rainHush and (key=="fire" or key=="leaf" or key=="ricochet" or id:sub(1,5)=="brush") then
        gain=gain*(1-.62*scene.rainHush)
    end
    if scene.drillHush and not drillBank[id] and (key=="fire" or key=="leaf" or key=="hit" or key:sub(1,4)=="wall" or key=="ricochet") then
        gain=gain*(1-.69*scene.drillHush)
    end
    -- Cut only the preceding intake/jet belonging to this charge. Never 
    -- clamp a different player's impact or replay a release on cancel.
    if solarBank[id] then
        if (key=="solarImpact" or key=="solarReceive") and id=="sunHit3" then
            scene.solarDirectUntil=now+.118
            -- A tight bank and impact can arrive together. Let the crack
            -- through but remove the pitched spray before the delayed boom.
            local ping=scene.solarPingSound
            if ping and ping.Parent and now-(stamp.solarPing or -1)<.178 then
                game:GetService("TweenService"):Create(ping,TweenInfo.new(.012),{Volume=0}):Play()
                scene.solarPingSound=nil
            end
        end
        -- Long hot tails are cut by their own contact, never an older shot.
        local ownLeg=not solar or not solar.flareId or not scene.solarBlastId or scene.solarBlastId==solar.flareId
        local prior=scene.solarWind
        if prior and prior.Parent and (ownLeg or key=="solarReceive") and (key=="solarFire" or key=="solarReady" or key=="solarImpact" or key=="solarReceive" or key=="solarPing" or key=="solarSalvo" or key=="solarIntake") then
            game:GetService("TweenService"):Create(prior,TweenInfo.new(key=="solarReceive" and .016 or .065),{Volume=0}):Play()
            scene.solarWind=nil
        end
    end
    local s=entry.sound:Clone()
    if id=="sunRush" then scene.solarWind=s end
    -- The B take includes the decaying fire and air. Crossfade its first
    -- leg into the wall/target response, including very short launches.
    if key=="solarFire" then
        scene.solarBlast=s
        scene.solarBlastId=nil
    elseif (rail or key=="solarImpact" or key=="solarLastWall" or key=="solarGuard")
        and (not solar or not solar.flareId or not scene.solarBlastId or scene.solarBlastId==solar.flareId) then
        local old=scene.solarBlast
        scene.solarBlast=nil
        if old and old.Parent then
            game:GetService("TweenService"):Create(old,TweenInfo.new(.104),{Volume=0}):Play()
        end
    end
    if rail then scene.solarPingSound=s end
    s.Name="Cue_"..id
    s.Volume=levels[id]*gain
    s.PlaybackSpeed=pitch
    local duration=entry.sound.TimeLength/pitch+.35
    local temporary=entry.source=="兼容"
    if temporary then
        local cue=fallback[id]
        s.PlaybackSpeed=cue[2]*pitch
        s.Volume=cue[3]*gain
        duration=cue[4]/pitch
    end
    local spinning=id=="drillRotor" or id=="drillGrind" or id=="drillWind"
    if spinning then
        duration=5
        s.Looped=temporary
    end
    -- Colour only the selected winter accents. The cue owns its filter
    -- and the normal Debris cleanup releases both at the same time.
    if winter==1 or winter==2 then
        local tone=Instance.new("EqualizerSoundEffect")
        tone.Name="IceTone"
        tone.LowGain=winter==2 and 2.2 or -3.6
        tone.MidGain=winter==2 and -1.4 or -.82
        tone.HighGain=winter==2 and -.9 or 1.31
        tone.Parent=s
    end
    local source=solar and impactSource(scene,solar)
    if source then
        s.RollOffMinDistance=56
        s.RollOffMaxDistance=138
    end
    s.Parent=source or scene.root
    -- Seek only the matching short suit take. A fallback clip or a
    -- differently edited published sound must start at its own attack.
    if offset and id=="sunDraw" and not temporary then
        s.TimePosition=math.min(math.max(0,offset),entry.sound.TimeLength)
    elseif offset and solarBank[id]==true and not temporary then
        -- Seek inside the silent prefix before playback starts. This removes
        -- only the unused compression on a short leg and preserves pitch.
        s.TimePosition=math.min(math.max(0,offset),entry.sound.TimeLength)
    elseif offset and ace[id] and not temporary and math.abs(entry.sound.TimeLength-.32)<.005 then
        s.TimePosition=offset
    end
    local holding=id=="sunHold" and key=="solarSustain" and not temporary
    if holding then
        s.Looped=true
        -- Do not let the sustained burn double the lock transient.
        s.Volume=0
    end
    s:Play()
    if temporary and not spinning then
        game:GetService("TweenService"):Create(s,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Volume=0}):Play()
    end
    if not holding then game:GetService("Debris"):AddItem(source or s,duration) end
    return s
end

-- Charge is owned by the seat and its original down-time. The bed never
-- restarts at a tier boundary. Keep jets/ricochets on separate voices.
local function closeHeat(sound,dt)
    if not sound or not sound.Parent then return end
    if dt then
        game:GetService("TweenService"):Create(sound,TweenInfo.new(dt,Enum.EasingStyle.Linear),{Volume=0}):Play()
        game:GetService("Debris"):AddItem(sound,dt+.021)
    else
        sound:Stop()
        sound:Destroy()
    end
end
function Audio.endCharge(scene,fade,released)
    local c=scene.solarPressure
    if not c then return end
    scene.solarPressure=nil
    closeHeat(c.draw,released and .105 or fade)
    -- A just-earned latch may overlap the shot. Give its dry strike at
    -- least 48 ms. Cancellation and seat changes still retire every cue.
    if released and c.mark and c.mark.Parent and c.mark.TimePosition<.048 then
        local mark=c.mark
        task.delay(.048-math.max(0,mark.TimePosition),function() closeHeat(mark,.068) end)
    else
        closeHeat(c.mark,released and .068 or fade)
    end
    closeHeat(c.hold,released and .15 or fade)
end
function Audio.charge(scene,started,age,now,stage,duration)
    if not scene.seat or not started then Audio.endCharge(scene) return end
    local c=scene.solarPressure
    if not c or c.start~=started or c.owner~=scene.seat or (c.lastAge and age+.08<c.lastAge) then
        Audio.endCharge(scene,.012)
        c={start=started,owner=scene.seat,tier=1}
        scene.solarPressure=c
    end
    c.lastAge=age
    -- A late snapshot enters the envelope at its current age. While the
    -- asset is loading, do not consume the only start opportunity.
    -- sunDraw has a 2 s intake and a post-roll for the handoff. Seek in clip time as well as
    -- scaling playback, so a late snapshot cannot go quiet before tier 3.
    local drawRate=2/(duration or 2)
    if stage<3 and not c.drew and age>=.046 and age*drawRate<1.965 and Audio.source("sunDraw")~="加载中" then
        c.drew=true
        c.draw=Audio.play(scene,"sunDraw",now,.472,drawRate,"solarIntake",age*drawRate)
    end
    if stage>c.tier then
        c.tier=stage
        closeHeat(c.mark,.012)
        if stage==3 then
            closeHeat(c.draw,.14)
            c.draw=nil
            c.mark=Audio.play(scene,"sunLatch",now,.429,1,"solarReady")
        else
            c.mark=Audio.play(scene,"sunStep",now,.364,1,"solarStep")
        end
    end
    if stage==3 and not c.held and Audio.source("sunHold")~="加载中" then
        c.held=true
        c.hold=Audio.play(scene,"sunHold",now,.265,1,"solarSustain")
        c.enter=age
    end
    if c.hold and c.hold.Parent then
        local t=math.max(0,age-c.enter)
        local a=math.min(1,t/.14)
        c.hold.Volume=.265*a*a*(3-2*a)*(.87+.067*math.cos(t*3.77)+.036*math.sin(t*5.43))
    end
end

-- A new contact supersedes only the preceding release of the same shot.
-- A silent lead must never fire a second attack behind a point-blank hit.
function Audio.endSpring(cue,age,delay)
    if not cue or not cue.Parent then return end
    if age<=delay+.002 then
        cue:Stop()
    else
        game:GetService("TweenService"):Create(cue,TweenInfo.new(.032),{Volume=0}):Play()
    end
end

-- A continuous air track per ordinary projectile. Angle changes only alter
-- the envelope and the playback rate. The scene owns the instances, and a
-- watchdog outlives the longest ballistic path in case a renderer is retired.
function Audio.flight(scene,id,frame,gain,pitch)
    if not scene.seat or not scene.root or not id then return end
    local tracks=scene.solarAir
    if not tracks then tracks={} scene.solarAir=tracks end
    local track=tracks[id]
    if not track or not track.cue.Parent then
        local entry=bank.sunFlight
        if not entry or not entry.sound then return end
        local cue=entry.sound:Clone()
        cue.Name="Flight_"..id
        cue.Looped=true
        cue.Volume=0
        cue.PlaybackSpeed=pitch
        cue.Parent=scene.root
        cue:Play()
        game:GetService("Debris"):AddItem(cue,9)
        track={cue=cue,scale=entry.source=="兼容" and .26 or 1}
        tracks[id]=track
    end
    track.frame=frame
    track.cue.Volume=gain*track.scale
    track.cue.PlaybackSpeed=pitch
    return track.cue
end
function Audio.endFlights(scene,frame)
    if not frame then Audio.endCharge(scene) end
    local tracks=scene.solarAir
    if not tracks then return end
    for id,v in pairs(tracks) do
        local cue=v.cue
        if not frame or v.frame~=frame or not cue.Parent then
            tracks[id]=nil
            if cue.Parent then
                if frame then
                    game:GetService("TweenService"):Create(cue,TweenInfo.new(.022,Enum.EasingStyle.Linear),{Volume=0}):Play()
                    game:GetService("Debris"):AddItem(cue,.035)
                else
                    cue:Stop()
                    cue:Destroy()
                end
            end
        end
    end
end

-- Each cannon has its own rotation, ground and wind tracks.
-- The full local takes cover the longest push without wrapping.
function Audio.spiralDrive(scene,i,d,t,now)
    if not scene.seat then return end
    local active=d and d.phase=="push" and t<d.at+d.duration
    local voices=scene.drillVoices
    local pair=voices and voices[i]
    if pair and (not active or pair.at~=d.at) then
        if pair.rotor then pair.rotor:Destroy() end
        if pair.grind then pair.grind:Destroy() end
        if pair.wind then pair.wind:Destroy() end
        if pair.gust then pair.gust:Destroy() end
        voices[i],pair=nil,nil
    end
    if not active then return end
    if not pair then
        if not voices then voices={} scene.drillVoices=voices end
        pair={at=d.at}
        voices[i]=pair
    end
    local age=math.max(0,t-d.at)
    local u=math.min(1,age/d.duration)
    local boost=math.max(0,(u-.8)*5)
    local hush=math.clamp((age-d.duration+.133)/.105,0,1)
    if hush>0 then scene.drillHush=math.max(hush,scene.drillHush or 0) end
    local duck=d.last and math.clamp(1-math.abs(t-d.last-.19)/.147,0,1) or 0
    local gain=(1-.93*hush)*(1-.39*duck)*(voices[3-i] and .65 or 1)
    local pitch=.78+.23*u+.045*d.n+.19*boost
    if not pair.rotor then pair.rotor=Audio.play(scene,"drillRotor",now,.3,pitch,"motor"..i) end
    if not pair.grind then pair.grind=Audio.play(scene,"drillGrind",now,.21,.82,"earth"..i) end
    if pair.rotor then
        pair.rotor.PlaybackSpeed=pitch
        pair.rotor.Volume=gain*(.38+.033*d.n+.15*boost)*(Audio.source("drillRotor")=="兼容" and .22 or 1)
    end
    if pair.grind then
        pair.grind.PlaybackSpeed=.82+.24*u+.21*boost
        pair.grind.Volume=gain*(.46+.14*u+.19*boost)*(Audio.source("drillGrind")=="兼容" and .12 or 1)
    end
    -- Separate wind from the motor so the rush can swell without covering
    -- the wooden locks. Finish the short gust before the pre-impact hush.
    local windRate=.87+.16*u+.022*d.n+.23*boost
    if not pair.wind and Audio.source("drillWind")~="兼容" then
        pair.wind=Audio.play(scene,"drillWind",now,.7,windRate,"vortex"..i)
    end
    if pair.wind then
        pair.wind.PlaybackSpeed=windRate
        pair.wind.Volume=gain*(1-.21*duck)*(.95+.09*u+.032*d.n+.16*boost)
    end
    local left=d.duration-age
    if not pair.gust and left<=.60 and left>.41 then
        pair.gust=Audio.play(scene,"drillGust",now,.86*(voices[3-i] and .65 or 1),.48/(left-.115),"surge"..i)
    end
end

-- Reserve the sampled report for the falling shell. An ordinary hit in
-- the same snapshot must not consume its cue slot or suppress the lead.
function Audio.droneLead(scene,id,now)
    local ice=id=="ice"
    Audio.play(scene,ice and "freeze" or "blueBurn",now,ice and 1.07 or 1.34,1,"guide"..id)
    Audio.play(scene,ice and "crack" or "hit",now,ice and .54 or .90,ice and 1.43 or .83,"guideTap"..id)
end

function Audio.droneImpact(scene,e,now)
    local ice=e.drone=="ice"
    local id=ice and "droneIce" or "droneBlast"
    local gain=e.missed and .22 or e.direct and 1 or .61
    if now-(scene.lastReport or -1)<.115 then gain=gain*.65 end
    if not e.missed then
        scene.lastReport=now
        if e.direct then scene.gatherUntil=math.max(scene.gatherUntil or 0,now+(ice and .099 or .16)) end
    end
    local s=Audio.play(scene,id,now,gain,1,id..e.seat)
    if not s or Audio.source(id)=="兼容" then
        Audio.play(scene,ice and "freeze" or "clash",now,1.04*gain,ice and .9 or .76,"land"..e.drone)
        return gain
    end
    return gain*.36
end

-- One crackle per hit. The final pinwheel lands a little lower.
function Audio.candyImpact(scene,now,count,golden)
    local gain=golden and 1.34 or .99+math.min(4,(count or 1)-1)*.032
    return Audio.play(scene,"candyHit",now,gain,golden and .87 or 1,golden and "goldHit" or "hit")
end
-- Keep the original pitch of each sample and preserve the helper and finishing slots.
function Audio.fifthShot(scene,now,e)
    local n=e.squad
    local unit=scene.actors and scene.actors[e.seat]
    local candy=unit and unit.candy
    local cue=candy and "candyFire" or "peaFive"
    if n==rules.peaSquad.count then
        return Audio.play(scene,candy and "candyBig" or cue,now,1.18,1,"goldShot")
    elseif n then
        return Audio.play(scene,cue,now,n>rules.peaSquad.seeds and .68 or .52,1,"sprout"..n)
    end
    return Audio.play(scene,cue,now,e.burst and .76 or 1,1,"fire")
end

-- Short phrases from the existing bank keep the local and fallback mixes in
-- sync. Cue slots are independent of the ordinary fire/hit throttles.
function Audio.squad(scene,phase,now,n)
    if not scene.seat then return end
    if phase=="rise" then
        Audio.play(scene,"wallPea",now,.68,.74,"squadRoot")
        Audio.play(scene,"leaf",now,.68,1.24,"squadLeaf")
    elseif phase=="bud" then
        local wave=n>rules.peaSquad.seeds
        Audio.play(scene,"fire",now,wave and .77 or .64,1+.066*n,"sprout"..n)
        if wave then Audio.play(scene,"brushPea",now,.41,.80+.045*(n-5),"sproutBass") end
    elseif phase=="gather" then
        scene.gatherUntil=now+rules.peaSquad.finishGap
        Audio.play(scene,"melonLift",now,.76,1.22,"squadLift")
        Audio.play(scene,"peaTick",now,.46,1.86,"squadLight")
    elseif phase=="cannon" then
        Audio.play(scene,"fire",now,1.22,.63,"goldShot")
        Audio.play(scene,"wallNut",now,.94,.82,"heavy")
    elseif phase=="strike" then
        scene.gatherUntil=math.max(scene.gatherUntil or 0,now+.156)
        Audio.play(scene,"hit",now,1.13,.69,"goldHit")
        Audio.play(scene,"clash",now,.58,.91,"heavy")
    elseif phase=="perfect" then
        Audio.play(scene,"peaTick",now,.79,1.94,"perfect")
    end
end
-- All pea tiers share the original hit sample, gain and pitch progression.
local rise={0,.045,.11,.19,.29}
function Audio.peaImpact(scene,kind,now,count,boosted)
    local gain=(kind=="Nut" and .91 or .96)*(boosted and 1.12 or 1)
    local pitch=(kind=="Nut" and .91 or kind=="Double" and 1.11 or 1.04)+(rise[count] or 0)
    Audio.play(scene,"hit",now,gain*(count==5 and 1.21 or 1),pitch,"hit")
end

-- Layer existing, preloaded recordings on the visible impact clock. No
-- delayed callbacks can outlive a rematch. Keep guard and element cues clear.
function Audio.layers(e,level,dry,count)
    if e.squad and e.squad==rules.peaSquad.count then
        return {{at=.058,id="crack",gain=.82,pitch=.92,slot="squadCrack"},
            {at=.143,id="peaTick",gain=.54,pitch=1.52,slot="squadChime"}}
    end
    if level<3 or e.lethal then return end
    local finish=level==5
    local layers={}
    local weight=finish and 1.17 or count==5 and 1.1 or level==4 and 1 or .82
    if not dry then
        local body=e.kind=="shell" or finish or count==5
        layers[1]={at=count==5 and .045 or .034,id=body and "hit" or "wallPea",gain=weight*(body and .59 or .57),
            pitch=count==5 and .76 or body and .96 or .74,slot="splashBody"}
    elseif e.bowling and not finish then
        layers[1]={at=.038,id="wallNut",gain=.56,pitch=.76,slot="splashBody"}
    elseif finish then
        layers[1]={at=.047,id="crack",gain=.72,pitch=.85,slot="crack"}
    end
    layers[#layers+1]={at=finish and .148 or count==5 and .127 or .108,
        id=dry and "brushNut" or "peaTick",gain=weight*(e.element and .33 or .52),
        pitch=(dry and 1.13 or 1.34)+.053*((e.id or 1)%4),slot="splashTail"}
    return layers
end

function Audio.drawLayers(scene,layers,now,age)
    for _,layer in ipairs(layers) do
        if not layer.played and age>=layer.at then
            layer.played=true
            if age-layer.at<.072 and now-((scene.cueTime or {})[layer.slot] or -1)>.099 then
                Audio.play(scene,layer.id,now,layer.gain,layer.pitch,layer.slot)
            end
        end
    end
end
return Audio
