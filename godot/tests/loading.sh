#!/bin/bash
# Two copies go into a round together, and back out of it. Usage: tests/loading.sh <godot> <address of a PeerJS server, e.g. ws://127.0.0.1:9000/peerjs?key=peerjs>
G=$1; S=$2; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
p(){ XDG_DATA_HOME=$D/$1 timeout 60 $G --headless tests/loading.tscn -- "$S" "$1" "$D/code" 2>&1 | grep --line-buffered -E '^ok|FAIL|problems|SCRIPT ERROR'; }
p Ann & p Bob & wait
