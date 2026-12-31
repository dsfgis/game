// Probe the actual face, mouth and mobile lookup logic independently of Studio.
const fs=require('node:fs'),path=require('node:path')
const cast=fs.readFileSync('src/GardenCast.luau','utf8')
function part(start,end){
  const a=cast.indexOf(start), b=cast.indexOf(end,a)
  if(a<0||b<=a)throw Error('Pose expression changed: '+start)
  return cast.slice(a,b)
}
const source=`
local Skin=dofile("src/GardenSkin.luau")
local Crown=dofile("src/FlameCrown.luau")
local function clamp(n,a,b) return math.max(a,math.min(n,b)) end
local function V(x,y,z) return y end -- the fallback's size is not used for pose selection
local full={fine=true,groups={}}
local compact={fine=true,groups={},compact=true}
local basic={fine=false,groups={}}
local swan={fine=true,groups={swan=true},compact=true}
local hidden,frames={},{}
local head,lip,faceSize=1,1,1
local count,over,peak=0,0,0
local function probe(r,close,inhale,_,_,puff)
    ${part('local cheeks=','local tick=(t+phase)')}
    ${part('local mouthClose=r.groups.swan','if not r.fine then')}
    ${part('for index,item in ipairs(Skin.frostMouth) do','if u then')}
    assert(Skin.frostCheeks[cheeks] and Skin.frostMouth[chosen])
    if r.compact then
        assert(cheeks==1 or cheeks==4 or cheeks==7)
        assert(chosen==1 or chosen==4 or chosen==8 or chosen==11 or chosen==13)
    end
    if inhale>1.084 then
        assert(cheeks==(r.fine and #Skin.frostCheeks or 1))
        over=over+1
    end
    peak=math.max(peak,inhale)
    local faces,mouths=0,0
    for i,p in ipairs(Skin.frostCheeks) do
        if not hidden[p[1]] and (not r.compact or Skin.mobileCheek[i]==i) then faces=faces+1 end
    end
    for i,p in ipairs(Skin.frostMouth) do
        if not hidden[p[1]] and (not r.compact or Skin.mobileLip[i]==i) then mouths=mouths+1 end
    end
    assert(faces==1 and mouths==1)
    count=count+1
end
for _,hz in ipairs({15,30,60,120}) do
    local old=count
    for _,r in ipairs({full,compact,basic}) do
        for frame=0,3*hz do
            local t=frame/hz
            probe(r,Crown.stroke(10,math.min(1,t/1.2),true,false,3))
        end
        for i=0,math.ceil(.45*hz) do
            for stage=1,3 do probe(r,Crown.stroke(i/hz,0,false,false,stage)) end
            probe(r,Crown.stroke(i/hz,1,true,true,3))
        end
    end
    -- Shared frost and swan expressions must still select a visible face.
    for i=-math.ceil(.5*hz),math.ceil(.5*hz) do
        for _,r in ipairs({full,compact,basic,swan}) do
            for _,heavy in ipairs({true,false}) do probe(r,Skin.frostStroke(i/hz,heavy)) end
        end
    end
    print("PASS single visible face and mouth",hz.." Hz",count-old)
end
assert(over>0 and peak>1.13)
print("PASS full, compact, fallback, salvo and shared frost",count,"over old limit",over,"peak",peak)
`
const output='work/FirePea205/tests/poses.lua'
fs.mkdirSync(path.dirname(output),{recursive:true})
fs.writeFileSync(output,source)
