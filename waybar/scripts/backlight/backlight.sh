#!/bin/bash

# Get the current brightness percentage
brightness=$(brightnessctl -m | cut -d, -f4 | tr -d '%')

# Define icon thresholds
if [ "$brightness" -eq 0 ]; then
    icon="󰛩" # Muted icon (e.g., Display Off)
elif [ "$brightness" -lt 25 ]; then
    icon="󱩎" # Low icon
elif [ "$brightness" -lt 50 ]; then
    icon="󱩐" # Medium-Low icon
elif [ "$brightness" -lt 75 ]; then
    icon="󱩔" # Medium icon
else
    icon="󰛨" # High icon
fi

# Echo the result for Waybar
echo "$brightness% $icon"
