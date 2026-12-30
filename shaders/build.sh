#!/bin/sh
# Compiles the shaders after a change. Needs qsb from Qt's shader tools (qt6-shadertools).
cd "$(dirname "$0")" || exit 1
qsb=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
for file in outline.vert outline.frag cover.frag fade.frag; do
    "$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$file.qsb" "$file" || exit 1
done
