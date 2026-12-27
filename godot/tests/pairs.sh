#!/bin/bash
# Four copies play a team game by themselves; Bob concedes the 1st if they reach the green, and Dan leaves in the middle of a swing on the 2nd. Usage: tests/pairs.sh <godot> <address of a PeerJS server> <format: 1 alternate shot, 2 scramble in teams, 3 scramble together>
G=$1; S=$2; F=$3; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
p(){ XDG_DATA_HOME=$D/$1 timeout 200 $G --headless tests/pairs.tscn -- "$S" "$1" "$2" "$D/code" 3 "$F" "$3" 2>&1 | grep --line-buffered -E '^ *[0-9.]+ [A-Z][a-z]+:|SCRIPT ERROR|res://(scripts/(sides|party|main)|tests/pairs)'; }
p Ann host 0 & p Bob join 0 & p Cat join 0 & p Dan join 2 & wait
