#!/usr/bin/env bash
# Export Windows x64 and Linux x64 into build/, packed with the licences:
#   GODOT=/path/to/godot .github/export.sh v1.2.3
# The project must have been imported. The presets are ours, not the ones of
# whoever works on the project (export_presets.cfg is not in the repository).
set -euo pipefail
version="$1"
cp .github/presets.cfg export_presets.cfg

for target in windows linux; do
	dir="build/yet-another-vtt-$version-$target-x64"
	mkdir -p "$dir/licences"
	if [ "$target" = windows ]; then
		preset="Windows x64"; file="$dir/yet-another-vtt.exe"
	else
		preset="Linux x64"; file="$dir/yet-another-vtt.x86_64"
	fi
	"$GODOT" --headless --path . --export-release "$preset" "$file"
	# Godot may fail to export and still exit with 0.
	test -s "$file"
	"$GODOT" --headless --path . -s tools/engine_licences.gd -- "$dir/licences/godot-engine.txt"
	test -s "$dir/licences/godot-engine.txt"
	cp LICENSE "$dir/licences/LICENSE.txt"
	cp assets/tokens/CREDITS.md "$dir/licences/token-icons.md"
	cp assets/ui/tabler/LICENSE "$dir/licences/tabler-icons.txt"
	cp assets/forge/terrain/SOURCES.md "$dir/licences/terrain-photos.md"
done

cd build
python3 -m zipfile -c "yet-another-vtt-$version-windows-x64.zip" "yet-another-vtt-$version-windows-x64"
chmod +x "yet-another-vtt-$version-linux-x64/yet-another-vtt.x86_64"
tar -czf "yet-another-vtt-$version-linux-x64.tar.gz" "yet-another-vtt-$version-linux-x64"
