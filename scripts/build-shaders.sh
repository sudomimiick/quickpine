#!/bin/sh
# Compiles the shell's shaders (modules/wallpaper/shaders/*.frag) into the .qsb
# files Qt Quick loads. Needs qt6-shadertools (sudo pacman -S qt6-shadertools).
#   build-shaders.sh               build them all
#   build-shaders.sh --if-needed   only the ones missing or older than their .frag
# The shell runs it with --if-needed the first time the interactive wallpaper is
# on, so you only need it by hand after editing a .frag.

dir=$(cd "$(dirname "$0")/.." && pwd)/modules/wallpaper/shaders
only_needed=false
[ "$1" = --if-needed ] && only_needed=true

qsb=""
for c in qsb6 qsb-qt6 qsb /usr/lib/qt6/bin/qsb /usr/lib/qt/bin/qsb; do
    if command -v "$c" >/dev/null 2>&1; then
        qsb=$(command -v "$c")
        break
    fi
done

status=0
for frag in "$dir"/*.frag; do
    [ -e "$frag" ] || continue
    out="$frag.qsb"
    if $only_needed && [ -s "$out" ] && [ "$out" -nt "$frag" ]; then
        continue
    fi
    if [ -z "$qsb" ]; then
        echo "can't build the shader: install qt6-shadertools (sudo pacman -S qt6-shadertools)" >&2
        exit 2
    fi
    # SPIR-V always; GLSL for OpenGL (the usual Qt Quick backend on Linux) and GLES
    if "$qsb" --glsl "100 es,120,150,330" -o "$out.part" "$frag"; then
        mv -f "$out.part" "$out"
        echo "built $(basename "$out")"
    else
        rm -f "$out.part"
        echo "couldn't build $(basename "$frag")" >&2
        status=1
    fi
done
exit $status
