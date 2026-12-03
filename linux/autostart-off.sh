#!/bin/bash
# Stops the Archery Clock starting by itself: removes the login item (desktop) and the
# dedicated-clock setup (automatic console login + start-up of the display). Nothing is uninstalled.
SUDO=sudo; [ "$(id -u)" = 0 ] && SUDO=""
rm -f "$HOME/.config/autostart/archery-clock.desktop" && echo "Removed the login item."
BP="$HOME/.bash_profile"
if grep -q ">>> Archery Clock" "$BP" 2>/dev/null; then
  sed -i '/>>> Archery Clock/,/<<< Archery Clock/d' "$BP"
  grep -q '[^[:space:]]' "$BP" || rm -f "$BP"      # we created it: nothing else is in there
  echo "Removed the display start-up from ~/.bash_profile."
fi
CONF=/etc/systemd/system/getty@tty1.service.d/archeryclock.conf
if [ -e "$CONF" ]; then
  $SUDO rm -f "$CONF" && $SUDO systemctl daemon-reload && echo "Removed automatic login on the first console."
fi
echo "Auto-start is off. Start the clock by hand with linux/start-clock.sh"
