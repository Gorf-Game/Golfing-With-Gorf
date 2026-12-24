#!/bin/bash
# Three copies play a few holes together by themselves; the host leaves early. Usage: tests/party.sh <godot> <address of a PeerJS server>
G=$1; S=$2; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
p(){ XDG_DATA_HOME=$D/$1 timeout 230 $G --headless tests/party.tscn -- "$S" "$1" "$2" "$D/code" "$3" "$4" 3 2>&1 | grep --line-buffered -vE 'Godot|^$|Leak|cleanup'; }
p Ann host 3 2 & p Bob join 3 0 & p Cat join 3 0 & wait
