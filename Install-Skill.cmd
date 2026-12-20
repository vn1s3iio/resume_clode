@echo off
py -3 "%~dp0install_skill.py"
if errorlevel 1 (echo Installation failed. Check Python 3.10+ and the repository files.)
pause
