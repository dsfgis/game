# A local Studio shortcut to the normal single-player plant picker.
$ErrorActionPreference='Stop'
$path=Join-Path $PSScriptRoot 'PlantDuel-V220-Practice.rbxlx'
if(Test-Path -LiteralPath "$path.lock"){throw 'The practice place is open'}
$place=[xml](Get-Content (Join-Path $PSScriptRoot 'PlantDuel-Highlands-V220.rbxlx') -Encoding UTF8 -Raw)
$server=$place.SelectSingleNode("//Item[@class='Script' and Properties/string='Duel']/Properties/ProtectedString")
$server.InnerText += @"

-- Local practice copy only. Leave gameplay, client controls and bot settings intact.
if RunService:IsStudio() then
    local started={}
    local function quickStart(p)
        if started[p] then return end
        started[p]=true
        task.spawn(function()
            local character=p.Character or p.CharacterAdded:Wait()
            if not character:WaitForChild("HumanoidRootPart",12) or not character:WaitForChild("Humanoid",12) then return end
            task.wait(1)
            if p.Character~=character or membership[p] then return end
            for _,court in ipairs(courts) do
                if #court.players==0 then
                    outdoors[p]=true
                    character:PivotTo(CFrame.new(court.pad.Position+Vector3.new(0,4,0)))
                    join(court,p,true)
                    return
                end
            end
        end)
    end
    Players.PlayerAdded:Connect(quickStart)
    for _,p in ipairs(Players:GetPlayers()) do quickStart(p) end
end
"@
$place.Save($path)
Write-Output $path
