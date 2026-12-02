#!/usr/bin/env bash

# Terminate already running watchdog and bar instances
if [ -f /tmp/polybar-watchdog.pid ]; then
    OLD_PID=$(cat /tmp/polybar-watchdog.pid 2>/dev/null)
    if [ -n "$OLD_PID" ] && kill -0 "$OLD_PID" 2>/dev/null; then
        kill "$OLD_PID" 2>/dev/null || true
    fi
    rm -f /tmp/polybar-watchdog.pid
fi
killall -q polybar 2>/dev/null || true

# Wait until the processes have been shut down
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.2; done

export DISPLAY="${DISPLAY:-:0.0}"

# Launch Polybar inside a resilient watchdog loop (recovers from XRandR / lid events)
setsid bash -c '
    echo $$ > /tmp/polybar-watchdog.pid
    trap "killall -q polybar 2>/dev/null || true; rm -f /tmp/polybar-watchdog.pid; exit 0" TERM INT
    : > /tmp/polybar.log
    while xset q >/dev/null 2>&1; do
        # Wait until at least one active monitor is reported by XRandR
        while ! xrandr --listmonitors 2>/dev/null | grep -qE "^ [0-9]+:"; do
            sleep 0.5
        done
        polybar main -c "$HOME/.config/polybar/config.ini" >> /tmp/polybar.log 2>&1
        sleep 1
    done
' </dev/null >/dev/null 2>&1 &
