#!/usr/bin/env bash
# Compiles the shaders. Needs qt6-shadertools; the .qsb files are committed.
set -eu
cd "$(dirname "$0")/../config/quickshell/shaders"
for f in *.frag; do /usr/lib/qt6/bin/qsb --glsl "300 es,330" -o "$f.qsb" "$f"; done
