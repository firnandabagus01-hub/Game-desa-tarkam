#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DEST="${PROJECT_ROOT}/assets/animations/soccer_mocap_pack05"
TEMP_DIR="$(mktemp -d)"
ARCHIVE="${TEMP_DIR}/Tarkam-Soccer-Mocap-Evaluation.zip"
trap 'rm -rf "$TEMP_DIR"' EXIT

TOKEN="${GH_TOKEN:-}"
unset GH_TOKEN || true
if [ -z "$TOKEN" ]; then
  if ! command -v gh >/dev/null 2>&1; then
    echo "GAGAL: GitHub CLI (gh) belum tersedia. Pasang gh atau sediakan GH_TOKEN melalui environment." >&2
    exit 1
  fi
  if ! TOKEN="$(gh auth token 2>/dev/null)"; then
    echo "GAGAL: GitHub belum login. Jalankan gh auth login di Termux." >&2
    exit 1
  fi
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "GAGAL: Python belum tersedia. Pasang dengan: pkg install python" >&2
  exit 1
fi
if [ -z "$TOKEN" ]; then
  echo "GAGAL: autentikasi GitHub tidak tersedia. Jalankan gh auth login." >&2
  exit 1
fi

mkdir -p "$DEST"
AUTH_HEADER="${TEMP_DIR}/auth-header"
umask 077
printf 'Authorization: Bearer %s\n' "$TOKEN" > "$AUTH_HEADER"
unset TOKEN
curl --fail --location --silent --show-error \
  --header "@$AUTH_HEADER" \
  -H "Accept: application/vnd.github.raw+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  "https://api.github.com/repos/firnandabagus01-hub/tarkam-mocap-intake/contents/Tarkam-Soccer-Mocap-Evaluation.zip" \
  --output "$ARCHIVE"
rm -f "$AUTH_HEADER"

python3 - "$ARCHIVE" "$DEST" <<'PY'
import hashlib, os, sys, zipfile

archive, destination = sys.argv[1], sys.argv[2]
wanted = [
    "01_Dribble_01_ue5.fbx",
    "02_Dribble_02_ue5.fbx",
    "08_Side_Foot_Kick_ue5.fbx",
    "09_Power_Kick_ue5.fbx",
    "15_Goalkeeper_Save_01_ue5.fbx",
    "18_Defending_01_ue5.fbx",
    "19_Defending_02_ue5.fbx",
]
if not zipfile.is_zipfile(archive):
    raise SystemExit("GAGAL: arsip mocap bukan ZIP yang valid.")
os.makedirs(destination, exist_ok=True)
with zipfile.ZipFile(archive) as z:
    members = {}
    for name in z.namelist():
        base = name.rsplit("/", 1)[-1]
        if base in wanted and not name.endswith("/"):
            members.setdefault(base, []).append(name)
    missing = [name for name in wanted if len(members.get(name, [])) != 1]
    if missing:
        raise SystemExit("GAGAL: file FBX hilang atau duplikat: " + ", ".join(missing))
    for name in wanted:
        data = z.read(members[name][0])
        if not data.startswith(b"Kaydara FBX Binary"):
            raise SystemExit("GAGAL: format FBX tidak valid: " + name)
        path = os.path.join(destination, name)
        with open(path, "wb") as output:
            output.write(data)
        print(name, len(data), hashlib.sha256(data).hexdigest())
print("TUJUH ANIMASI SEPAK BOLA TERSIMPAN DI assets/animations/soccer_mocap_pack05")
PY
