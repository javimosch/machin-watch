#!/usr/bin/env bash
set -euo pipefail
MACHIN="${MACHIN:-machin}"
"$MACHIN" encode watch.src > watch.mfl
"$MACHIN" build watch.mfl -o machin-watch
echo "built ./machin-watch"
