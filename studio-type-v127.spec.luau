-- Local Studio font audit. Resize the actual modal rather than the Studio window.
local test=game:GetService("StudioTestService")
local done=Instance.new("RemoteEvent",game.ReplicatedStorage)
done.Name="TypeCheck"
local server=game.ServerScriptService.Duel
server.Source=server.Source.."\n"..[=[
Storage.TypeCheck.OnServerEvent:Once(function(p,report)
    print("TYPE127 SERVER",report)
    game:GetService("StudioTestService"):EndTest(report)
end)
task.delay(44,function() game:GetService("StudioTestService"):EndTest("TIMEOUT") end)
]=]
local source=game.ReplicatedStorage.PlantBag
source.Source="local clicks={}\n"..source.Source
source.Source=source.Source:gsub("f%.Activated:Connect%(fn%)","clicks[f]=fn f.Activated:Connect(fn)")
source.Source=source.Source:gsub("local ui={}","local ui={click=function(f) assert(clicks[f],f:GetFullName())() end}")
local client=game.StarterPlayer.StarterPlayerScripts.DuelClient
client.Source=client.Source.."\n"..[=[
local function audit()
    local ui=gui.Parent.PlantInventory
    local curtain=ui.Curtain
    local board=curtain.Book
    local function sample(w,h,tag)
        curtain.Size=UDim2.fromOffset(w,h)
        task.wait(.21)
        local z=board.UIScale.Scale
        local count,overflow=0,0
        local recorded={}
        for _,n in ipairs(board:GetDescendants()) do
            if n:IsA("TextLabel") and n.Text~="" then
                count=count+1
                local d=n.AbsoluteSize
                local b=n.TextBounds
                local key=n.Parent.Name.."/"..n.Name
                if n.Parent.Name=="Face" then key=n.Parent.Parent.Name.."/Button" end
                if n.Name=="Numeral" then key="Shield"..math.round(n.Parent.Size.Y.Offset) end
                local fail=not n.TextFits or b.X>d.X+1 or b.Y>d.Y+1 or b.Y<math.floor(z*17) or b.X<=0
                if key=="Header/Title" or key=="Tag/Species" or key=="Shield78" then
                    local lo=(key=="Header/Title" and 36 or key=="Tag/Species" and 30 or 48)
                    if b.Y<math.floor(lo*z) then fail=true end
                end
                if fail then overflow=overflow+1 end
                if fail or not recorded[key] then
                    recorded[key]=true
                    print(table.concat({"FONT127",tag,w,h,math.round(z*1000)/1000,key,n.ContentText,math.round(d.X),math.round(d.Y),math.round(b.X),math.round(b.Y),n.TextSize,fail and 1 or 0},"|"))
                end
            end
        end
        print("TYPE127 SAMPLE",tag,w,h,count,overflow)
        return overflow
    end
    local rows={
        Pea={xp=700,tier=0,skin=2,skins={PeaCap=true},effects=true},Melon={xp=530,skin=1,tier=0,effects=true},
        Double={xp=320,tier=0,skin=1,effects=true},Nut={xp=240,tier=0,skin=1,effects=true},
        Husk={xp=700,tier=0,skin=1,effects=true},Torch={xp=700,tier=0,skin=1,effects=true}}
    repeat task.wait(.08) until state.phase=="house"
    task.wait(.55)
    bag.receive({owned=rows,demo=true})
    task.wait(.7)
    assert(bag.isOpen())
    local failures=0
    for _,wh in ipairs({{1920,1000},{1366,720},{1050,560},{844,390},{390,780},{360,590}}) do
        failures=failures+sample(wh[1],wh[2],"owned")
    end
    local function click(p)
        bag.click(p)
        Run.Heartbeat:Wait()
    end
    for _,id in ipairs({"Double","Husk","Melon","Torch","Nut"}) do
        click(board.Binding.Collection["Card_"..id].Select)
        failures=failures+sample(390,780,id)
    end
    click(board.Binding.Detail.Content.Rank5.Pick)
    failures=failures+sample(390,780,"locked")
    click(board.Binding.Detail.Content.Rank1.Pick)
    failures=failures+sample(844,390,"changed")
    bag.sync({phase="choose",season={stage="team"},untilAt=workspace:GetServerTimeNow()+60},false)
    failures=failures+sample(360,700,"timer")
    bag.receive({owned={},demo=false})
    failures=failures+sample(390,780,"empty")
    failures=failures+sample(1200,625,"empty")
    click(board.Binding.Collection.Browse.Press)
    click(board.Binding.Detail.Content.Skin2.Press)
    failures=failures+sample(360,640,"atlas")
    failures=failures+sample(1240,650,"atlas")
    for _,width in ipairs({58,102,215}) do
        ui.OpenBag.Size=UDim2.fromOffset(width,36)
        task.wait(.1)
        local label=ui.OpenBag.Label
        if not label.TextFits or label.TextBounds.X<1 then failures=failures+1 end
        print("TYPE127 ENTRY",width,label.TextSize,label.TextFits)
    end
    print("TYPE127 END",failures)
    assert(failures==0,"text regressions "..failures)
    return "PASS tier hierarchy, mobile labels, actions, skin, empty collection and atlas"
end
local ok,result=pcall(audit)
if not ok then result="CLIENT ERROR "..tostring(result) end
Storage.TypeCheck:FireServer(result)
]=]
local result=test:ExecutePlayModeAsync({})
print("TYPE127 RESULT",result)
if result==nil then task.wait(23) end
print("DONE")
