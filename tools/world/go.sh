#!/usr/bin/env bash
# Dựng ảnh các đảo: bash tools/world/go.sh best   (nhóm khác: boats docks joins sea aerial gateway marks1 marks2)
T="$(cd "$(dirname "$0")/.." && pwd)"; export RBXL=${RBXL:-$T/../build/SpiritBeastRealm.rbxl}; mkdir -p "$T/world/data" "$T/world/out"; [ -e "$T/world/node_modules" ] || ln -s ../art/node_modules "$T/world/node_modules"
cd "$T/world" && ../bin/lune run docks.luau && EYES=$(UPS=1 node eyes.mjs "$@") ../bin/lune run export.luau && node shot.mjs "$@"
