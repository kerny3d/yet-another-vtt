#!/usr/bin/env bash
# Download Godot into ~/godot and, with "templates", the export templates for
# Windows and Linux x64. What is already there (the cache) is kept.
set -euo pipefail
base="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable"

if [ ! -x ~/godot/godot ]; then
	curl -fsSL -o /tmp/godot.zip "$base/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip"
	echo "$GODOT_SHA512  /tmp/godot.zip" | sha512sum -c -
	mkdir -p ~/godot
	unzip -q -p /tmp/godot.zip "Godot_v${GODOT_VERSION}-stable_linux.x86_64" > ~/godot/godot
	chmod +x ~/godot/godot
fi

templates=~/.local/share/godot/export_templates/${GODOT_VERSION}.stable
if [ "${1:-}" = templates ] && [ ! -f "$templates/linux_release.x86_64" ]; then
	curl -fsSL -o /tmp/templates.tpz "$base/Godot_v${GODOT_VERSION}-stable_export_templates.tpz"
	echo "$TEMPLATES_SHA512  /tmp/templates.tpz" | sha512sum -c -
	mkdir -p "$templates"
	unzip -q -j -o /tmp/templates.tpz templates/version.txt templates/windows_release_x86_64.exe \
		templates/linux_release.x86_64 -d "$templates"
	rm /tmp/templates.tpz
fi
