#!/usr/bin/env bash
# Power menu for the waybar power button
set -euo pipefail

options=$(printf '%s\n' \
  "Lock" \
  "Logout" \
  "Suspend" \
  "Reboot" \
  "Shutdown")

# Find a launcher. Vicinae's dmenu closes on focus loss because
# home.nix sets close_on_focus_loss = true, so prefer wofi if possible.
wofi_bin=$(command -v wofi 2>/dev/null || true)
if [ -z "$wofi_bin" ]; then
  # wofi is present in the Nix store even though it isn't on PATH yet.
  wofi_bin=$(ls -d /nix/store/*-wofi-*/bin/wofi 2>/dev/null | head -n 1 || true)
fi

if [ -n "$wofi_bin" ] && [ -x "$wofi_bin" ]; then
  chosen=$(printf '%s\n' "$options" | "$wofi_bin" --dmenu --prompt "Power" --width 240 --height 280 --cache-file /dev/null) || exit 0
elif command -v rofi >/dev/null 2>&1; then
  chosen=$(printf '%s\n' "$options" | rofi -dmenu -p "Power" -i) || exit 0
elif command -v vicinae >/dev/null 2>&1; then
  chosen=$(printf '%s\n' "$options" | vicinae dmenu --placeholder "Power" --navigation-title "Power Menu" -W 360 -H 420) || exit 0
elif command -v fuzzel >/dev/null 2>&1; then
  chosen=$(printf '%s\n' "$options" | fuzzel --dmenu --prompt "Power: ") || exit 0
else
  command -v notify-send >/dev/null 2>&1 && \
    notify-send "Power menu" "No menu launcher found (wofi/rofi/vicinae/fuzzel)."
  exit 1
fi

case "$chosen" in
  Lock)     hyprlock ;;
  Logout)   hyprctl dispatch exit ;;
  Suspend)  systemctl suspend ;;
  Reboot)   systemctl reboot ;;
  Shutdown) systemctl poweroff ;;
esac
