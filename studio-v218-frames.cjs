// Use the same Play fixture as the main check, changing only what camera samples we export.
const fs=require('fs'), assert=require('node:assert/strict'), path=require("path")
const sample=[8,14,18,32,36,40,152,156,158,160,162,164,166,170,178,180,182,184,186,188,190,192,194,338,340,342,344,346,348,350,352,456,460,462,464,466,468,470,472,474,476,546,548,550,552,554,556,558,560,562]
const base=fs.readFileSync(path.join(__dirname,"studio-lake-v218.spec.luau"),"utf8").replace(/\r\n/g,"\n")
const s=base.replace('local primary=hero.reflection.now','local primary=hero.reflection and hero.reflection.now or hero.now')
.replace('            dir=Vector3.new(0,.748,.68).Unit',`            dir=Vector3.new(0,.68,.739).Unit
            local victim=scene.actors[2].now
            local step=j-200
            local alpha=step<=14 and .114 or step<=18 and .286 or step>=152 and step<162 and .133
                or step>=162 and step<176 and .493 or .938
            if j>=900 then
                -- Follow the real spike from launch to first contact, then ease out.
                local t=math.clamp((j-904)/13,0,1)
                local turn=t*t*(3-2*t)
                center=hero.now:Lerp(victim,.132+.773*turn)+Vector3.new(0,2.074,0)
                d=16.51+3.452*math.sin(t*math.pi)+1.812*turn
                dir=Vector3.new(.066-.125*turn,.504+.08*turn,.863).Unit
            elseif step<450 or step>480 then
                center=hero.now:Lerp(victim,alpha)+Vector3.new(0,1.72,0)
                d=step>=162 and step<176 and 22.5 or step>450 and 18.88 or step<178 and 13.85 or 16.13
            end`)
.replace('if not stage and i==1 then','if not stage and i==1 and a.reflection and a.reflection.model then')
.replace('                C.step(s,1/60)','                C.step(s,1/60)')
.replace('                    if mode==1 and a.frostUsed and a.mirror then',`                    if mode==1 and table.find({${sample.join(',')}},j) then geometry(scene,nil,style,j+200) end
                    if mode==1 and j>=146 and j<=214 then geometry(scene,nil,style,900+(j-146)/2) end
                    if mode==1 and a.frostUsed and a.mirror then`)
.replace('                            geometry(scene,nil,style,100+f)','                            -- sampled above')
.replace('                    if mode==1 and i<84 then geometry(scene,stage,style,i) end','')
assert(s.includes('step=j-200')&&s.includes("table.find({8,14,18")&&!s.includes("style,100+f"))
fs.writeFileSync(path.join(__dirname,'work/Frost218/verified/capture.luau'),s)