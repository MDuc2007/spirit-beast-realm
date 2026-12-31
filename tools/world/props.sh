#!/usr/bin/env bash
# Xem gần đồ trang trí: ZONE=snow bash tools/world/props.sh out_ten tent lamp oak:1.2   → tools/world/out/<out_ten>_props.png
T="$(cd "$(dirname "$0")/.." && pwd)"; export RBXL=${RBXL:-$T/../build/SpiritBeastRealm.rbxl}; O=$1; shift
cd "$T/world" && ../bin/lune run props.luau "$@" && DATA=data/props.json PRE=${O}_ SIZE=${SIZE:-960x420} COLS=${COLS:-2} node shot.mjs props
