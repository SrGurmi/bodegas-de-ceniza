#!/bin/sh
# Regenera art/tiles.png, art/tileset.tres y content/room_templates/*.tscn.
set -e
cd "$(dirname "$0")/.."
godot --headless -s res://tools/generate_content.gd
godot --headless --import >/dev/null 2>&1 || true
godot --headless -s res://tools/generate_content.gd
godot --headless --import >/dev/null 2>&1 || true
