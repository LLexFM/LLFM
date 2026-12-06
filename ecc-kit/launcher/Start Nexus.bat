@echo off
rem Double-click to run the Nexus pre-flight checks and start Claude Code.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start-nexus.ps1" %*
