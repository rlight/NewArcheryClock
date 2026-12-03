#!/bin/bash
# Starts the Archery Clock on Linux (Ubuntu): server (in the background) + full-screen display.
# Leave the display with Alt+F4. Stop everything with linux/stop-clock.sh.
#   --no-display   start only the server (the display runs on another device)
#   --foreground   stay attached to the browser and return when it closes (used by kiosk-session)
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
ROOT="$PWD"; DATA="${ARCHERYCLOCK_DATA:-$ROOT/data}"; mkdir -p "$DATA"
MODE="${1:-}"
say() { echo "$*"; }
fail() { echo "$*" >&2; [ -t 0 ] && [ -t 1 ] && read -r -p "Press Enter"; exit 1; }

echo "$(date '+%Y-%m-%d %H:%M:%S') start-clock (${MODE:-with display})" >>"$DATA/start.log" 2>/dev/null

NODE=$(command -v node || command -v nodejs || ls /usr/bin/node /usr/local/bin/node /snap/bin/node 2>/dev/null | head -1)
[ -n "$NODE" ] || fail "Node.js is not installed. Run linux/install.sh first."
PORT=$("$NODE" -e 'try{console.log(JSON.parse(require("fs").readFileSync(process.argv[1])).server.port||8765)}catch{console.log(8765)}' "$DATA/settings.json" 2>/dev/null || echo 8765)
[ -n "${PORT:-}" ] || PORT=8765

up() { curl -sf -m 3 "http://127.0.0.1:$PORT/api/info" 2>/dev/null | grep -q '"urls"'; }
keep_awake() {   # no sleep and no blank screen for as long as the server (pid $1) runs
  if command -v gnome-session-inhibit >/dev/null && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    setsid nohup gnome-session-inhibit --inhibit idle:suspend --reason "Archery Clock is running" tail --pid="$1" -f /dev/null >/dev/null 2>&1 &
  elif command -v systemd-inhibit >/dev/null; then
    setsid nohup systemd-inhibit --what=idle:sleep --who="Archery Clock" --why="The clock is running" tail --pid="$1" -f /dev/null >/dev/null 2>&1 &
  fi
  if [ -n "${DISPLAY:-}" ] && command -v xset >/dev/null; then xset s off -dpms >/dev/null 2>&1; fi
}
if ! up; then
  # setsid: the server must outlive the terminal or desktop session that started it
  ARCHERYCLOCK_DATA="$DATA" setsid nohup "$NODE" "$ROOT/server/server.js" >"$DATA/server.log" 2>"$DATA/server-error.log" </dev/null &
  echo $! >"$DATA/server.pid"
  for _ in $(seq 40); do up && break; sleep 0.25; done
  up || fail "The clock server did not start. See $DATA/server-error.log"
  keep_awake "$(cat "$DATA/server.pid")"
fi
[ "$MODE" = "--no-display" ] && exit 0

URL="http://127.0.0.1:$PORT/display/"
if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  say "The clock server is running, but this session has no screen to open the display on."
  say "Open $URL in a browser on this computer, or control it from another device on port $PORT."
  say "To make this computer boot straight into the clock, run: linux/install.sh --kiosk"
  exit 0
fi

BROWSER=""
for b in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge microsoft-edge-stable brave-browser; do
  if command -v "$b" >/dev/null; then BROWSER=$b; break; fi
done
if [ -z "$BROWSER" ]; then
  # Firefox fallback: it needs one click on the page before it will play sound.
  say "Tip: install Chromium (sudo snap install chromium) or Google Chrome for automatic sound."
  if command -v firefox >/dev/null; then setsid nohup firefox --kiosk "$URL" >/dev/null 2>&1 &
  elif command -v xdg-open >/dev/null; then xdg-open "$URL" >/dev/null 2>&1
  else fail "No web browser found. Install one with: sudo snap install chromium"; fi
  exit 0
fi

# A snap browser may only write inside its own folder under ~/snap, so its profile goes there.
PROFILE="${XDG_DATA_HOME:-$HOME/.local/share}/NewArcheryClock/browser-profile"
case "$BROWSER" in
  chromium*) if [ -e /snap/bin/chromium ]; then PROFILE="$HOME/snap/chromium/common/NewArcheryClock/browser-profile"; fi ;;
  brave-browser) if [ -e /snap/bin/brave ]; then PROFILE="$HOME/snap/brave/common/NewArcheryClock/browser-profile"; fi ;;
esac
mkdir -p "$(dirname "$PROFILE")"
FLAGS=(--kiosk "--app=$URL" --no-first-run --no-default-browser-check --autoplay-policy=no-user-gesture-required
  "--user-data-dir=$PROFILE" --noerrdialogs --disable-session-crashed-bubble --hide-crash-restore-bubble
  --password-store=basic --disable-features=Translate,TranslateUI)
# CLOCK_WINDOW="W,H" (set by kiosk-session): with no window manager the browser needs its size spelled out
if [ -n "${CLOCK_WINDOW:-}" ]; then FLAGS+=(--ozone-platform=x11 --window-position=0,0 "--window-size=$CLOCK_WINDOW"); fi

if [ "$MODE" = "--foreground" ]; then
  rm -rf "$PROFILE"      # fresh profile: no "restore pages?" bubble after a power cut
  "$BROWSER" "${FLAGS[@]}" >/dev/null 2>&1
else
  setsid nohup "$BROWSER" "${FLAGS[@]}" >/dev/null 2>&1 &
fi
exit 0
