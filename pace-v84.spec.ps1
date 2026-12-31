$ErrorActionPreference='Stop'
foreach($level in 3,5){
    $runs=if($level -eq 3){24}else{8}
    $data=Import-Csv "V84-pace-L$level.csv"
    $stat=Import-Csv "V84-pace-L$level-summary.csv"
    if($stat.Count -ne 16 -or $data.Count -ne 144*$runs){throw "Bad table L$level"}
    $half=$data.Count/2
    $same=0
    for($i=0;$i -lt $half;$i++){
        $a=$data[$i]
        $b=$data[$i+$half]
        if($a.version -ne 'V83' -or $b.version -ne 'V84' -or $a.seed -ne $b.seed -or $a.player -ne $b.player -or $a.opponent -ne $b.opponent -or $a.carry -ne $b.carry){throw "Different conditions $i"}
        if($a.player -eq 'Nut' -or $a.opponent -eq 'Nut'){
            if($a.seconds -ne $b.seconds -or $a.result -ne $b.result -or $a.timeout -ne $b.timeout){throw "Nut result changed $i"}
            $same++
        }elseif([double]$b.seconds -le [double]$a.seconds){throw "Shorter at $i"}
    }
    if($same -ne 22*$runs){throw 'Missing guard duels'}
    foreach($s in $stat){
        $carry=if($s.opening -eq 'full'){'0'}else{'1'}
        $sub=$data | Where-Object {$_.carry -eq $carry -and $_.version -eq $s.version}
        $sub=switch($s.group){
            'all' {$sub}
            'noNut' {$sub|Where-Object {$_.player -ne 'Nut' -and $_.opponent -ne 'Nut'}}
            'oneNut' {$sub|Where-Object {($_.player -eq 'Nut') -xor ($_.opponent -eq 'Nut')}}
            'nutMirror' {$sub|Where-Object {$_.player -eq 'Nut' -and $_.opponent -eq 'Nut'}}
        }
        $times=[double[]]$sub.seconds | Sort-Object
        $mid=$times[$times.Count/2-1]
        if($times.Count -ne [int]$s.duels -or [math]::Abs($mid-[double]$s.medianSeconds) -gt .0051 -or @($times|Where-Object {$_ -ge 35 -and $_ -le 45}).Count -ne [int]$s.within35to45 -or ($sub|Measure-Object timeout -Sum).Sum -ne [int]$s.timeout){throw "Summary mismatch $s"}
        if($s.version -eq 'V84' -and $s.opening -eq 'full' -and $s.group -in 'noNut','oneNut','all' -and ($mid -lt 35 -or $mid -gt 45)){throw "Outside target $s"}
    }
    "PASS L$level $half paired openings, $same unchanged guard duels, $($half-$same) longer open duels, 16 summaries, 35-45s full-HP medians"
}
