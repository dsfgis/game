-- All mutable feedback belongs to a court generation. Only preferences survive it.
local Feedback={camera=.5,vibration=0}
local orbNames={thunder="雷球",flame="火球",ice="冰球"}
local banks={"反弹命中","精彩反弹","极限反弹！"}

function Feedback.reward(scene,e,now)
    local n=0
    local volley=e.burst or e.squad
    if e.volleyId and volley and e.shotId then
        scene.volleys=scene.volleys or {{},{}}
        local rounds=scene.volleys[3-e.seat]
        local round=rounds[e.volleyId] or {count=0}
        rounds[e.volleyId]=round
        if round[e.shotId] then return nil end
        round[e.shotId]=true
        round.count=round.count+1
        n=round.count
    end
    -- Count ordinary connected hits in a small window per attacker.
    -- A native volley has its own count and each melon uses its own series.
    if e.kind=="hit" and not volley and not e.fruit and e.shotId and e.seat then
        local seat=3-e.seat
        scene.streaks=scene.streaks or {}
        local old=scene.streaks[seat]
        local hits=old and now-old.at<=1.22 and old.hits<5 and old.hits+1 or 1
        scene.streaks[seat]={at=now,hits=hits}
        if hits>=2 then n=hits end
    elseif volley and scene.streaks and e.seat then
        scene.streaks[3-e.seat]=nil
    end
    local bank=e.banked and 1 or volley and e.turns and #e.turns or 0
    if scene.seat==e.seat and (e.orbGain or e.orbFull) then
        local defender=scene.actors and scene.actors[e.seat]
        local text=defender and defender.aegis and "护体格挡"
            or e.orbGain and ("格挡  "..orbNames[e.orbGain].." +1") or "元素球已满"
        if e.refund then
            local seconds=string.format("%.1f",e.refund):gsub("%.0$","")
            text=text..(seconds=="0" and "  ·  冲撞就绪" or "  ·  冷却 −"..seconds.."秒")
        end
        scene.reward={text=text,at=now,rank=30,accent=e.refund~=nil}
    elseif scene.seat==3-e.seat then
        if e.fx=="FirePea" and e.direct and e.banks==3 and not (e.solar or e.aegis or e.blocked) then
            scene.reward={text="三折重击",at=now,rank=16,accent=true}
            return n,bank
        end
        if e.fruit=="slice" and (e.chain or 0)>=2 then
            local full=e.chain==3
            local label=full and ("三连击  ·  合计 "..string.format("%.1f",e.total):gsub("%.0$","")) or "瓜片  ·  二连击"
            scene.reward={text=label,at=now,rank=12+e.chain,accent=full}
            return n,bank
        end
        local text=n>=3 and n.." 连击" or ""
        if banks[bank] then text=text..(text~="" and " · " or "")..banks[bank] end
        if text~="" then
            local old=scene.reward
            local rank=n*4+bank
            local hold=old and old.perfect and .46 or .065
            if not old or now-old.at>hold or rank>=old.rank then
                scene.reward={text=text,at=now,rank=rank,accent=n>=5 or bank>=2,
                    squad=e.squad and n,perfect=e.squad and n==9}
            end
        end
    end
    return n,bank
end

-- Hold just the peak displacement. Evaluate release and overshoot on wall time.
function Feedback.press(u,now,x,z,power,hold)
    local prev=u.press
    if prev and now<prev.release and prev.power>=power then return end
    u.press={at=now,release=now+hold,heading=math.atan2(z or 0,x or 1),power=power}
end

function Feedback.sample(u,now)
    local p=u.press
    if not p then return 0,0,0 end
    -- The network callback can run just after a render. Guarantee one peak sample.
    if not p.seen then p.seen=true return p.power,p.heading,0 end
    local age=math.max(0,now-p.release)
    local t=age/(u.kind=="Double" and .122 or u.kind=="Nut" and .15 or .193)
    if t>=1 then u.press=nil return 0,0,0 end
    local value=p.power*math.cos(6.1*t)*(1-t)^1.8
    local follow=math.sin(math.pi*t)*p.power*(1-t)
    return value,p.heading,follow
end

-- Advance on confirmed contacts, including out-of-order ricochets.
local beats={.64,.78,.93,1.13,1.44}
local stops={.016,.020,.025,.035,.050}
function Feedback.hit(u,e,now,count,golden,lance,winter)
    local span=e.kind=="shell" and (e.bowling and .07 or .05)
        or e.element=="blue" and .053 or (e.element=="ice" or e.element=="flame") and .04
        or e.boosted and .035 or e.doubleIndex and .015 or .020
    local strength=e.kind=="shell" and (e.bowling and 1.22 or .93)
        or count==5 and 1.14 or e.element=="blue" and 1.02 or e.boosted and .91 or .62
    if e.aegis then
        local heavy=e.element=="flame" or e.bonus>0
        strength,span=heavy and 1.44 or 1.18,heavy and .078 or .054
    elseif e.fx=="Husk" then
        strength,span=e.direct and 1.42 or .79,e.direct and .05 or .023
    elseif e.fx=="DrillCrash" then
        strength,span=e.blocked and 1.55 or 1.78+.05*e.level,e.lethal and .112 or .060
    elseif e.fx=="Crush" then strength,span=1.19,.042
    elseif e.fx=="Shard" then
        local banks=math.min(2,e.banks or 0)
        strength=e.pinned and 1.02 or .84+.07*banks
        span=e.pinned and .042 or .034+.003*banks
        if e.blocked then strength=strength*.64 end
    elseif e.fx=="Flare" then strength,span=e.blocked and .72 or 1.04,e.blocked and .034 or .052
    elseif e.fx=="Wyrm" then strength,span=e.direct and 1.46 or 1.01,e.direct and .09 or .04
    elseif e.fx=="DragonBurst" then strength,span=e.reduced and .67 or .93,e.reduced and .023 or .041
    elseif e.fx=="Ember" or e.fx=="Scorch" then strength,span=.23,.012 end
    if beats[count] then
        strength,span=math.max(strength,beats[count]),math.max(span,stops[count])
    end
    -- Set these after the streak floor. A fifth contact must not turn a
    -- glancing pass into a centre hit. All durations affect the rig only.
    local fall=e.fx=="SerpentImpact"
    local pearl=e.fx=="PearlHit"
    local serpent=e.fx=="SerpentHit"
    local combo=e.drone=="blast" and e.drop and e.iceFire
    if fall then
        strength,span=e.direct and 1.94 or 1.08,e.direct and .106 or .045
    elseif pearl then
        strength,span=e.direct and 1.16 or .68,e.direct and .045 or .023
    elseif serpent then
        local grade=math.min(5,e.level or 0)
        strength,span=e.direct and 1.09+.102*grade or .84,e.direct and .04+.005*grade or .035
    elseif not e.aegis and not e.blocked and (e.fx=="Frost" or e.fx=="Spike") then
        local heavy=e.fx=="Spike"
        if e.frostCopy then strength,span=.459,.016
        elseif lance and heavy then strength,span=1.548,.053
        else strength,span=heavy and 1.318 or 1.012,heavy and .045 or .034 end
    elseif e.fx=="Chill" and not e.aegis and not e.blocked then
        local frost=math.min(6,e.frost or 0)
        local force=e.frostCopy and .64 or 1
        strength,span=e.full and 1.624 or (.678+.132*frost)*force,e.full and .058 or (.022+.004*frost)*force
    end
    if e.drone and e.drop then
        local ice=e.drone=="ice"
        strength,span=ice and 1.46 or 1.76,ice and .055 or .085
        if combo then strength,span=1.86,.094 end
        if not e.direct then strength,span=strength*.62,span*.55 end
        if e.blocked then strength=strength*.7 end
    end
    if e.fruit then
        if e.wave then
            strength=({.79,.99,1.38,1.88})[e.wave]
            span=({.029,.038,.061,.096})[e.wave]
            if not e.direct then span=span*.55 end
        elseif e.fruit=="slice" then
            local chain=e.chain or 1
            strength=chain==3 and 1.36 or chain==2 and 1.04 or .84
            span=chain==3 and .065 or chain==2 and .045 or .035
        else
            strength=e.fruit=="giant" and 1.48 or 1.1
            span=e.fruit=="giant" and .075 or .055
        end
        if not e.direct then strength=strength*.68 end
    end
    if e.fx=="FirePea" and e.direct and not e.solar and not e.aegis then
        local bank=math.min(3,e.banks or 0)
        local boost=e.contact=="pierce" and .19 or 0
        strength=(.633+.107*(e.stage or 1)+.177*bank+boost)*(e.blocked and .56 or 1)
        span=(.019+.002*(e.stage or 1)+.009*bank)*(e.blocked and .63 or 1)
    end
    local banks=(e.burst or e.squad) and e.turns and #e.turns or 0
    if banks>0 then
        span=math.max(span,.032+.008*banks+.003*math.max(0,count-1))
        strength=math.max(strength,.89+.116*banks+.059*math.max(0,count-1))
    end
    if golden then
        -- Hold the peak of the local rig only. Ball positions, input and
        -- projectile flight continue on the ordinary simulation clock.
        strength,span=e.blocked and 1.49 or 1.81,.060
        u.goldStrike={at=now,heading=math.atan2(e.ny,e.nx)}
    end
    if e.lethal then strength,span=math.max(1.65,strength),math.max(span,.10) end
    if e.fx=="DrillCrash" or e.fx=="Crush" or e.fx=="Husk" and e.direct then
        u.shellReaction={at=now,angle=math.atan2(e.ny,e.nx),wall=e.fx~="Husk"}
    end
    local old=u.press
    if winter and not (e.blocked or e.aegis or e.frostCopy) and (e.fx=="Frost" or e.fx=="Spike" or e.fx=="Chill") then
        local n=e.frost or 0
        span=e.full and .075 or e.frostTrio and .065 or e.fx=="Spike" and .055 or e.together and .040
            or e.fx=="Frost" and .028 or n>=6 and .04 or n>2 and .032 or .020
    end
    Feedback.press(u,now,e.nx,e.ny,strength,span)
    if u.press~=old then
        u.press.coconut=e.fx=="Husk" or e.fx=="Crush" or e.fx=="Shard" or e.fx=="DrillCrash"
        -- Retain the large shell's trajectory if a ricochet hits during a shove.
        if e.fx=="Shard" and (not u.shellReaction or u.shellReaction.chip) then
            u.shellReaction={at=now,angle=u.press.heading,chip=strength}
        elseif e.fx=="Flare" or e.fx=="Wyrm" or e.fx=="DragonBurst" then
            u.shellReaction={at=now,angle=u.press.heading,fire=strength}
        end
        u.press.dragon=e.fx=="Wyrm" or e.fx=="Flare" or e.fx=="Ember" or e.fx=="DragonBurst" or e.fx=="Scorch"
        -- Shapes are shared by the plant, melon and custom rigs. Do not
        -- replace the identity or heading of a stronger concurrent contact.
        u.press.style=golden and "seed" or fall and "dive" or pearl and "pearl"
            or serpent and "sweep" or e.wave and "melon" or combo and "shatter"
            or e.drone and e.drop and e.drone or nil
        u.press.vertical=(fall or pearl or e.fruit=="giant" or e.fruit=="whole" or e.fruit=="rain") and e.direct
        u.press.solid=e.direct or golden
        if e.fx=="FirePea" and e.direct and not e.solar and not e.blocked and not e.aegis then
            u.press.style="solar"
            u.press.through=(e.stage==3 or e.contact=="pierce") and ((e.contact=="pierce" and .92 or .74)+.046*math.min(e.banks or 0,3)) or nil
        end
        if not e.blocked and not e.aegis and (e.fx=="Frost" or e.fx=="Spike" or e.fx=="Chill") then
            u.press.style=e.fx=="Chill" and "frostBreak" or "frostTap"
            u.press.lance=lance and e.fx=="Spike"
            u.press.winter=winter
            u.press.solid=true
        end
        u.press.airstrike=e.drone and e.drop and e.direct
    end
    if e.face then
        u.guardPulse={at=now,side=e.face,blocked=e.blocked,refund=e.refund}
    end
end

-- A short local recoil for the whole silhouette, also used by rigs with
-- their own head animation. The base pose is rebuilt every frame.
function Feedback.recoil(u,now)
    local p=u.press
    if not p or not p.style or u.showPose or u.finished then return end
    local kind=p.style
    local dive=kind=="dive"
    local frost=kind=="ice"
    local down=p.vertical
    local age=math.max(0,now-p.release)
    local soft=(u.kind=="Nut" or u.kind=="Torch") and .64 or 1
    if kind=="solar" then
        if p.through then
            local t=math.max(0,now-p.at)
            if t>=.285 then return end
            -- A directionally compressed hit, lifted with the secondary blast.
            -- Never move the ball, hitbox, ring or the simulation clock.
            local power=soft*p.power*p.through
            local function smooth(v)
                v=math.min(1,math.max(0,v))
                return v*v*(3-2*v)
            end
            local hold=1-smooth((t-.033)/.034)
            local lift=smooth((t-.039)/.045)*(1-smooth((t-.114)/.097))
            local slip=smooth((t-.015)/.055)*(1-smooth((t-.102)/.119))
            local recover=math.sin(math.pi*smooth((t-.147)/.138))
            return p.heading,power*(.189*hold+.441*lift-.124*recover),
                power*(-.385*hold+.356*lift-.095*recover),
                power*(.207*hold+.739*slip-.137*recover)
        end
        local t=age/.208
        if t>=1 then return end
        local force=soft*p.power*(1-t)^2
        local snap=math.cos(6.2*t)*force
        return p.heading,.104*snap,.143*math.sin(t*math.pi)*force-.055*snap,.146*snap
    end
    if kind=="frostTap" or kind=="frostBreak" then
        local burst=kind=="frostBreak"
        local t=age/(burst and .182 or p.lance and .187 or .144)
        if t>=1 then return end
        -- The first crest follows the inbound vector. The delayed pulse
        -- lifts out of the ice. Only the displayed rig is displaced.
        local env=soft*p.power*(1-t)^(p.lance and 1.517 or 1.86)
        local turn=math.cos(t*6.29)*env
        local jump=math.sin(t*math.pi)*env
        if p.winter and burst then
            local sign=p.winter==2 and -1 or 1
            return p.heading,.045*turn,sign*.207*jump-.045*turn,sign*.074*turn
        end
        if p.lance then return p.heading,.092*turn,.117*jump-.062*turn,.132*turn end
        return p.heading,(burst and .043 or .066)*turn,
            (burst and .192 or .077)*jump-.038*turn,(burst and .051 or .093)*turn
    end
    local t=age/(frost and .11 or down and .247 or .187)
    if t>=1 then return end
    local force=p.power*soft*(p.solid and 1 or .66)
    local hold=(1-t)^2*force
    local rebound=math.sin(math.pi*t)*hold
    local facing=math.cos(t*5.5)*hold
    local lean=facing*(down and (dive and .056 or .016) or frost and .026 or kind=="seed" and .018 or .074)
    local drop=down and (dive and .132 or .091) or frost and .064 or .012
    local up=rebound*(down and .49 or frost and .032 or .155)-math.max(0,facing)*drop
    local slide=(facing+.54*rebound)*(down and .024 or frost and .017 or kind=="seed" and .099 or .081)
    return p.heading,lean,up,slide
end

-- Only deform the displayed rig. A chip landing during a shove cannot reset
-- its direction. A close wall can take over immediately, even in one snapshot.
function Feedback.shellPose(u,now)
    local r=u.shellReaction
    if not r then return end
    local t=math.max(0,now-r.at)
    local heavy=u.kind=="Nut" or u.kind=="Torch"
    local span=r.fire and .201 or r.chip and .167 or r.wall and .236 or heavy and .197 or .423
    if t>=span or u.finished or u.showPose then u.shellReaction=nil return end
    local f=t/span
    if r.fire then
        return r.angle,(heavy and .068 or .108)*r.fire*math.cos(f*5.3)*(1-f)^1.65,0
    end
    if r.chip then
        local flinch=math.cos(5.7*f)*(1-f)^1.65
        return r.angle,(heavy and .075 or .124)*r.chip*flinch,0
    end
    if r.wall then
        local settle=math.sin(f*math.pi*2)*(1-f)^2
        return r.angle,(heavy and -.17 or -.325)*settle,.15*math.max(0,settle)
    end
    if heavy then return r.angle,.094*math.sin(math.pi*f)*(1-f),0 end
    local rise=math.min(1,t/.081)
    local arc=math.sin(rise*math.pi*.5)*(1-f^2)
    return r.angle,-.215*arc,.48*arc
end

-- Resolve capability lazily and keep failures local to the optional channel.
local function waveform(effect,gain)
    local linear=Enum.KeyInterpolationMode.Linear
    effect.Type=Enum.HapticEffectType.Custom
    effect:SetWaveformKeys({FloatCurveKey.new(0,gain,linear),
        FloatCurveKey.new(18,gain*.72,linear),FloatCurveKey.new(78,0,linear)})
end

function Feedback.stop(scene)
    if scene and scene.motor then
        pcall(function() scene.motor:Stop() end)
        scene.motor:Destroy()
        scene.motor=nil
    end
    if scene then scene.rumble=nil end
end

function Feedback.configure(scene,camera,vibration)
    Feedback.camera=camera
    if scene and camera==0 then
        scene.shake,scene.punch,scene.crushPulse,scene.shardPulse=nil,nil,nil,nil
        scene.icePulse,scene.blastPulse=nil,nil
        scene.solarShotPulse,scene.solarRailPulse,scene.solarWallPulse=nil,nil,nil
        scene.solarHitPulse,scene.solarTakenPulse=nil,nil
    end
    if vibration~=Feedback.vibration then
        Feedback.stop(scene)
        if vibration>0 then
            local ok,available=pcall(function()
                local input=game:GetService("UserInputService")
                if not input.TouchEnabled and not input.GamepadEnabled then return false end
                local probe=Instance.new("HapticEffect")
                waveform(probe,vibration)
                probe:Destroy()
                return true
            end)
            if not ok or not available then Feedback.vibration=0 return false end
        end
        Feedback.vibration=vibration
    end
    return true
end

function Feedback.request(scene,gain)
    if scene.seat and Feedback.vibration>0 then
        scene.rumble=math.max(scene.rumble or 0,gain)
    end
end

function Feedback.flush(scene)
    if not scene.rumble then return end
    local gain=scene.rumble*Feedback.vibration
    scene.rumble=nil
    local ok=pcall(function()
        if not scene.motor then
            scene.motor=Instance.new("HapticEffect")
            scene.motor.Parent=scene.root
        else scene.motor:Stop() end
        waveform(scene.motor,gain)
        scene.motor:Play()
    end)
    if not ok then Feedback.stop(scene) Feedback.vibration=0 end
end

return Feedback
