#!/usr/bin/env bash
set -euo pipefail

LIBRARY_DIR="/mnt/games/xodus"
CONTENT_DIR="${HOME}/.local/share/xodus-nexus/content/23fedb4b519949df62b717e7b4ed9e29"

usage() {
    cat <<'EOF'
Usage: warm-dlc-cache.sh [options]

Pre-populates <library-dir>/.xodus-dlc-cache/<package-id>/ from extracted
Nexus Launcher DLC content so Starfield's first launch after a DLC install
or repair uses instant hardlinks instead of copying ~20 GB during startup.

Options:
  --library-dir=PATH   Library parent directory holding .xodus-dlc-cache
                       (default: /mnt/games/xodus)
  --content-dir=PATH   Extracted Starfield DLC content directory
                       (default: ~/.local/share/xodus-nexus/content/23fedb4b519949df62b717e7b4ed9e29)
  -h, --help           Show this help message
EOF
}

for arg in "$@"; do
    case "$arg" in
        --library-dir=*)
            LIBRARY_DIR="${arg#*=}"
            ;;
        --content-dir=*)
            CONTENT_DIR="${arg#*=}"
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [ ! -d "$CONTENT_DIR" ]; then
    echo "Content directory not found: $CONTENT_DIR" >&2
    exit 1
fi

CACHE_DIR="${LIBRARY_DIR}/.xodus-dlc-cache"
mkdir -p "$CACHE_DIR"

warmed=0
for pkg_dir in "${CONTENT_DIR}"/*; do
    [ -d "$pkg_dir" ] || continue
    pkg_id="$(basename "$pkg_dir")"
    dst_dir="${CACHE_DIR}/${pkg_id}"
    mkdir -p "$dst_dir"

    echo "Warming cache for ${pkg_id} -> ${dst_dir}..."
    # Copy game payload files/directories, skipping .nexus-* and .xodus-* metadata
    while IFS= read -r -d '' entry; do
        name="$(basename "$entry")"
        case "$name" in
            .nexus-*|.xodus-*) continue ;;
        esac
        cp -au "$entry" "$dst_dir/"
    done < <(find "$pkg_dir" -mindepth 1 -maxdepth 1 -print0)

    warmed=$((warmed + 1))
done

echo "Done. Warmed ${warmed} DLC package(s) in ${CACHE_DIR}."
