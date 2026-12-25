#!/bin/bash
# uso: art/run.sh script.py nome... : costruisce in parallelo (max 4)
cd "$(dirname "$0")/.."; s=$1; shift; mkdir -p art/out
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c "tools/blender/blender.exe -b --factory-startup -P art/$s -- {} > art/out/{}.log 2>&1; grep -E '##|!!|rror:|line [0-9]+, in (<mod|[a-z_]+)' art/out/{}.log | tail -6"
