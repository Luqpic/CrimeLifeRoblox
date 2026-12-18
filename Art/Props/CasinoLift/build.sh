#!/bin/sh
# Builds both casino lift cabs from cab.sculta (2026-12-18): the top one behind the vault door (Workspace.Lifts.CasinoTop,
# inside 6 x 2.57 x 8.4 in a niche 2.84 deep, the vault slabs as its doors, the opening 6.95 high so the floor indicator sits on the lintel) and the underground one (Workspace.Lifts.CasinoUnder, inside
# 6.6 x 5.5 x 8.2 clear of its sliding doors 6.34 x 8.14). Writes <name>.glb and <name>.png here.
# usage: sh build.sh     (npx sculta-3d)
cd "$(dirname "$0")"
build() {
	name=$1; shift
	{ printf '%s\n' "$@"; cat cab.sculta; } | npx -y sculta-3d eval --strict --scene --out "$name.glb" --render "$name.png" --view iso
}
build CasinoLiftTop "W = 6.0" "D = 2.57" "H = 8.4" "OW = 5.4" "OH = 6.95" "TF = 0.15" "TB = 0.12" "FT = 0.03" "CT = 0.2"
# (the underground cab keeps its own sliding doors and their frame: its Front is not used, its walls stop 0.3 short of
# the doors so they slide open past them, and its floor is lengthened under the doors in Studio)
build CasinoLiftUnder "W = 6.6" "D = 5.5" "H = 8.2" "OW = 6.34" "OH = 8.14" "TF = 0.3" "TB = 0.3" "FT = 0.3" "CT = 0.3"
