#!/bin/bash
# Eight copies play free play by themselves, and must agree on where the buggies are. Usage: tests/crowd.sh <godot> <address of a PeerJS server> [holes]
G=$1; S=$2; H=${3:-2}; D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
p(){ XDG_DATA_HOME=$D/$1 timeout 180 $G --headless tests/crowd.tscn -- "$S" "$1" "$2" "$D/code" 8 "$H" >"$D/$1.log" 2>&1; }
p Ann host & for n in Bob Cat Dan Eve Fay Gus Hal; do p $n join & done; wait
grep -hE '^ *[0-9.]+ [A-Z][a-z]+:|SCRIPT ERROR' "$D"/*.log
echo "$(grep -h BUGGIES "$D"/*.log | sort | uniq -c)"
[ "$(grep -h BUGGIES "$D"/*.log | wc -l) $(grep -h BUGGIES "$D"/*.log | sort -u | wc -l)" = "8 1" ] && echo "ok   all eight agree on the buggies" || echo "FAIL the buggies are not in the same places"
