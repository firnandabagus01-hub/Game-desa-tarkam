#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

bash "${PROJECT_ROOT}/tools/stage-youth-models.sh" "$PROJECT_ROOT"
bash "${PROJECT_ROOT}/tools/stage-soccer-mocap.sh" "$PROJECT_ROOT"

echo "SEMUA ASET VISUAL DAN ANIMASI PEMAIN SIAP UNTUK GODOT OFFLINE"
