@echo off
setlocal DisableDelayedExpansion
git -C "%~dp0." -c "alias.sync-setup=!bash tools/sync.sh setup" sync-setup
