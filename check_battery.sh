#!/bin/bash

# Low Battery Alert - Battery monitoring script
# Checks battery level and triggers fullscreen alert if below threshold

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config.sh"
ALERT_APP="$SCRIPT_DIR/BatteryAlert/battery_alert"
LOCK_FILE="/tmp/low-battery-alert.lock"

# Default config
BATTERY_THRESHOLD=20
CHECK_INTERVAL=60
COOLDOWN=300  # Don't show alert again within 5 minutes

# Load config if exists
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

# Get battery percentage
get_battery_level() {
    pmset -g batt | grep -Eo '[0-9]+%' | head -1 | tr -d '%'
}

# Check if on battery (not charging)
is_on_battery() {
    pmset -g batt | grep -q "Battery Power"
}

# Check cooldown
is_in_cooldown() {
    if [ -f "$LOCK_FILE" ]; then
        last_alert=$(cat "$LOCK_FILE")
        now=$(date +%s)
        diff=$((now - last_alert))
        if [ "$diff" -lt "$COOLDOWN" ]; then
            return 0
        fi
    fi
    return 1
}

set_cooldown() {
    date +%s > "$LOCK_FILE"
}

# Compile alert app if needed
compile_alert() {
    if [ ! -f "$ALERT_APP" ] || [ "$SCRIPT_DIR/BatteryAlert/main.swift" -nt "$ALERT_APP" ]; then
        echo "Compiling alert app..."
        swiftc "$SCRIPT_DIR/BatteryAlert/main.swift" -o "$ALERT_APP" -framework Cocoa 2>/dev/null
    fi
}

# Main check
main() {
    compile_alert

    if ! is_on_battery; then
        exit 0
    fi

    level=$(get_battery_level)

    if [ -z "$level" ]; then
        exit 1
    fi

    if [ "$level" -le "$BATTERY_THRESHOLD" ]; then
        if ! is_in_cooldown; then
            set_cooldown
            "$ALERT_APP" "$level" &
        fi
    fi
}

main
