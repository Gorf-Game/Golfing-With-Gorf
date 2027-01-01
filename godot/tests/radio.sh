#!/bin/bash
# The radio in the buggies, with stations of its own on this computer. Needs node and ffmpeg. Usage: tests/radio.sh <godot> [<folder for pictures, which needs a display>]
cd "$(dirname "$0")/.."; G=$1; D=$(mktemp -d); trap 'kill $N; rm -rf "$D"' EXIT
m(){ ffmpeg -v error -f lavfi -i "aevalsrc='0.3*sin(2*PI*(200+40*t)*t)+0.1*random(0)|0.3*sin(2*PI*(300+25*t)*t)+0.1*random(1)':s=$1:d=12" -c:a libmp3lame -ar $1 -b:a $2k -ac $3 -write_xing 0 -id3v2_version 0 "$D/$1_$2k.mp3"; }
m 44100 128 2; m 48000 64 2; m 22050 32 1; m 44100 320 2
node tests/servers/station.cjs 9377 "$D" & N=$!; sleep .5
timeout 170 $G $([ "$2" ] || echo --headless) tests/radio.tscn -- http://127.0.0.1:9377 "$D" $2 2>&1 | grep -E '^ok|^FAIL|^problems|ERROR|  at:'
