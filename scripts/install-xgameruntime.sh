#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"
DLL_SRC="${REPO_ROOT}/artifacts/xgameruntime.dll"
COMPAT_ID="${1:-5175d08fcae56c8c}"
PFX_DIR="${HOME}/.local/share/xodus-nexus/compatdata/${COMPAT_ID}/pfx"

if [ ! -f "$DLL_SRC" ]; then
    echo "Missing artifact: $DLL_SRC" >&2
    exit 1
fi

if [ ! -d "${PFX_DIR}/drive_c/windows/system32" ]; then
    echo "Wine prefix not found: $PFX_DIR" >&2
    echo "Usage: $0 [compatdata-id]" >&2
    exit 1
fi

# Verify SHA256 before installing
(cd "${REPO_ROOT}/artifacts" && sha256sum -c SHA256SUMS)

# Note: Nexus Launcher strips WINEDLLOVERRIDES on launch and integrity-checks ~/.local/share/xodus-nexus/runtimes/,
# so the patched DLL must live in the game's compatdata prefix system32 with a user.reg override.
install -m 755 "$DLL_SRC" "${PFX_DIR}/drive_c/windows/system32/xgameruntime.dll"
echo "Installed xgameruntime.dll -> ${PFX_DIR}/drive_c/windows/system32/xgameruntime.dll"

USER_REG="${PFX_DIR}/user.reg"
if [ -f "$USER_REG" ]; then
    if grep -q '"xgameruntime"="native,builtin"' "$USER_REG"; then
        echo "DLL override already present in ${USER_REG}."
    else
        cp "$USER_REG" "${USER_REG}.bak.$(date +%s)"
        if grep -q '^\[Software\\\\Wine\\\\DllOverrides\]' "$USER_REG"; then
            python3 - "$USER_REG" <<'PY'
import sys
path = sys.argv[1]
with open(path, 'r', encoding='utf-8', errors='replace') as f:
    lines = f.readlines()
out = []
inserted = False
for line in lines:
    out.append(line)
    if not inserted and line.startswith('[Software\\\\Wine\\\\DllOverrides]'):
        out.append('"xgameruntime"="native,builtin"\n')
        inserted = True
with open(path, 'w', encoding='utf-8') as f:
    f.writelines(out)
PY
            echo "Added \"xgameruntime\"=\"native,builtin\" to ${USER_REG}."
        else
            printf '\n[Software\\\\Wine\\\\DllOverrides]\n"xgameruntime"="native,builtin"\n' >> "$USER_REG"
            echo "Created [Software\\\\Wine\\\\DllOverrides] section with xgameruntime override in ${USER_REG}."
        fi
    fi
fi

CCC_SRC="${REPO_ROOT}/configs/Starfield.ccc"
CCC_DST_DIR="${PFX_DIR}/drive_c/users/steamuser/Documents/My Games/Starfield"
if [ -f "$CCC_SRC" ]; then
    mkdir -p "$CCC_DST_DIR"
    if [ -f "${CCC_DST_DIR}/Starfield.ccc" ]; then
        cp "${CCC_DST_DIR}/Starfield.ccc" "${CCC_DST_DIR}/Starfield.ccc.bak.$(date +%s)"
    fi
    cp "$CCC_SRC" "${CCC_DST_DIR}/Starfield.ccc"
    echo "Installed Starfield.ccc -> ${CCC_DST_DIR}/Starfield.ccc"
fi
