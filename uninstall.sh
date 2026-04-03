#!/bin/bash

# Low Battery Alert - Uninstaller

PLIST_NAME="com.suenot.low-battery-alert"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_NAME}.plist"

echo "=== Uninstalling Low Battery Alert ==="

if [ -f "$PLIST_PATH" ]; then
    launchctl unload "$PLIST_PATH" 2>/dev/null || true
    rm "$PLIST_PATH"
    echo "LaunchAgent removed."
else
    echo "LaunchAgent not found (already uninstalled?)."
fi

rm -f /tmp/low-battery-alert.lock
echo "Done."
