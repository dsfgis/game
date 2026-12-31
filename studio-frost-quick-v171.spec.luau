-- Unsaved Studio exercise. Keep aim fixed until the first confirmed post-ultimate spike.
local test=game:GetService("StudioTestService")
local report=Instance.new("RemoteEvent",game.ReplicatedStorage)
report.Name="FrostReport"
local server=game.ServerScriptService.Duel
local src,count=server.Source:gsub("Combat%.step%(b,1/60%)",[=[
if b.balls[1].kind=="Frost" and not b.balls[1].echo and not b.balls[1].swapped then
    local a,z=table.unpack(b.balls)
    a.x,a.y,z.x,z.y=52,80,160,80
    a.vx,a.vy,z.vx,z.vy=0,0,0,0
    a.aim=0
end
Combat.step(b,1/60)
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
        emit("team",{quick=true,player="Frost",bot="Pea",level=1})
        check("launch",function() return state.phase=="launch" end)
        assert(state.choices[state.seat]=="Frost")
        emit("launch",{heading=0,manual=false})
        check("fight",function() return state.phase=="fight" and special.Visible end)
        local look=assert(state.looks[state.seat])
        assert(look.tier==5 and look.effects==true,"practice tier missing")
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
        swapInput()
        check("swap reply",function() return me().swapped and me().swapAt>state.time end)
        assert(me().mirror.free and me().frostUsed and not swap.AutoButtonColor)
        assert(math.abs(me().swapAt-me().swapped-3.8)<.001)
        return "PASS tier 5, prices, picker, launch and sound, spike travel before summon, real hits, 1.3s lifetime, E, triple, farthest Q, server cooldown"
    end
    local ok,msg=xpcall(run,debug.traceback)
    game.ReplicatedStorage.FrostReport:FireServer((ok and "" or "ERROR ")..tostring(msg))
end)
]=]
local answer=test:ExecutePlayModeAsync({})
print("QUICK test",answer)
if not answer then task.wait(64) end
