#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DEST="${PROJECT_ROOT}/assets/characters/youth"
mkdir -p "$DEST"

declare -A slugs=(
  [teen-character-rigged.glb]="teen-character"
  [teen-girl-rigged.glb]="teen-girl"
  [hoodie-teen-rigged.glb]="hoodie-teen"
  [child-rigged.glb]="child"
)

for file in "${!slugs[@]}"; do
  slug="${slugs[$file]}"
  referer="https://grab3d.com/models/characters/$slug/"
  output="$DEST/$file"
  echo "Mengunduh model CC0: $file"
  curl --fail --location --retry 3 --retry-delay 2 \
    --user-agent "Mozilla/5.0" --referer "$referer" \
    "https://grab3d.com/dl/$slug-rigged/$file" -o "$output"
  magic="$(od -An -tx1 -N4 "$output" | tr -d ' \n')"
  if [ "$magic" != "676c5446" ]; then
    echo "GAGAL: $file bukan file GLB yang valid." >&2
    exit 1
  fi
  size="$(wc -c < "$output" | tr -d ' ')"
  if [ "$size" -le 1000000 ]; then
    echo "GAGAL: ukuran $file terlalu kecil ($size bytes)." >&2
    exit 1
  fi
  sha256sum "$output"
done

echo "SEMUA MODEL ANAK/REMAJA TERSIMPAN DI assets/characters/youth DAN SIAP DIIMPOR GODOT"
