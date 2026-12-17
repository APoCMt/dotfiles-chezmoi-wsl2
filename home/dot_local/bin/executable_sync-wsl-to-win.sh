#!/bin/bash
#
# sync.sh — Mirror the current directory to a target directory via rsync,
#            respecting .gitignore and deleting stale files at destination.
#
# USAGE:
#   ./sync.sh <target-dir> [--dry-run]
#
# ARGS:
#   target-dir   Destination path. Accepts POSIX paths or Windows drive-letter
#                paths (e.g. C:\Users\me\backup) when run under WSL.
#   --dry-run    Optional. Preview changes without writing/deleting anything.
#
# NOTES:
#   - Uses --delete: destination is made to exactly mirror the source.
#     Always run with --dry-run first if unsure.
#   - Refuses to sync if target resolves to '/', empty, or a path nested
#     inside the source directory.
#
set -euo pipefail

INIT_DIR="$PWD"
TARGET="${1:-}"
DRY_RUN="${2:-}"

usage() {
  echo "Usage: $0 <target-dir> [--dry-run]" >&2
  exit 1
}

[ -z "$TARGET" ] && usage

# Fail fast with a clear message if required tools are missing
for cmd in rsync realpath; do
  command -v "$cmd" >/dev/null 2>&1 || {
    echo "Error: '$cmd' not found." >&2
    exit 1
  }
done

# Normalize Windows-style backslashes before path resolution
CLEAN_TARGET="${TARGET//\\//}"

# Windows drive-letter path (e.g. C:/Users/...) -> resolve via wslpath
# Otherwise treat as a POSIX path and resolve normally
if [[ "$CLEAN_TARGET" =~ ^[a-zA-Z]:/ ]]; then
  command -v wslpath >/dev/null 2>&1 || {
    echo "Error: wslpath not available for Windows path '$TARGET'." >&2
    exit 1
  }
  RESOLVED_TARGET="$(wslpath -u "$CLEAN_TARGET")" || {
    echo "Error: failed to resolve '$TARGET' via wslpath." >&2
    exit 1
  }
else
  RESOLVED_TARGET="$(realpath -m "$CLEAN_TARGET")"
fi

# Safety guards — protect against --delete wiping something unintended
[ -z "$RESOLVED_TARGET" ] && {
  echo "Error: resolved target is empty." >&2
  exit 1
}
[ "$RESOLVED_TARGET" = "/" ] && {
  echo "Error: refusing to sync to '/'." >&2
  exit 1
}
case "$RESOLVED_TARGET/" in
"$INIT_DIR"/*)
  echo "Error: target is inside source directory." >&2
  exit 1
  ;;
esac

RSYNC_ARGS=(-avh --progress --delete)

# Respect .gitignore if present; .git/ excluded explicitly since
# .gitignore doesn't always list itself
if [ -f "$INIT_DIR/.gitignore" ]; then
  RSYNC_ARGS+=(--filter=":- $INIT_DIR/.gitignore" --exclude=".git/")
fi

if [ "$DRY_RUN" = "--dry-run" ]; then
  RSYNC_ARGS+=(--dry-run)
  echo "[DRY RUN] Syncing: $INIT_DIR -> $RESOLVED_TARGET"
else
  echo "Syncing: $INIT_DIR -> $RESOLVED_TARGET"
fi

rsync "${RSYNC_ARGS[@]}" "${INIT_DIR%/}/" "${RESOLVED_TARGET%/}/"
