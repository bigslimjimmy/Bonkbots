#!/bin/bash
# Starts Bonk Bots. Works from Steam (Gaming Mode) and from the desktop.
exec "$HOME/.local/share/godot-4.8/godot" --path "$(dirname "$(readlink -f "$0")")"
