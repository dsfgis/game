-- Unsaved Studio exercise. Keep aim fixed until the first confirmed post-ultimate spike.
local test=game:GetService("StudioTestService")
local report=Instance.new("RemoteEvent",game.ReplicatedStorage)
report.Name="FrostReport"
local bag=game.ReplicatedStorage.PlantBag
bag.Source=bag.Source:gsub("f.Activated:Connect%(fn%)",[=[
    f.Activated:Connect(fn)
    local cmd=Instance.new("BindableEvent",f)
    cmd.Name="Tap"
    cmd.Event:Connect(fn)
]=])
local crop=game.ReplicatedStorage.GardenUI
crop.Source=crop.Source:gsub("e.Activated:Connect%(click%)",[=[
    e.Activated:Connect(click)
    local cmd=Instance.new("BindableEvent",e)
    cmd.Name="Tap"
    cmd.Event:Connect(click)
]=])
local view=game.ReplicatedStorage.CourtView
view.Source=view.Source:gsub("return View%s*$",[=[
function View.swapSample()
    local u=active.actors[active.seat]
    return active.swapAim,u.facing,active.dots[1] and active.dots[1].Color,u.angle
end
return View
]=])
local server=game.ServerScriptService.Duel
local src,count=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
if b.balls[1].kind=="Frost" and not b.balls[1].echo and not b.balls[1].swapped then
    local a,z=table.unpack(b.balls)
    a.x,a.y,z.x,z.y=52,80,160,80
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
    a.aim=0
end
local a,z=table.unpack(b.balls)
if a.swapped then
    local age=b.time-a.swapped
    if b.lastTracked and age<.999 and math.abs(b.lastTracked-a.aim)>.0001 then
        error("an input overwrote tracking")
    end
    a.vx,a.vy=0,0
    z.vx,z.vy=0,0
    z.x,z.y=170,80+27*math.sin(age*3.94)
    if age>3.71 and a.mirror then
        -- Keep the second destination free irrespective of where the first
        -- swap landed. Test fixtures move actors, never the production gate.
        if (a.x-127)^2+(a.y-46)^2<36^2 then
            a.mirror.x,a.mirror.y=48,115
        else
            a.mirror.x,a.mirror.y=127,46
        end
    end
end
Combat.step(b,1/60)
b.lastTracked=Combat.swapAimLeft(a,b.time)>0 and a.aim or nil
]=])
assert(count==1)
server.Source=src..[=[

local test=game:GetService("StudioTestService")
game.ReplicatedStorage.FrostReport.OnServerEvent:Once(function(_,msg)
    print("FROST QUICK",msg)
    test:EndTest(msg)
end)
task.delay(55,function() test:EndTest("Deadline") end)
]=]
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source..=[=[

task.defer(function()
    local function run()
        local function check(name,fn)
            local start=os.clock()
            repeat task.wait(.06) until fn() or os.clock()-start>13
            assert(fn(),name.." did not complete in phase "..tostring(state.phase))
            print("QUICK",name)
        end
        check("picker",function() return state.phase=="choose" and root:FindFirstChild("Seed_Frost",true) end)
        local card=root:FindFirstChild("Seed_Frost",true)
        check("card dealt",function() return card.Visible and card.AbsoluteSize.X>0 end)
        task.wait(.35)
        local bounds=root.AbsolutePosition+root.AbsoluteSize
        print("FROST PICK",card.AbsolutePosition,card.AbsoluteSize,bounds)
        assert(state.practice and card.Visible and card.AbsoluteSize.X>0 and card.AbsoluteSize.Y>0,"practice card")
        assert(card.AbsolutePosition.X+card.AbsoluteSize.X<=bounds.X+1)
        assert(card.AbsolutePosition.Y+card.AbsoluteSize.Y<=bounds.Y+1)
        local book=gui.Parent:WaitForChild("PlantInventory",4)
        local function go(name,button)
            local item=assert(book:FindFirstChild(name,true),name)
            local frame=button and item[button] or item.Press
            assert(frame.Visible and frame.AbsoluteSize.X>0,name)
            frame.Tap:Fire()
            task.wait(.117)
        end
        bag.input({KeyCode=Enum.KeyCode.B},false)
        check("opened",function() return bag.isOpen() end)
        if not book:FindFirstChild("Card_Frost",true) then go("NextPage") end
        go("Card_Frost","Select")
        go("Skin2")
        assert(book:FindFirstChild("Form1",true) and book:FindFirstChild("Form2",true))
        assert(not book:FindFirstChild("Form3",true))
        go("Form2")
        go("PreviewMode")
        go("SkinEffects","Toggle")
        go("SkinEffects","Toggle")
        go("Save")
        check("saved",function()
            local tag=book:FindFirstChild("Loadout",true)
            return tag and tag.Text:find("永夜")
        end)
        go("Close")
        local card=root:FindFirstChild("Seed_Frost",true)
        card.Tap:Fire()
        task.wait(.14)
        local palette=root:FindFirstChild("CandyForms",true)
        assert(palette.Visible and palette.Form2.Visible and not palette.Form3.Visible,"selector routing")
        emit("team",{quick=true,player="Frost",bot="Pea",level=1})
        check("launch",function() return state.phase=="launch" end)
        assert(state.choices[state.seat]=="Frost")
        assert(state.looks[state.seat].form==2 and state.looks[state.seat].skin==2,"saved wardrobe")
        palette.Form1.Tap:Fire()
        check("day",function() return state.looks[state.seat].form==1 end)
        palette.Form2.Tap:Fire()
        check("night",function() return state.looks[state.seat].form==2 end)
        emit("launch",{heading=0,manual=false})
        check("fight",function() return state.phase=="fight" and special.Visible end)
        local look=assert(state.looks[state.seat])
        assert(look.tier==5 and look.effects==true and look.skin==2 and look.form==2 and look.skinEffects,"practice tier missing")
        assert(Rules.plants.Frost.price==150 and Rules.plants.Double.price==150 and Rules.plants.Melon.price==200)
        for _,id in ipairs({"budFrost","popFrost"}) do
            local clip=game:GetService("SoundService"):FindFirstChild("Template_"..id)
            check(id,function() return clip and clip.IsLoaded end)
            assert(clip.SoundId=="rbxasset://sounds/PlantDuelV159/"..id..".wav")
            print("FROST AUDIO",id,clip.TimeLength)
        end
        local function me() return state.balls[state.seat] end
        assert(me().kind=="Frost" and specialTitle.Text:find("霜镜双生"))
        assert(me().maxHP==714 and Rules.frost.base==4.4 and Rules.frost.spike==4.8)
        check("spike in flight",function()
            return state.ice and state.ice.a and me().series==4 and not me().mirror and not swap.Visible
        end)
        check("confirmed summon",function() return me().mirror and me().mirror.ends and swap.Visible end)
        local g=me().mirror
        assert(g.born>state.ice.a.ends-Rules.frost.duration)
        assert(math.abs(g.ends-g.born-1.3)<.001)
        assert(not state.ice.a2)
        check("real hits",function() return me().frostReady end)
        assert(state.balls[3-state.seat].frost==6)
        specialInput()
        check("free",function() return me().mirror and me().mirror.free and swap.Visible end)
        check("three bodies",function() return me().echo and me().echo.ends and me().mirror.free end)
        check("legal",function() return Rules.canSwap(me(),state.time,state.balls[3-state.seat]) end)
        assert(swapTitle.Text:find("最远换位"))
        emit("fireMode",true)
        check("manual",function() return me().manual and Rules.canSwap(me(),state.time,state.balls[3-state.seat]) end)
        local function drag(x,y,snap)
            local cam=workspace.CurrentCamera
            local wx,wz=Rules.toWorld(state.field,x,y)
            local pos=cam:WorldToViewportPoint(Vector3.new(wx,state.field.y+2.21,wz))
            View.aim(Vector2.new(pos.X,pos.Y),true,nil,snap)
        end
        drag(1,8,true)
        assert(View.direction() and math.cos(View.direction())<0)
        swapInput()
        check("swap reply",function() return me().swapped and me().swapAt>state.time end)
        assert(me().mirror.free and me().frostUsed and not swap.AutoButtonColor)
        assert(math.abs(me().swapAt-me().swapped-3.8)<.001)
        local function confirm(first)
            local stamp=me().swapped
            assert(Rules.swapAimLeft(me(),state.time)>0)
            assert(swapHint.Text:find("自动瞄准") and not swap.AutoButtonColor)
            assert(View.direction()==nil,"old manual direction still active")
            local seen,change,points=0,0,0
            local before=me().aim
            emit("aim",-2.83)
            emit("trigger",{angle=-2.51,down=true})
            local pressed=false
            local released=false
            local previous
            while state.time-stamp<.999 do
                local b,z=me(),state.balls[3-state.seat]
                local age=state.time-stamp
                if state.time~=previous then
                    previous=state.time
                    seen=seen+1
                    local a=math.atan2(z.y-b.y,z.x-b.x)
                    assert(math.cos(a-b.aim)>.99998,"off target")
                    change=math.max(change,math.abs(before-b.aim))
                    if b.pressed then pressed=true end
                end
                -- A random swap may put the actor vertically above (3,11).
                -- Use a known westward vector on the unbounded aim plane.
                drag(b.x-52,b.y-20,first)
                local active,facing,col,angle=View.swapSample()
                if col and col.G>.92 and col.B>.96 and col.R<.55 and math.cos(facing-angle)>.9999 then
                    points=points+1
                end
                assert(active and View.direction()==nil,"drag interrupted tracking")
                if not first and age>.42 and not released then
                    View.release()
                    emit("trigger",{down=false,angle=2.45})
                    released=true
                end
                if released then View.release() end
                task.wait()
            end
            assert(seen>=4 and change>.043 and points>=2,"insufficient tracking samples "..seen.." "..change.." "..points)
            assert(pressed,"trigger edge lost during tracking")
            assert(not swapHint.Text:find("自动瞄准"),"countdown stayed visible")
            print("SWAP samples",seen,change,points,state.time-stamp)
            if first then
                check("held mouse retakes aim",function()
                    return View.direction() and math.cos(me().aim)<-.78 and math.cos(View.direction())<-.78 and math.cos(me().aim-View.direction())>.997
                end)
                print("SWAP recovery confirmed",me().aim,View.direction())
                View.release()
                emit("trigger",{down=false,angle=me().aim})
            else
                task.wait(.165)
                assert(not View.direction() and math.cos(me().aim)>.12,"released drag snapped back")
            end
            check("trigger up",function() return not me().pressed end)
        end
        confirm(true)
        local last=me().swapped
        local reported=false
        check("swap ready again",function()
            local b=me()
            if not reported and state.time>=b.swapAt then
                reported=true
                local g=Rules.swapTarget(b,state.time)
                print("SWAP second gate",b.x,b.y,g and g.x,g and g.y,state.time-b.swapped)
            end
            return Rules.canSwap(b,state.time,state.balls[3-state.seat])
        end)
        drag(3,11,false)
        swapInput()
        check("second swap reply",function() return me().swapped~=last end)
        confirm(false)
        local audio=require(game.ReplicatedStorage.CourtAudio)
        local scene={root=workspace}
        for i=0,2 do
            local sound=audio.play(scene,"crack",os.clock(),.01,1,"toneTest"..i,nil,i)
            assert(sound and sound.Playing and sound.Volume>0,"no ice cue")
            local eq=sound:FindFirstChild("IceTone")
            if i==0 then assert(not eq,"default tone was changed")
            else
                assert(eq and eq:IsA("EqualizerSoundEffect") and eq.Enabled,"no active filter")
                assert((eq.HighGain>eq.LowGain)==(i==1),"wrong timbre")
            end
            sound:Stop()
        end
        print("QUICK PASS dry, day and night timbre tests")
        return "PASS V188 three voice checks, inventory, forms, launch, moving lock, held pointer recovery, release without stale aim, press/up, sight, HUD, Q cooldown, summon, triple"
    end
    local ok,msg=xpcall(run,debug.traceback)
    game.ReplicatedStorage.FrostReport:FireServer((ok and "" or "ERROR ")..tostring(msg))
end)
]=]
local finished=false
local watch=game:GetService("LogService").MessageOut:Connect(function(message)
    if string.match(message,"^FROST QUICK ") then finished=true end
end)
local answer=test:ExecutePlayModeAsync({})
print("QUICK test",answer)
if not answer then
    local limit=os.clock()+64
    repeat task.wait(.5) until finished or os.clock()>=limit
end
watch:Disconnect()
