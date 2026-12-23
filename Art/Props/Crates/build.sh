#!/bin/sh
# Makes both loot crates again: Sculta shape -> Blender (chamfers, Body + Lid, UVs, AO bake, ink shells) -> paint.py
# (standard.png, premium.png) -> StageCrateStandard.glb, StageCratePremium.glb -> checks -> renders/.
# usage: sh build.sh [standard|premium]      needs npx, uv, Blender 5.2
set -e
cd "$(dirname "$0")"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
B="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
PY="nice uv run -q --with pillow --with numpy --with scipy python"
for n in ${1:-standard premium}; do
	nice npx -y sculta-3d eval --strict --scene --out "$TMP/$n.glb" "$n.sculta"
	nice -n 10 "$B" -b --factory-startup --python-exit-code 1 -P crates.py -- geo "$n" "$TMP"
	$PY paint.py "$n" "$TMP"
	nice -n 10 "$B" -b --factory-startup --python-exit-code 1 -P crates.py -- out "$n" "$TMP"
	nice -n 10 "$B" -b --factory-startup --python-exit-code 1 -P crates.py -- check "$n" "$TMP"
	$PY compare.py "$n" "$TMP"
done
