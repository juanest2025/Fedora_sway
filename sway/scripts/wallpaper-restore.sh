#!/bin/bash

FILE="$HOME/.config/sway/scripts/wallpaper"

[[ -f "$FILE" ]] || exit 0

IMAGE=$(cat "$FILE")

[[ -f "$IMAGE" ]] || exit 0

pkill -x swaybg 2>/dev/null
swaybg -i "$IMAGE" -m fill >/dev/null 2>&1 &
