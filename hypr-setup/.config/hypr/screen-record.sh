#!/usr/bin/env bash
# Toggle screen recording with a visible 3-second countdown.
# Keybind: Super + Alt + R
set -u

export PATH="/run/current-system/sw/bin:$HOME/.local/bin:$PATH"

VIDEO_DIR="$HOME/Videos"
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/screen-record"
LOCK_FILE="$STATE_DIR/lock"
OUT_FILE="$STATE_DIR/output-path"
LOG_FILE="$STATE_DIR/wf-recorder.log"
NOTIFY_ID=4242

mkdir -p "$VIDEO_DIR" "$STATE_DIR"

notify() {
    local urgency="$1" timeout="$2" summary="$3" body="$4"
    if command -v dunstify >/dev/null 2>&1; then
        dunstify -a "Screen Recorder" -u "$urgency" -t "$timeout" -r "$NOTIFY_ID" \
            "$summary" "$body" >/dev/null 2>&1 || true
    elif command -v notify-send >/dev/null 2>&1; then
        notify-send -u "$urgency" -t "$timeout" "$summary" "$body" >/dev/null 2>&1 || true
    elif command -v hyprctl >/dev/null 2>&1; then
        hyprctl notify 2 "$timeout" "rgb(ff3b30)" "$summary: $body" >/dev/null 2>&1 || true
    fi
}

update_waybar() {
    pkill -SIGRTMIN+8 -x waybar >/dev/null 2>&1 || true
}

is_recording() {
    pgrep -x wf-recorder >/dev/null 2>&1
}

stop_recording() {
    local pid out
    pid="$(pgrep -x wf-recorder | head -n1 || true)"
    if [ -z "$pid" ]; then
        update_waybar
        return 0
    fi

    out="$(cat "$OUT_FILE" 2>/dev/null || true)"
    kill -INT "$pid" 2>/dev/null || true

    # Give wf-recorder time to finalize the MP4 container.
    for _ in $(seq 1 50); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done

    update_waybar
    if [ -n "$out" ]; then
        notify normal 4000 "Recording saved" "$out"
    else
        notify normal 3000 "Recording stopped" ""
    fi
}

start_recording() {
    local out pid

    # Clear any old notification first.
    notify low 1 "Screen Recorder" ""

    for i in 3 2 1; do
        notify critical 950 "Screen recording starts in $i…" "Get ready"
        sleep 1
    done

    out="$VIDEO_DIR/rec-$(date +%Y%m%d-%H%M%S).mp4"

    # Full screen, video only. To include system audio, add:
    #   -a --audio-backend=pipewire \
    #   --audio=alsa_output.pci-0000_00_1b.0.analog-stereo.monitor
    # Close the lock fd in the child so later invocations can still toggle/stop.
    nohup wf-recorder -f "$out" >"$LOG_FILE" 2>&1 9>&- &
    pid=$!
    echo "$pid" >"$STATE_DIR/wf-recorder.pid"
    echo "$out" >"$OUT_FILE"

    sleep 0.5
    if ! kill -0 "$pid" 2>/dev/null; then
        rm -f "$STATE_DIR/wf-recorder.pid"
        notify critical 5000 "Screen recording failed" \
            "$(tail -n 3 "$LOG_FILE" | tr '\n' ' ')"
        update_waybar
        exit 1
    fi

    update_waybar
    notify normal 3500 "Recording started" \
        "$(basename "$out") — press Super+Alt+R to stop"
}

# Prevent double-starting while the countdown is running.
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    exit 0
fi

case "${1:-toggle}" in
    stop)
        stop_recording
        ;;
    *)
        if is_recording; then
            stop_recording
        else
            start_recording
        fi
        ;;
esac
