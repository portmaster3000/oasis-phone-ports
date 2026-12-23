# TEST: the PC Deadlocked runner, headless and muted, in a scratch game folder (copies only; his own game folder, cache and card are
# not touched), below-normal priority. Captures the code in memory at the frame the phone stops at. Args: frames, capture frame, bases.
param([int]$Frames = 14, [string]$At = "10", [string]$Bases = "0x003A0000", [string]$MoreText = "")
$root = 'D:\ratchet-sources\ps2-native-recomp'; $probe = 'D:\oasis-tools\android\pc-dl-probe'
$env:PS2_VOLUME = '0'; $env:PS2_VU_LIVE = '0'; $env:PS2_EE_LIVE = "$probe\ee-live"; $env:PS2_VU0_PARK_COMPILED = '1'
$env:PS2_CAPTURE_AOT_DIR = "$probe\cap"; $env:PS2_CAPTURE_AOT_FRAMES = $At; $env:PS2_CAPTURE_AOT_BASES = $Bases
$env:PS2_VU_CXX = "$root\tools\portable\llvm-mingw\bin\clang++.exe"; $env:PS2_DXC_DIR = 'D:/oasis-tools/dxc-2611/x64'
$env:Path = "$root\tools\portable\llvm-mingw\bin;" + $env:Path
$iso = 'C:\Users\dusti\Documents\New folder (3)\Ratchet - Deadlocked (USA) (En,Fr,Es).iso'
$p = Start-Process -FilePath "$root\build\native-deadlocked\ps2run.exe" -ArgumentList (@('--disc', "`"$iso`"", '--frames', "$Frames", '--game-dir', $probe) + ($MoreText -split " " | Where-Object { $_ })) -WorkingDirectory $root -NoNewWindow -PassThru -RedirectStandardOutput 'D:\oasis-tools\android\logs\pc-dl-probe.out' -RedirectStandardError 'D:\oasis-tools\android\logs\pc-dl-probe.err'
try { $p.PriorityClass = 'BelowNormal' } catch {}
if (-not $p.WaitForExit(540000)) { Stop-Process -Id $p.Id -Force; 'TIMED OUT, stopped my own test process' } else { "exit $($p.ExitCode)" }
