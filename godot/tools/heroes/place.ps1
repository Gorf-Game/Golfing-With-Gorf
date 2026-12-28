# builds both golfers, puts them in the game with their marks, and imports them
param([switch]$noBuild)
$r="$env:USERPROFILE\Documents\Golf test golfers"; $g="$r\source\Golfing-With-Gorf-godot-first-hole\godot"
if(-not $noBuild){ & ([scriptblock]::Create([IO.File]::ReadAllText("$r\work\wear.ps1"))) -stage 'none' -parts @('head','wear','hair','costume','export') | ? { $_ -notmatch 'Missing image|NOTE' } }
foreach($w in 'man','woman'){ Copy-Item "$r\work\$w.glb" "$g\assets\heroes\$w.glb" -Force }
$m="class_name HeroMarks`n## Where the marks of the brands go on the models of Hero, and some heights. Printed by tools/heroes.`n"
foreach($w in 'man','woman'){ $m+="const $($w.ToUpper()) := "+([IO.File]::ReadAllText("$r\work\marks_$w.txt").Trim().Replace('"chest": 1','"chest_y": 1'))+"`n" }
[IO.File]::WriteAllText("$g\scripts\hero_marks.gd",$m)
& "$r\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path $g --import 2>&1 | % {"$_"} | Select-String 'ERROR' | Select-Object -First 6