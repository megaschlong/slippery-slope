#!/usr/bin/env bash
# Run a command on a private, headless KWin (1920x1080) instead of the desktop,
# so captures and benchmarks neither appear on nor take input from the user's
# screens. The compositor starts on first use and is left running.
# Usage: tools/headless.sh <command...>     (headless.sh stop ends it)
set -euo pipefail
socket="slope-look"
state="${XDG_RUNTIME_DIR:-/tmp}/$socket.d"
if [ "${1:-}" = stop ]; then
  [ -f "$state/pid" ] && kill "$(cat "$state/pid")" 2>/dev/null || true
  rm -rf "$state"; exit 0
fi
if ! { [ -f "$state/pid" ] && kill -0 "$(cat "$state/pid")" 2>/dev/null && [ -S "${XDG_RUNTIME_DIR}/$socket" ]; }; then
  mkdir -p "$state/config" "$state/data"
  rm -f "$state/pid"
  # The compositor gets its own D-Bus (dbus-run-session). On the desktop's
  # session bus it attaches to the real KWin's global-shortcut service, and
  # when it exits it marks all of KWin's actions inactive: Alt+Tab, Alt+F4,
  # Meta+D and the rest stop working until relogin (2026-12-03).
  # sh records KWin's own PID and execs it, so `headless.sh stop` reaches it.
  # Permission checks are off so that tools/real_input.py may press keys in it.
  XDG_CONFIG_HOME="$state/config" XDG_DATA_HOME="$state/data" KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 \
    setsid dbus-run-session -- sh -c 'echo $$ > "$1/pid"; exec kwin_wayland --virtual --width 1920 --height 1080 --socket "$2" --no-lockscreen' \
    sh "$state" "$socket" > "$state/kwin.log" 2>&1 &
  for _ in $(seq 1 50); do [ -s "$state/pid" ] && break; sleep 0.1; done
  for _ in $(seq 1 50); do [ -S "${XDG_RUNTIME_DIR}/$socket" ] && break; sleep 0.2; done
  [ -S "${XDG_RUNTIME_DIR}/$socket" ] || { echo "headless KWin did not start (see $state/kwin.log)" >&2; exit 1; }
fi
exec env -u DISPLAY WAYLAND_DISPLAY="$socket" SDL_VIDEODRIVER=wayland "$@"
