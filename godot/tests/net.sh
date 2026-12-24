#!/bin/bash
# Joining, leaving and refusals, between several copies on this computer. Usage: tests/net.sh <godot> <address of a PeerJS server, e.g. ws://127.0.0.1:9000/peerjs?key=peerjs>
G=$1; S=$2; p(){ timeout 60 $G --headless tests/net.tscn -- "$S" "$@" 2>&1 | grep -E 'joined|sees|FAILED|ERROR'; }
C=t$RANDOM
echo "-- three join one host at the same moment, a fifth is refused, one leaves"
p ann host $C 14 & sleep 2; p bob join $C 12 & p cat join $C 12 & p dan join $C 7 & sleep 5; p eve join $C 5 & wait
echo "-- no such game"; p fay join none$C 20
