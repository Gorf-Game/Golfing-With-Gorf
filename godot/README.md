# Golfing With Gorf in Godot

Open this folder in Godot 4.7.2 and press F5. Eighteen holes, alone or with up to three friends.

- `scripts/course.gd` the 18 holes, lakes, paths and surfaces. `tools/bake.tscn` works out the ground, trees and map from it: after changing the course, run `godot --headless tools/bake.tscn`.
- `scripts/ball.gd` clubs and ball flight. `scripts/swing.gd` the weighted swing, and what rough and sand do to it. From the fairway both match the browser version.
- `scripts/main.gd` what the player is doing, input, camera, scoring. `scripts/world.gd` scenery. `scripts/chase.gd` the camera that follows the ball. `scripts/golfer.gd` arms and clubs. `scripts/buggy.gd` the buggy. `scripts/held.gd` the scorecard (`card.gd`) and rangefinder (`scope.gd`) in your hands. `scripts/map.gd` the maps. `scripts/hud.gd` screens. `scripts/feedback.gd` the swing panel. `scripts/spin.gd` where you choose your spin; what it does is in `Swing.effect`. `scripts/sfx.gd` plays the sounds (each kind has its own volume), which `tools/sounds.py` makes. `scripts/meter.gd` the frame rate counter (F3). `scripts/spot.gd` the small view from above of where you would land. `tools/textures.py` makes the gravel, sand and clouds.
- `scripts/net.gd` links up to four players directly, and finds them by a 4-letter code. `scripts/party.gd` keeps the group on the same hole. `scripts/other.gd` draws the other golfers.
- `scripts/look.gd` everything a golfer can wear or look like, and how a look is saved and sent: only ever add choices to the end of a list, because looks are kept as numbers. `scripts/figure.gd` the golfer's body, arms and hands, which bend to hold what they are given. `scripts/wardrobe.gd` the "Your golfer" screen. `tools/figure.py <folder> [parts]` models every part (it needs numpy, scikit-image and fast-simplification), and `godot --headless tools/figure.tscn -- <folder>` turns them into `assets/figure`.
- `net/` the official Godot WebRTC add-on (github.com/godotengine/webrtc-native, commit 9cf2e59), built with `scons target=template_release platform=windows use_mingw=yes build_profile=build_profile.json`, stripped and gzipped. The game unpacks it to its own folder when you host or join. Its licences are in `net/LICENSES.txt`.
- `scripts/update.gd` keeps the exe up to date.
- `tests/` run with `godot --headless tests/play.tscn` (also `drive`, `clubs`, `feedback`, `quit`, `dress`), and `flight.tscn` / `swing.tscn` with the file from `tests/data` after `--`. `clicks`, `look`, `screens`, `wardrobe` and `friends` need a window. `tests/net.sh` and `tests/party.sh` run several copies that join each other, and need a PeerJS server (`npm i peer`). `tests/update.sh <godot>` tries every kind of update.

## Sending out a change

The exe fetches changes from the `godot-updates` branch. Check that branch out somewhere, run `tools/publish.sh <godot> <that folder> "what changed"`, then commit and push there.
A new exe is only needed for a new engine version or a change to `update.gd`: raise `SHELL` in it and run `tools/publish.sh --exe <godot> <that folder>`.
