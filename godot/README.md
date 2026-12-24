# Golfing With Gorf in Godot

Open this folder in Godot 4.7.2 and press F5. Eighteen holes, single player for now.

- `scripts/course.gd` the 18 holes, lakes, paths and surfaces. `tools/bake.tscn` works out the ground, trees and map from it: after changing the course, run `godot --headless tools/bake.tscn`.
- `scripts/ball.gd` clubs and ball flight. `scripts/swing.gd` the weighted swing, and what rough and sand do to it. From the fairway both match the browser version.
- `scripts/main.gd` what the player is doing, input, camera, scoring. `scripts/world.gd` scenery. `scripts/golfer.gd` arms and clubs. `scripts/buggy.gd` the buggy. `scripts/held.gd` the scorecard (`card.gd`) and rangefinder (`scope.gd`) in your hands. `scripts/map.gd` the maps. `scripts/hud.gd` screens. `scripts/feedback.gd` the swing panel. `scripts/sfx.gd` sound.
- `scripts/update.gd` keeps the exe up to date.
- `tests/` run with `godot --headless tests/play.tscn` (also `drive`, `clubs`, `feedback`, `quit`), and `flight.tscn` / `swing.tscn` with the file from `tests/data` after `--`. `clicks`, `look` and `screens` need a window. `tests/update.sh <godot>` tries every kind of update.

## Sending out a change

The exe fetches changes from the `godot-updates` branch. Check that branch out somewhere, run `tools/publish.sh <godot> <that folder> "what changed"`, then commit and push there.
A new exe is only needed for a new engine version or a change to `update.gd`: raise `SHELL` in it and run `tools/publish.sh --exe <godot> <that folder>`.
