param(
    [ValidateSet(206,207,208,209,210,211,212,213,214,215,216,217,218,219,220)][int]$Version=220,
    [string]$StudioExe
)
$ErrorActionPreference='Stop'
if (!$StudioExe) {
    $StudioExe=(Get-ChildItem -Path "$env:LOCALAPPDATA\Roblox\Versions\version-*\RobloxStudioBeta.exe" -File |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
}
if (!$StudioExe -or (Split-Path $StudioExe -Leaf) -ne 'RobloxStudioBeta.exe' -or !(Test-Path -LiteralPath $StudioExe -PathType Leaf)) {throw 'Studio not found'}
$folder=Join-Path $PSScriptRoot 'work\StudioAudio'
[void][IO.Directory]::CreateDirectory($folder)
$original=Join-Path $PSScriptRoot "PlantDuel-V$Version-Practice.rbxlx"
$file=Join-Path $folder "practice-$Version.rbxlx"
$scriptFile=Join-Path $folder "sound-$Version.luau"
$log=Join-Path $folder "sound-$Version.log"
if(Test-Path -LiteralPath "$file.lock"){throw "Already open $file"}
Copy-Item -LiteralPath $original -Destination $file
# Run the release's normal picker and charge test after a silent per-cue playback check.
$probe=@'
        local sounds=game:GetService("SoundService")
        local audio=require(game.ReplicatedStorage.CourtAudio)
        check("sound preload",function() return not audio.pending() end,25)
        local rootAudio=Instance.new("Folder", sounds)
        local seen, count, solar, lake={}, 0, 0, 0
        for _,template in ipairs(sounds:GetChildren()) do
            local id=template.Name:match("^Template_(.+)$")
            if id and template:IsA("Sound") then
                assert(not seen[id], "duplicate template "..id)
                seen[id]=true
                local bank,name=template.SoundId:match("^rbxasset://sounds/PlantDuelV(%d+)/(%w+)%.wav$")
                assert(bank and name==id and template.IsLoaded and template.TimeLength>0, "fallback or unloaded "..id)
                local sound=audio.play({root=rootAudio},id,1,0,1)
                assert(sound and sound.IsPlaying and sound.SoundId==template.SoundId and sound.Volume==0, "playback "..id)
                sound:Stop()
                sound:Destroy()
                count+=1
                if bank=="EXPECTED_SOLAR" then solar+=1 elseif bank=="207" then lake+=1 end
            end
        end
        rootAudio:Destroy()
        print("SOUND local",count,"solar",solar,"winter",lake)
        assert(count==52+EXPECTED_CLIPS+EXPECTED_LAKE and solar==EXPECTED_CLIPS and lake==EXPECTED_LAKE, "missing sound templates")
        assert(seen.sunDraw and seen.sunHold and seen.sunSpring3 and seen.hit and seen.popFrost)
'@
$expected=if($Version -ge 207){68}else{0}
$heat=if($Version -ge 219){219}elseif($Version -ge 216){216}elseif($Version -ge 214){214}elseif($Version -ge 213){213}elseif($Version -ge 210){210}elseif($Version -ge 208){208}else{206}
$clipCount=if($Version -ge 219){29}elseif($Version -ge 210){25}else{24}
$probe=$probe.Replace('EXPECTED_CLIPS',"$clipCount")
$probe=$probe.Replace('EXPECTED_SOLAR',"$heat")
$body=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'studio-practice-v206.spec.luau'))
$anchor='        task.wait(.51)'
if($body.IndexOf($anchor) -lt 0 -or $body.IndexOf($anchor) -ne $body.LastIndexOf($anchor)){throw 'Unexpected practice test'}
[IO.File]::WriteAllText($scriptFile,$body.Replace($anchor,$probe.Replace('EXPECTED_LAKE',"$expected")+"`n"+$anchor))
$arguments=@('--task','RunScript','--localPlaceFile',('"{0}"' -f $file),'--runScriptFile',('"{0}"' -f $scriptFile),'--outputFile',('"{0}"' -f $log),'--quitAfterExecution')
$start=Get-Date
$job=Start-Process -FilePath $StudioExe -ArgumentList $arguments -WindowStyle Hidden -PassThru
if(!$job.WaitForExit(160000)){throw 'Studio did not complete the sound check'}
if(!(Test-Path -LiteralPath $log) -or (Get-Item -LiteralPath $log).LastWriteTime -lt $start){throw 'No new test output'}
Select-String -LiteralPath $log -Pattern '^SOUND local|^SOLAR checked|^SOLAR SERVER|^ReplicatedStorage\..*:\d+: ' | ForEach-Object {$_.Line}
if((Get-FileHash -LiteralPath $file).Hash -ne (Get-FileHash -LiteralPath $original).Hash){throw 'Test scene differs from release'}
if((Select-String -LiteralPath $log -Pattern 'Failed to load sound .*PlantDuel|\[PlantDuel V45\] Failed to load|^SOLAR SERVER ERROR|^ReplicatedStorage\..*:\d+: ' -Quiet) -or
   !(Select-String -LiteralPath $log -Pattern '^SOUND local ' -Quiet) -or !(Select-String -LiteralPath $log -Pattern '^SOLAR SERVER PASS' -Quiet)) {throw "Sound check failed in $log"}
Write-Output "PASS V$Version practice file, real sound templates and game"
