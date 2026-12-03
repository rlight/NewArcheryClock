#!/bin/bash
# Stops the Archery Clock server and closes the kiosk display.
# On a dedicated clock computer (linux/install.sh --kiosk) the display comes straight back;
# turn that off with linux/autostart-off.sh.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
pkill -f "$PWD/server/server.js" && echo "Server stopped."
pkill -f "NewArcheryClock/browser-profile" 2>/dev/null
rm -f "${ARCHERYCLOCK_DATA:-data}/server.pid"
echo "Archery Clock stopped."
