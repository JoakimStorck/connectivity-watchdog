#!/bin/bash
# Rebootar maskinen om både internet och Tailscale varit
# onåbara i mer än 15 minuter.

# Logga om det här är första körningen efter boot
UPTIME=$(awk '{print int($1)}' /proc/uptime)
if [ "$UPTIME" -lt 600 ]; then
    logger -t watchdog "Watchdog active after boot (uptime ${UPTIME}s)"
fi

FAILFILE=/var/run/connectivity-fail
THRESHOLD=900  # sekunder = 15 min


if ! ping -c 2 -W 5 1.1.1.1 >/dev/null 2>&1 && \
   ! ping -c 2 -W 5 100.100.100.100 >/dev/null 2>&1; then
    if [ -f "$FAILFILE" ]; then
        AGE=$(( $(date +%s) - $(stat -c %Y "$FAILFILE") ))
        if [ "$AGE" -gt "$THRESHOLD" ]; then
            logger -t watchdog "No connectivity for ${AGE}s — rebooting"
            /sbin/reboot
        fi
    else
        touch "$FAILFILE"
        logger -t watchdog "Connectivity lost — starting timer"
    fi
else
    if [ -f "$FAILFILE" ]; then
        logger -t watchdog "Connectivity restored"
        rm -f "$FAILFILE"
    fi
fi
