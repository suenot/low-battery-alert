#!/bin/bash

# Low Battery Alert - Installer
# Sets up LaunchAgent for automatic battery monitoring

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLIST_NAME="com.suenot.low-battery-alert"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_NAME}.plist"
CHECK_SCRIPT="$SCRIPT_DIR/check_battery.sh"

echo "=== Low Battery Alert Installer ==="
echo ""

# Compile Swift alert app
echo "1. Compiling alert app..."
swiftc "$SCRIPT_DIR/BatteryAlert/main.swift" -o "$SCRIPT_DIR/BatteryAlert/battery_alert" -framework Cocoa
echo "   Done."

# Read interval from config
source "$SCRIPT_DIR/config.sh"

# Create LaunchAgent plist
echo "2. Creating LaunchAgent..."
mkdir -p "$HOME/Library/LaunchAgents"

cat > "$PLIST_PATH" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${PLIST_NAME}</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>${CHECK_SCRIPT}</string>
    </array>
    <key>StartInterval</key>
    <integer>${CHECK_INTERVAL}</integer>
    <key>RunAtLoad</key>
    <true/>
    <key>StandardErrorPath</key>
    <string>/tmp/low-battery-alert.err</string>
    <key>StandardOutPath</key>
    <string>/tmp/low-battery-alert.log</string>
</dict>
</plist>
EOF

echo "   Created: $PLIST_PATH"

# Load the agent
echo "3. Loading LaunchAgent..."
launchctl unload "$PLIST_PATH" 2>/dev/null || true
launchctl load "$PLIST_PATH"
echo "   Done."

echo ""
echo "=== Installation complete! ==="
echo ""
echo "Battery alert will trigger when level <= ${BATTERY_THRESHOLD}%"
echo "Checking every ${CHECK_INTERVAL} seconds"
echo ""
echo "Edit config.sh to change threshold/interval, then re-run install.sh"
echo "To uninstall: ./uninstall.sh"
