#!/bin/sh
# Closes the app behind a tray icon: finds the icon among the ones registered
# with the tray (StatusNotifierWatcher) by its id, asks D-Bus which process
# owns it, and asks that process to quit (SIGTERM).
#   tray-close.sh ID
want=$1
[ -n "$want" ] || exit 1

items=$(gdbus call --session --dest org.kde.StatusNotifierWatcher --object-path /StatusNotifierWatcher \
    --method org.freedesktop.DBus.Properties.Get org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems 2>/dev/null)
# (<['org.kde.StatusNotifierItem-1234-1/StatusNotifierItem', ':1.89/org/ayatana/NotificationItem/discord']>,)
printf '%s\n' "$items" | grep -oE "'[^']+'" | tr -d "'" | while IFS= read -r entry; do
    service=${entry%%/*}
    path=/${entry#*/}
    [ "$path" = "/$entry" ] && path=/StatusNotifierItem
    id=$(gdbus call --session --dest "$service" --object-path "$path" \
        --method org.freedesktop.DBus.Properties.Get org.kde.StatusNotifierItem Id 2>/dev/null |
        grep -oE "'[^']*'" | head -n1 | tr -d "'")
    [ "$id" = "$want" ] || continue
    pid=$(gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
        --method org.freedesktop.DBus.GetConnectionUnixProcessID "$service" 2>/dev/null | grep -oE '[0-9]+' | tail -n1)
    [ -n "$pid" ] && [ "$pid" -gt 1 ] && kill -TERM "$pid"
    exit 0
done
