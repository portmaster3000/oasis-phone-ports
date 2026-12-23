# One silent headless run of a PC port that writes the sound chip's output to a WAV (PS2_DUMP_AUDIO), for cutting a game's own menu
# sounds out by subtraction (tools-py\wavdiff.py). No window, nothing played aloud (headless has no sound device; PS2_VOLUME=0 as every
# test), below-normal priority, its OWN game folder games\<game>-t-phonesnd (never his). Written 2026-12-22.
# Usage: pc-menu-sounds.ps1 -Exe build\native-hp3\ps2run.exe -Iso "<path>" -Game hp3 -Name B -Frames 4500 -Presses "3600:down","3700:up" -Shots 3590,3650
param([string]$Exe,[string]$Iso,[string]$Game,[string]$Name,[int]$Frames,[string[]]$Presses=@(),[int[]]$Shots=@(),[string[]]$Extra=@())
Set-Location 'D:\ratchet-sources\ps2-native-recomp'
$env:PS2_VOLUME='0'; $env:PS2_GPU_LOW_POWER='1'; $env:PS2_EE_LIVE='1'
$env:Path = "$PWD\tools\portable\llvm-mingw\bin;" + $env:Path; $env:PS2_VU_CXX = "$PWD\tools\portable\llvm-mingw\bin\clang++.exe"
$g = "games\$Game-t-phonesnd"; New-Item -ItemType Directory -Force "$g\shots-$Name" | Out-Null
$env:PS2_DUMP_AUDIO = "D:\oasis-tools\android\logs\$Game-menu-sounds-$Name.wav"
$a = @('--disc',('"' + $Iso + '"'),'--game-dir',$g,'--memcard',"$g\test.ps2",'--frames',"$Frames",'--frames-dir',"$g\shots-$Name",'--frame-every','100000','--no-record')
foreach ($p in $Presses) { $a += '--press'; $a += $p }
foreach ($s in $Shots) { $a += '--frame-at'; $a += "$s" }
foreach ($e in $Extra) { $a += $e }   # extra runner arguments, e.g. --patches file (kh-skip study 2026-12-22)
$p = Start-Process -FilePath "$PWD\$Exe" -ArgumentList $a -PassThru -WindowStyle Hidden -RedirectStandardError "D:\oasis-tools\android\logs\$Game-menu-sounds-$Name.log" -RedirectStandardOutput "D:\oasis-tools\android\logs\$Game-menu-sounds-$Name.out"
$p.PriorityClass = 'BelowNormal'; $p.WaitForExit()
"run $Name exit $($p.ExitCode) wav $((Get-Item $env:PS2_DUMP_AUDIO -ErrorAction SilentlyContinue).Length)"
