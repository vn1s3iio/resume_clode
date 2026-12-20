#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
case "${1:-}" in
  publish|watch)
    source_dir=${2-$(git config --local --get sync.folder || true)}
    if (( $# > 4 )) || [[ -z "$source_dir" ]]; then
      echo 'Usage: sync.sh publish|watch FOLDER [OWNER/REPO [BRANCH]]' >&2
      exit 2
    fi
    if (( $# >= 3 )); then
      repo=$3
    else
      url=$(git remote get-url origin) || exit 2
      case "$url" in
        https://github.com/*) repo=${url#https://github.com/} ;;
        git@github.com:*) repo=${url#git@github.com:} ;;
        ssh://git@github.com/*) repo=${url#ssh://git@github.com/} ;;
        *) echo 'Supply GitHub OWNER/REPO explicitly.' >&2; exit 2 ;;
      esac
      repo=${repo%.git}
    fi
    [[ -n "$repo" ]] || exit 2
    args=(-Source "$source_dir" -Repo "$repo")
    if (( $# == 4 )); then
      git check-ref-format --branch "$4" >/dev/null
      args+=(-Branch "$4")
    fi
    if [[ $1 == publish ]]; then
      exec powershell.exe -NoProfile -File "$root/Sync-Resume.ps1" -Daily "${args[@]}"
    fi
    exec powershell.exe -NoProfile -File "$root/Watch-Resume.ps1" "${args[@]}"
    ;;
  setup)
    (( $# == 1 )) || exit 2
    dest="$HOME/.local/share/sync-folders"
    alias_cmd='!bash "$HOME/.local/share/sync-folders/tools/sync.sh"'
    for mode in publish watch; do
      existing=$(git config --global --get "alias.$mode" || true)
      if [[ -n "$existing" && "$existing" != "$alias_cmd $mode" ]]; then
        echo "Global git $mode already exists. No changes made." >&2
        exit 1
      fi
    done
    mkdir -p "$dest/tools"
    cp "$root/Sync-Resume.ps1" "$root/Watch-Resume.ps1" "$dest/"
    cp "$root/tools/sync.sh" "$dest/tools/"
    for mode in publish watch; do
      git config --global "alias.$mode" "$alias_cmd $mode"
      # Migrate only the exact aliases created by the previous setup.
      if [[ "$(git -C "$root" config --local --get "alias.$mode" || true)" == "!bash tools/sync.sh $mode" ]]; then
        git -C "$root" config --local --unset "alias.$mode"
      fi
    done
    echo 'Ready: git publish / git watch'
    ;;
  *) echo 'Usage: bash tools/sync.sh {publish|watch|setup}' >&2; exit 2 ;;
esac
