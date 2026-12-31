-- A shared presentation clock. Simulation time and the combat RNG never advance here.
local Timing={
    entry={Melon=1.65,Pea=1.5,Nut=1.6,Double=1.6},
    duration={Melon=2.7,Pea=2.3,Nut=2.4,Double=2.5},
    impact={Melon=2.05,Pea=1.64,Nut=1.16,Double=1.36},
    volley={.48,.625,.755,.875,.985},
    lead=.09,
}
for kind,at in pairs({Puff=1.02,Loop=1.19,Leaf=1.15,Corn=1.13,Frost=1.10,FirePea=1.24,Boxer=1.24,Husk=1.32}) do
    Timing.entry[kind],Timing.duration[kind],Timing.impact[kind]=1.38,at+.92,at
end
Timing.entry.Torch,Timing.duration.Torch,Timing.impact.Torch=1.38,3.04,1.98
-- Use the equipped look carried by the match, including in replay and spectator views.
Timing.lake={duration=2.80,impact={1.10,1.10}}
function Timing.finish(kind,look)
    if kind=="Frost" and look and look.skin==2 and look.skinEffects~=false then
        local form=look.form==2 and 2 or 1
        return Timing.lake.duration,Timing.lake.impact[form],form
    end
    return Timing.duration[kind],Timing.impact[kind]
end
function Timing.intro(choices)
    return math.max(Timing.entry[choices[1]],Timing.entry[choices[2]])
end
function Timing.winner(battle)
    if not battle or battle.timeout then return end
    local i=battle.result
    if (i==1 or i==2) and battle.balls[i].hp>0 and battle.balls[3-i].hp==0 then
        return battle.balls[i].kind
    end
end
return Timing
