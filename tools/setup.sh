#!/usr/bin/env bash
# Tải công cụ cho máy Linux x86_64. Chạy một lần: bash tools/setup.sh   (thêm "art" để cài cả phần dựng ảnh)
set -e
T="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$T/bin"; cd "$T/bin"
get() { [ -x "$1" ] && return; curl -fsSL "$2" -o "$1.zip"; python3 -m zipfile -e "$1.zip" "x_$1"; mv "$(find "x_$1" -type f -name "$1" | head -1)" .; chmod +x "$1"; rm -r "x_$1" "$1.zip"; }
get rojo https://github.com/rojo-rbx/rojo/releases/download/v7.6.1/rojo-7.6.1-linux-x86_64.zip
get lune https://github.com/lune-org/lune/releases/download/v0.10.4/lune-0.10.4-linux-x86_64.zip
get luau-lsp https://github.com/JohnnyMorganz/luau-lsp/releases/download/1.58.0/luau-lsp-linux-x86_64.zip
[ -f types.d.luau ] || curl -fsSL https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau -o types.d.luau
mkdir -p "$T/art/data" "$T/art/out" "$T/view/data" "$T/view/out"
if [ "$1" = art ]; then (cd "$T/art" && npm ci --silent); (cd "$T/view" && npm ci --silent); fi
ls "$T/bin"
