#!/bin/bash
# Runs the packed game through every kind of update, against a small local host. Usage: tests/update.sh <godot> (from the godot folder)
G=$1; T=$(mktemp -d); export XDG_DATA_HOME=$T/data; D="$T/data/godot/app_userdata/Golfing With Gorf/update"; mkdir -p "$T/web" "$XDG_DATA_HOME"
cp build.json "$T/keep"; trap 'cp "$T/keep" build.json; rm -f scripts/zz_new.gd*; kill $W 2>/dev/null; rm -rf "$T"' EXIT
V=$(sed -n "s/^const SHELL := \([0-9]*\).*/\1/p" scripts/update.gd); N=$(grep -o '[0-9]*' build.json); $G --headless --export-pack Windows "$T/base.pck" >/dev/null 2>&1
echo "{\"build\": $((N+1))}" > build.json
printf 'class_name ZzNew\nstatic func hi() -> void: print("NEW CODE RUNS")\n' > scripts/zz_new.gd # a class the exe has never heard of
cp scripts/hud.gd "$T/hud.gd"; sed -i 's/^func _start() -> void:$/&\n\tZzNew.hi()/' scripts/hud.gd
$G --headless --import >/dev/null 2>&1; $G --headless --export-patch Windows "$T/web/game-new.pck" --patches "$T/base.pck" >/dev/null 2>&1
cp "$T/hud.gd" scripts/hud.gd; cp "$T/keep" build.json; rm -f scripts/zz_new.gd*; $G --headless --import >/dev/null 2>&1
echo "whole game $(stat -c %s "$T/base.pck") bytes, update $(stat -c %s "$T/web/game-new.pck") bytes"
tell(){ echo "{\"build\": $1, \"shell\": ${3:-$V}, \"sha256\": \"$2\", \"size\": 1, \"file\": \"game-new.pck\"}" > "$T/web/latest.json"; }
S=$(sha256sum "$T/web/game-new.pck" | cut -d' ' -f1); P=$((20000 + RANDOM % 20000))
(cd "$T/web" && exec python3 -I -m http.server $P >/dev/null 2>&1) & W=$!; sleep 1
go(){ (cd "$T" && timeout 25 $G --headless --main-pack "$T/base.pck" --quit-after ${Q:-500} -- --update-from=${U:-http://127.0.0.1:$P} >"$T/log" 2>&1); C=$?; R=$(grep -c 'NEW CODE RUNS' "$T/log"); E=$(grep -c 'SCRIPT ERROR' "$T/log"); }
ok(){ if [ "$1" = "$2" ]; then echo "ok    $3"; else echo "WRONG $3: $1, not $2"; F=1; fi; }
go; ok "$R$E" 00 "no news: the exe's own game starts"
tell $((N+1)) "$(echo x | sha256sum | cut -d' ' -f1)"; go; ok "$(ls "$D" | grep -c pck)" 0 "a download that does not match is thrown away"
tell $((N+1)) "$S" $((V+1)); go; ok "$(ls "$D" 2>/dev/null | grep -c pck)" 0 "an update for a newer exe is left alone"
tell $((N+1)) "$S"; go; ok "$R$(ls "$D" | grep -c 'game-.*pck')" 01 "an update is fetched while the old game runs"
go; ok "$R$E" 10 "and starts the next time"
U=http://127.0.0.1:9 go; ok "$R$E" 10 "also with no connection"
echo junk >> "$D/game-$((N+1)).pck"; U=http://127.0.0.1:9 go; ok "$R$E" 00 "a damaged one is not used"
go; go; ok "$R" 1 "and is fetched again"
echo '{"tries":2}' > "$D/starting.json"; go; ok "$R$E" 00 "one that never reached the title screen is dropped"
go; ok "$R" 0 "and not fetched again"
exit ${F:-0}
