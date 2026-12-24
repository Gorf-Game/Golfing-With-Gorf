# Golfing With Gorf in Godot

Open this folder in Godot 4.7.2 and press F5. One hole so far, single player.

- `scripts/course.gd` course shape, trees and surfaces. The ground shader repeats the shapes in `shaders/course.gdshaderinc`.
- `scripts/ball.gd` clubs and ball flight. `scripts/swing.gd` the weighted swing. Both match the browser version exactly.
- `scripts/main.gd` what the player is doing, input, camera, scoring. `scripts/world.gd` scenery. `scripts/golfer.gd` arms and clubs. `scripts/hud.gd` screens. `scripts/feedback.gd` the swing panel. `scripts/sfx.gd` sound.
- `tests/` run with `godot --headless tests/play.tscn`, and `flight.tscn` / `swing.tscn` with the file from `tests/data` after `--`. `clubs` hits every club. `clicks`, `look` and `screens` need a window.
- Export: `godot --headless --export-release Windows ../dist/GolfingWithGorf-Godot.exe`
