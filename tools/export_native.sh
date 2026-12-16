#!/usr/bin/env bash
set -euo pipefail
luca_project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$luca_project_root/releases/native/windows-0.4.1" "$luca_project_root/releases/native/linux-0.4.1"
godot --headless --path "$luca_project_root/native" --editor --import --quit
godot --headless --path "$luca_project_root/native" --export-release 'Windows Desktop'
godot --headless --path "$luca_project_root/native" --export-release 'Linux Desktop'
python3 "$luca_project_root/tools/package_native.py"
