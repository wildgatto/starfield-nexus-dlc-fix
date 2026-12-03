#!/usr/bin/env bash
set -euo pipefail

COMPAT_ID="5175d08fcae56c8c"
REMOVE_CACHE=0
RESTORE_ASAR=0
LIBRARY_DIR="/mnt/games/xodus"

for arg in "$@"; do
    case "$arg" in
        --remove-cache)
            REMOVE_CACHE=1
            ;;
        --restore-asar)
            RESTORE_ASAR=1
            ;;
        --library-dir=*)
            LIBRARY_DIR="${arg#--library-dir=}"
            ;;
        -h|--help)
            cat <<EOF
Usage: $0 [compatdata-id] [--remove-cache] [--restore-asar] [--library-dir=/path/to/xodus]

Removes the patched prefix xgameruntime.dll, its Wine user.reg override, and Starfield.ccc.
Saves under Documents/My Games/Starfield/Saves/ and DLC files under ~/.local/share/xodus-nexus/content/ are left untouched.

Options:
  --remove-cache         Also delete <library-dir>/.xodus-dlc-cache (~20 GB staging cache)
  --restore-asar         Restore /opt/nexus-launcher/resources/app.asar from app.asar.bak (uses sudo)
  --library-dir=PATH     Library parent directory holding .xodus-dlc-cache (default: /mnt/games/xodus)
EOF
            exit 0
            ;;
        -*)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
        *)
            COMPAT_ID="$arg"
            ;;
    esac
done

if command -v pgrep >/dev/null 2>&1 && pgrep -if 'Starfield\.exe' >/dev/null 2>&1; then
    echo "Starfield.exe appears to be running. Please close the game before rolling back." >&2
    exit 1
fi

PFX_DIR="${HOME}/.local/share/xodus-nexus/compatdata/${COMPAT_ID}/pfx"
if [ ! -d "$PFX_DIR" ]; then
    echo "Wine prefix not found: $PFX_DIR" >&2
    exit 1
fi

DLL_DST="${PFX_DIR}/drive_c/windows/system32/xgameruntime.dll"
if [ -f "$DLL_DST" ]; then
    rm -f "$DLL_DST"
    echo "Removed $DLL_DST"
else
    echo "Not present: $DLL_DST"
fi

USER_REG="${PFX_DIR}/user.reg"
if [ -f "$USER_REG" ] && grep -q '^"xgameruntime"="native,builtin"$' "$USER_REG"; then
    cp "$USER_REG" "${USER_REG}.uninstall.bak.$(date +%s)"
    python3 - "$USER_REG" <<'PY'
import sys
path = sys.argv[1]
with open(path, 'r', encoding='utf-8', errors='replace') as f:
    lines = f.readlines()
out = [line for line in lines if line.strip() != '"xgameruntime"="native,builtin"']
with open(path, 'w', encoding='utf-8') as f:
    f.writelines(out)
PY
    echo "Removed \"xgameruntime\"=\"native,builtin\" from $USER_REG"
else
    echo "No xgameruntime override found in $USER_REG"
fi

DOCS_DIR="${PFX_DIR}/drive_c/users/steamuser/Documents/My Games/Starfield"
CCC_DST="${DOCS_DIR}/Starfield.ccc"
if [ -f "$CCC_DST" ]; then
    rm -f "$CCC_DST"
    echo "Removed $CCC_DST"
    latest_ccc_bak="$(ls -1t "${CCC_DST}.bak."* 2>/dev/null | head -n 1 || true)"
    if [ -n "$latest_ccc_bak" ]; then
        echo "Note: previous Starfield.ccc backup found at $latest_ccc_bak"
    fi
else
    echo "Not present: $CCC_DST"
fi

CACHE_DIR="${LIBRARY_DIR}/.xodus-dlc-cache"
if [ "$REMOVE_CACHE" -eq 1 ]; then
    if [ -d "$CACHE_DIR" ]; then
        rm -rf "$CACHE_DIR"
        echo "Removed $CACHE_DIR"
    else
        echo "Not present: $CACHE_DIR"
    fi
elif [ -d "$CACHE_DIR" ]; then
    echo "Kept DLC staging cache at $CACHE_DIR (re-run with --remove-cache to delete it)"
fi

ASAR="/opt/nexus-launcher/resources/app.asar"
ASAR_BAK="/opt/nexus-launcher/resources/app.asar.bak"
if [ "$RESTORE_ASAR" -eq 1 ]; then
    if [ -f "$ASAR_BAK" ]; then
        sudo cp "$ASAR_BAK" "$ASAR"
        echo "Restored $ASAR from $ASAR_BAK"
    else
        echo "Backup not found: $ASAR_BAK (reinstall nexus-launcher-bin to restore app.asar)" >&2
        exit 1
    fi
elif [ -f "$ASAR_BAK" ]; then
    echo "Note: to restore Nexus Launcher app.asar as well, run:"
    echo "  sudo cp $ASAR_BAK $ASAR"
    echo "  (or re-run with --restore-asar)"
fi

echo "Rollback complete. Game saves were not modified."
