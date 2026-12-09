#!/bin/bash
# One-time setup for the Archery Clock on Linux (written for Ubuntu; other apt-based systems should work).
#  - installs Node.js 20 or newer if it is missing, or updates it when apt or snap installed it
#  - opens the clock's port in the firewall (ufw) when the firewall is on
#  - desktop computer: adds an "Archery Clock" launcher and can start the clock at login
#  - computer with no desktop (Ubuntu Server): can make it a dedicated clock that boots straight
#    into the full-screen display
# Options (skip the questions):
#   --kiosk          dedicated clock: boot straight into the full-screen display
#   --autostart      desktop: start the clock at login        --no-autostart   don't
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
ROOT="$PWD"
KIOSK=""; AUTO=""
for a in "$@"; do
  case "$a" in
    --kiosk) KIOSK=yes ;;
    --autostart) AUTO=yes ;;
    --no-autostart) AUTO=no ;;
    *) echo "unknown option $a"; exit 1 ;;
  esac
done
SUDO=sudo; [ "$(id -u)" = 0 ] && SUDO=""
pause() { if [ -t 0 ] && [ -t 1 ]; then read -r -p "Press Enter"; fi; }
ask() {   # ask "question": yes only on an explicit y; never blocks when nobody is at the keyboard
  [ -t 0 ] || return 1
  local a; read -r -p "$1 (y/N) " a; [[ "$a" =~ ^[yY] ]]
}
have() { command -v "$1" >/dev/null 2>&1; }
apt_install() { $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"; }
node_major() { node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0; }
echo "New ArcheryClock setup"; echo

# ---- Node.js ----
NEED=20
install_node() {
  local cand=""
  if have apt-get; then
    $SUDO apt-get update -q || true
    cand=$(apt-cache policy nodejs 2>/dev/null | awk '/Candidate:/{print $2}' | sed 's/^[0-9]*://; s/[^0-9].*//')
  fi
  if [ "${cand:-0}" -ge "$NEED" ] 2>/dev/null; then
    echo "Installing Node.js $cand from Ubuntu's packages..."; apt_install nodejs
  elif have snap; then
    # This Ubuntu's own Node.js is too old: take the newest long-term-support release from the Snap Store.
    local ch; ch=$(snap info node 2>/dev/null | awk '$1 ~ /^[0-9]+\/stable:$/ && $2 ~ /^[0-9]/ {sub("/stable:","",$1); if ($1 % 2 == 0 && $1+0 > m) m = $1+0} END {if (m) print m}')
    echo "Installing Node.js ${ch:-22} from the Snap Store..."; $SUDO snap install node --classic --channel="${ch:-22}/stable"
  else
    echo "Node.js $NEED or newer is needed. Install the LTS version from https://nodejs.org, then run this again."; pause; exit 1
  fi
  hash -r
}
if ! have node; then
  install_node
elif [ "$(node_major)" -lt "$NEED" ]; then
  echo "Node.js $(node --version) is too old (the clock needs $NEED or newer)."; install_node
elif snap list node >/dev/null 2>&1; then
  # Pull the current release so security fixes in the runtime itself (not just in the clock) land
  # every time setup is re-run.
  echo "Node.js $(node --version) found; checking the Snap Store for an update..."; $SUDO snap refresh node || true
elif have dpkg && dpkg -s nodejs >/dev/null 2>&1; then
  echo "Node.js $(node --version) found; checking for an update..."
  $SUDO apt-get update -q || true; $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --only-upgrade nodejs || true
else
  echo "Node.js $(node --version) found (not installed by apt or snap). Keep it current from https://nodejs.org."
fi
hash -r
if ! have node || [ "$(node_major)" -lt "$NEED" ]; then
  echo "Node.js $NEED or newer could not be installed. Install it from https://nodejs.org, then run this again."; pause; exit 1
fi
echo "Node.js: $(node --version)"
chmod +x "$ROOT"/linux/*.sh "$ROOT"/linux/kiosk-session

# ---- small tools: curl (start-up check), unzip (updates), playerctl (music buttons) ----
if have apt-get; then
  MISSING=(); for t in curl unzip playerctl; do have "$t" || MISSING+=("$t"); done
  if [ ${#MISSING[@]} -gt 0 ]; then apt_install "${MISSING[@]}" || echo "Could not install: ${MISSING[*]} (the clock still runs; curl is the one it needs)."; fi
fi
have curl || { echo "curl is needed. Install it (sudo apt install curl), then run this again."; pause; exit 1; }

# ---- firewall ----
PORT=$(node -e 'try{console.log(JSON.parse(require("fs").readFileSync(process.argv[1])).server.port||8765)}catch{console.log(8765)}' "$ROOT/data/settings.json")
if have ufw && $SUDO ufw status 2>/dev/null | grep -q "^Status: active"; then
  $SUDO ufw allow "$PORT/tcp" comment "Archery Clock" >/dev/null && echo "Firewall: opened port $PORT for phones and tablets."
fi

# ---- how this computer shows the clock ----
DESKTOP=""
if [ -n "${XDG_CURRENT_DESKTOP:-}" ] || [ -e /etc/systemd/system/display-manager.service ]; then DESKTOP=yes; fi

chromium_browser() {
  for b in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge microsoft-edge-stable brave-browser; do have "$b" && return 0; done
  return 1
}

setup_kiosk() {
  if [ "$(id -u)" = 0 ]; then echo "Run this as the user the clock should run as, not as root."; exit 1; fi
  echo "Setting this computer up as a dedicated clock..."
  # fonts-liberation: the themes ask for Arial; without a matching font the digits come out too wide
  apt_install xserver-xorg xinit x11-xserver-utils alsa-utils fonts-liberation || { echo "Could not install the display packages."; exit 1; }
  # sound: PipeWire on current Ubuntu, PulseAudio on older releases
  apt_install pipewire-audio 2>/dev/null || apt_install pulseaudio || echo "Could not install a sound server; the clock will be silent until one is installed."
  if ! chromium_browser; then $SUDO snap install chromium || apt_install chromium || { echo "Could not install Chromium."; exit 1; }; fi
  $SUDO usermod -aG audio,video "$USER" 2>/dev/null

  # log this user in on the first console with no prompt
  $SUDO mkdir -p /etc/systemd/system/getty@tty1.service.d
  printf '%s\n' "# Archery Clock: log $USER in on the first console with no prompt." \
    "# ~/.bash_profile then starts the display. Remove with linux/autostart-off.sh" \
    "[Service]" "ExecStart=" "ExecStart=-/sbin/agetty --autologin $USER --noclear %I \$TERM" |
    $SUDO tee /etc/systemd/system/getty@tty1.service.d/archeryclock.conf >/dev/null
  $SUDO systemctl daemon-reload

  # the first console starts the display; SSH logins and other consoles get a normal shell
  local bp="$HOME/.bash_profile"
  if grep -q ">>> Archery Clock" "$bp" 2>/dev/null; then
    sed -i '/>>> Archery Clock/,/<<< Archery Clock/d' "$bp"
  elif grep -q "startx" "$bp" 2>/dev/null; then
    echo "~/.bash_profile already starts another display (startx) at boot, so it was left alone."
    echo "To show the clock instead, replace that line with:"
    echo "  exec startx \"$ROOT/linux/kiosk-session\" -- -nocursor -nolisten tcp"
    return
  fi
  local fresh=""; [ -s "$bp" ] || fresh=yes
  {
    echo "# >>> Archery Clock (linux/install.sh --kiosk) >>>"
    # a ~/.bash_profile makes bash skip ~/.profile, so a new one has to read it
    [ -z "$fresh" ] || echo '[ -f ~/.profile ] && . ~/.profile'
    echo 'if [ -z "${DISPLAY:-}" ] && [ "$(tty)" = /dev/tty1 ]; then'
    echo "  exec startx \"$ROOT/linux/kiosk-session\" -- -nocursor -nolisten tcp > /tmp/archeryclock-x.log 2>&1"
    echo 'fi'
    echo "# <<< Archery Clock <<<"
  } >>"$bp"
  echo
  echo "Done. Restart the computer (sudo reboot): it will start straight into the clock."
  echo "Turn that off again with linux/autostart-off.sh."
}

setup_desktop() {
  if ! chromium_browser; then
    echo "The clock display works best in Chromium or Google Chrome (full screen, automatic sound)."
    if have snap && ask "Install Chromium now?"; then $SUDO snap install chromium; fi
  fi
  local entry="[Desktop Entry]
Type=Application
Name=Archery Clock
Comment=Archery competition countdown clock
Exec=\"$ROOT/linux/start-clock.sh\"
Icon=appointment-soon
Terminal=false
Categories=Utility;"
  mkdir -p "$HOME/.local/share/applications"
  echo "$entry" >"$HOME/.local/share/applications/archery-clock.desktop"
  local desk; desk=$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")
  if [ -d "$desk" ]; then
    echo "$entry" >"$desk/archery-clock.desktop"; chmod +x "$desk/archery-clock.desktop"
    gio set "$desk/archery-clock.desktop" metadata::trusted true 2>/dev/null
  fi
  echo "Added \"Archery Clock\" to the applications menu and the desktop."
  if [ -z "$AUTO" ] && ask "Start the clock automatically when you log in?"; then AUTO=yes; fi
  if [ "$AUTO" = yes ]; then
    mkdir -p "$HOME/.config/autostart"
    printf '%s\nX-GNOME-Autostart-enabled=true\n' "$entry" >"$HOME/.config/autostart/archery-clock.desktop"
    echo "The clock now starts at login (turn off with linux/autostart-off.sh)."
    echo "For an unattended computer also turn on automatic login: Settings > Users (System > Users on Ubuntu 24.04+)."
  fi
  echo
  echo "Done. Start the clock with the \"Archery Clock\" launcher or linux/start-clock.sh"
}

if [ "$KIOSK" = yes ]; then
  setup_kiosk
elif [ -n "$DESKTOP" ]; then
  setup_desktop
else
  echo
  echo "This computer has no desktop. It can be a dedicated clock: it logs in by itself and starts"
  echo "straight into the full-screen display on whatever screens are plugged in."
  if ask "Set it up as a dedicated clock?"; then
    setup_kiosk
  else
    echo
    echo "Done. Start the clock server with linux/start-clock.sh and open it from another device,"
    echo "or run  linux/install.sh --kiosk  later to make this a dedicated clock."
  fi
fi
pause
