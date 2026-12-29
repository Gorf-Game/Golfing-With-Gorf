#!/bin/bash
# Usage: tests/title.sh <godot> [address of a PeerJS server] (from the godot folder)
G=$1; T=$(mktemp -d); mkdir "$T/web"; P=$((20000 + RANDOM % 20000)); trap 'kill $W 2>/dev/null; rm -rf "$T"' EXIT
(cd "$T/web" && exec python3 -I -m http.server $P >/dev/null 2>&1) & W=$!; sleep 1
head -c 3000000 /dev/urandom > "$T/web/game-new.pck"; S=$(sha256sum "$T/web/game-new.pck" | cut -d' ' -f1)
XDG_DATA_HOME=$T/data timeout 90 $G --headless tests/title.tscn -- --update-from=http://127.0.0.1:$P $2 2>&1 | while read -r L; do echo "$L"
[ "$L" = waiting ] && echo "{\"build\": 9999, \"shell\": $(sed -n "s|^const SHELL := \([0-9]*\).*|\1|p" scripts/update.gd), \"sha256\": \"$S\", \"size\": 3000000, \"file\": \"game-new.pck\"}" > "$T/web/latest.json"; done
