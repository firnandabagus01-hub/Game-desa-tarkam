#!/usr/bin/env bash
# TARKAM SORE — fetch only the verified free humanoid base bodies.
# Run from any directory: bash tools/fetch_free_assets.sh
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHAR_DIR="$ROOT/assets/characters/base_bodies"
ANIM_DIR="$ROOT/assets/animations/vinish"
REPORT="$ROOT/asset-download-report.txt"
mkdir -p "$CHAR_DIR" "$ANIM_DIR"

log() { printf '%s\n' "$*" | tee -a "$REPORT"; }
: > "$REPORT"
log "TARKAM SORE — FREE ASSET DOWNLOAD"
log "Project: $ROOT"
log "Policy: Rp0, no account, no billing, no paid credits."

command -v curl >/dev/null 2>&1 || { log "ERROR: curl belum tersedia."; exit 1; }
command -v sha256sum >/dev/null 2>&1 || { log "ERROR: sha256sum belum tersedia."; exit 1; }

download() {
  local url="$1" destination="$2"
  if [[ -s "$destination" ]]; then
    log "SKIP (sudah ada): $destination"
    return
  fi
  log "DOWNLOAD: $destination"
  curl --fail --location --retry 3 --retry-delay 2 --connect-timeout 20 "$url" -o "$destination"
  [[ -s "$destination" ]] || { log "ERROR: file kosong: $destination"; exit 1; }
  log "OK: $(basename "$destination") ($(wc -c < "$destination") bytes)"
}

BASE="https://characters.vinish.dev/h1-base-bodies"
download "$BASE/man-slim.glb" "$CHAR_DIR/man-slim.glb"
download "$BASE/man-average.glb" "$CHAR_DIR/man-average.glb"
download "$BASE/man-heavy.glb" "$CHAR_DIR/man-heavy.glb"
download "$BASE/man-short.glb" "$CHAR_DIR/man-short.glb"

# This animation archive is optional; body GLBs already contain Idle, Walk, Run and Wave.
download "https://models.vinish.dev/animations/animations.zip" "$ANIM_DIR/animations.zip"

# Keep a local copy of the exact CC BY 4.0 legal code and creator attribution.
download "https://creativecommons.org/licenses/by/4.0/legalcode.txt" "$CHAR_DIR/CC-BY-4.0.txt"
cat > "$CHAR_DIR/ATTRIBUTION.txt" <<'EOF'
Base Bodies by vinish.dev
Source: https://vinish.dev/free-3d-models/base-bodies
License: Creative Commons Attribution 4.0 International (CC BY 4.0)
Required credit: "Base Bodies" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0
The models may be adapted and used commercially under CC BY 4.0; preserve this attribution.
EOF

(
  cd "$ROOT"
  sha256sum assets/characters/base_bodies/*.glb assets/animations/vinish/animations.zip > assets/ASSET_SHA256SUMS.txt
)
log "SHA-256:"
cat "$ROOT/assets/ASSET_SHA256SUMS.txt" | tee -a "$REPORT"
log "DONE. GLB base bodies are now in the project. Animation archive is downloaded but not yet retargeted."
log "Report: $REPORT"

if command -v termux-clipboard-set >/dev/null 2>&1; then
  cat "$REPORT" | termux-clipboard-set && log "OUTPUT COPIED TO ANDROID CLIPBOARD."
else
  log "Clipboard unavailable; report saved at: $REPORT"
fi
