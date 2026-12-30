#!/bin/bash
# Makes the download: a folder with the official Godot exe (untouched, only renamed), the game's data and the official WebRTC add-on as plain files.
# Usage: tools/folder.sh <checkout of the godot-updates branch> <official export templates .tpz> <where the .zip goes> [<godot>]
# With <godot> the exe gets the golf icon and the game's name. That changes nothing but its resources, yet it is then no longer a file that antivirus programs know.
# The data is then the game as it is in this checkout, not the old base, so a new player has nothing to download at first. Only do that on the commit of the build that is live.
set -e; cd "$(dirname "$0")/.."; U=$(realpath "$1"); TPZ=$(realpath "$2"); OUT=$(realpath "$3"); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
SHELL_N=$(sed -n 's/^const SHELL := \([0-9]*\).*/\1/p' scripts/update.gd); D="$T/Golfing With Gorf"; mkdir -p "$D/webrtc/lib"
echo "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079  $TPZ" | sha512sum -c - # from SHA512-SUMS.txt of Godot 4.7.2
curl -sSfL -o "$T/webrtc.zip" https://github.com/godotengine/webrtc-native/releases/download/1.2.0-stable/godot-extension-webrtc.zip
echo "d52a59e684a46999508ad11ed19cf9b14bd787eb5682b28b3018c958c9b9f535  $T/webrtc.zip" | sha256sum -c -
python3 -I - "$TPZ" "$T/webrtc.zip" "$D" <<'P'
import sys, zipfile
tpz, web, d = sys.argv[1:]
open(d + "/GolfingWithGorf.exe", "wb").write(zipfile.ZipFile(tpz).read("templates/windows_release_x86_64.exe"))
z = zipfile.ZipFile(web)
for n in z.namelist():
	if n == "webrtc/webrtc.gdextension" or n.startswith("webrtc/LICENSE") or n.endswith("windows.template_release.x86_64.dll"): open(d + "/" + n, "wb").write(z.read(n))
P
if [ -n "$4" ]; then mkdir "$T/icon"; "$4" --headless --export-release Windows "$T/icon/GolfingWithGorf.exe" >/dev/null 2>&1
	[ "$(grep -o '[0-9]*' build.json)" = "$(sed 's/.*"build": \([0-9]*\).*/\1/' "$U/latest.json")" ] || { echo "this is not the build that is live"; exit 1; }
	cp "$T/icon/GolfingWithGorf.exe" "$T/icon/GolfingWithGorf.pck" "$D/"
else cp "$U/base-$SHELL_N.pck" "$D/GolfingWithGorf.pck"; fi
printf 'Golfing With Gorf\r\n\r\nUnzip the whole folder first, then start GolfingWithGorf.exe.\r\nKeep the files together: the exe is the Godot engine, the .pck is the game, and webrtc is what connects players.\r\nThe game updates itself.\r\n\r\nIf Windows warns that it does not know the game, click More info, then Run anyway. It is not signed.\r\n\r\nHow to play, known problems and credits: https://github.com/Gorf-Game/Golfing-With-Gorf\r\nMade with Godot Engine, https://godotengine.org/license\r\n' > "$D/Read me.txt"
rm -f "$OUT"; python3 -I - "$T" "$OUT" <<'P'
import os, sys, zipfile
t, out = sys.argv[1:]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
	for r, _, fs in os.walk(t + "/Golfing With Gorf"):
		for f in sorted(fs): z.write(os.path.join(r, f), os.path.relpath(os.path.join(r, f), t))
P
sha256sum "$OUT"
