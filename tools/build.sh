#!/usr/bin/env bash
# Kiểm tra kiểu rồi đóng gói hai bản: bash tools/build.sh
#   build/SpiritBeastRealm.rbxl        giao diện thường (src/look/smooth.luau)
#   build/SpiritBeastRealm-pixel.rbxl  giao diện pixel  (src/look/pixel.luau)
# RBXL=đường/dẫn.rbxl để đổi chỗ ghi (bản pixel thêm đuôi -pixel)
T="$(cd "$(dirname "$0")" && pwd)"; cd "$T/.."; OUT=${RBXL:-$PWD/build/SpiritBeastRealm.rbxl}; mkdir -p "$(dirname "$OUT")"
"$T/bin/rojo" sourcemap default.project.json -o "$T/bin/sourcemap.json" >/dev/null &&
"$T/bin/luau-lsp" analyze --sourcemap "$T/bin/sourcemap.json" --defs "$T/bin/types.d.luau" --ignore "**/Packages/**" src 2>&1 | grep "^src" | sort -u
"$T/bin/rojo" build -o "$OUT" && ls -la "$OUT"
# bản pixel: cùng dự án, chỉ thay file Look
P="$PWD/pixel-$$.project.json"; trap 'rm -f "$P"' EXIT
sed 's#src/look/smooth.luau#src/look/pixel.luau#' default.project.json > "$P"
"$T/bin/rojo" build "$P" -o "${OUT%.rbxl}-pixel.rbxl" && ls -la "${OUT%.rbxl}-pixel.rbxl"
