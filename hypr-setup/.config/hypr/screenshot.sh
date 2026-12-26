#!/usr/bin/env bash
set -euo pipefail

mode="${1:-area}"
out_dir="$HOME/Pictures/Screenshots"
mkdir -p "$out_dir"
out_file="$out_dir/screenshot-$(date +%Y%m%d-%H%M%S).png"

if [ "$mode" = "full" ]; then
    if command -v satty >/dev/null 2>&1; then
        grim - | satty --filename - --output-filename "$out_file" --copy-command wl-copy --early-exit
    else
        grim "$out_file" && wl-copy < "$out_file"
    fi
else
    region="$(slurp)" || exit 0
    if command -v satty >/dev/null 2>&1; then
        grim -g "$region" - | satty --filename - --output-filename "$out_file" --copy-command wl-copy --early-exit
    else
        grim -g "$region" "$out_file" && wl-copy < "$out_file"
    fi
fi
