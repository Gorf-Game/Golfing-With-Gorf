#!/bin/bash
# Sends the game as it is now to everyone who has the exe. Usage: tools/publish.sh <godot> <checkout of the godot-updates branch> "what changed"
# With --exe in front it starts a new exe instead: raise SHELL in scripts/update.gd first, and hand out ../dist/GolfingWithGorf-Godot.exe.
set -e; cd "$(dirname "$0")/.."
[ "$1" = --exe ] && { EXE=1; shift; }; G=$1; U=$(realpath "$2"); SHELL_N=$(sed -n 's/^const SHELL := \([0-9]*\).*/\1/p' scripts/update.gd); BASE=$U/base-$SHELL_N.pck
N=$(( $(grep -o '[0-9]*' build.json) ))
[ -n "$EXE" ] && [ -e "$BASE" ] && { echo "exe $SHELL_N is already out: raise SHELL"; exit 1; }
[ -z "$EXE" ] && { N=$((N+1)); echo "{\"build\": $N}" > build.json; }
$G --headless --import >/dev/null 2>&1
if [ -n "$EXE" ]; then mkdir -p ../dist; $G --headless --export-release Windows ../dist/GolfingWithGorf-Godot.exe >/dev/null 2>&1; $G --headless --export-pack Windows "$BASE" >/dev/null 2>&1; F=$(basename "$BASE")
else F=game-$N.pck; git -C "$U" rm -qf --ignore-unmatch 'game-*.pck'; $G --headless --export-patch Windows "$U/$F" --patches "$BASE" >/dev/null 2>&1; fi
printf '{"build": %d, "shell": %d, "sha256": "%s", "size": %d, "file": "%s"}\n' $N $SHELL_N "$(sha256sum "$U/$F" | cut -d' ' -f1)" "$(stat -c %s "$U/$F")" "$F" > "$U/latest.json"
cat "$U/latest.json"; git -C "$U" add -A; echo "now commit in $U ($3) and push it: that is what sends it out"
