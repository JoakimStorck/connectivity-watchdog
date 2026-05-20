#!/bin/bash
set -e
sudo cp connectivity-watchdog.sh /usr/local/bin/
sudo chmod +x /usr/local/bin/connectivity-watchdog.sh
sudo cp systemd/connectivity-watchdog.* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now connectivity-watchdog.timer
echo "Installerat. Verifiera med: systemctl list-timers connectivity-watchdog.timer"
