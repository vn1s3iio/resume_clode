#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
case "${1:-}" in
  publish) exec powershell.exe -NoProfile -File ./Sync-Resume.ps1 -Daily ;;
  watch) exec powershell.exe -NoProfile -File ./Watch-Resume.ps1 ;;
  setup)
    git rev-parse --show-toplevel >/dev/null
    for mode in publish watch; do
      existing=$(git config --get "alias.$mode" || true)
      if [[ -n "$existing" && "$existing" != "!bash tools/sync.sh $mode" ]]; then
        echo "Existing alias git $mode left unchanged. Use bash tools/sync.sh $mode." >&2
        exit 1
      fi
    done
    for mode in publish watch; do
      git config --local "alias.$mode" "!bash tools/sync.sh $mode"
    done
    echo 'Ready: git publish / git watch'
    ;;
  *) echo 'Usage: bash tools/sync.sh {publish|watch|setup}' >&2; exit 2 ;;
esac
