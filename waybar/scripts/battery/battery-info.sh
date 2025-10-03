#!/usr/bin/env bash

statefile="/tmp/waybar-batt-stats"
displayfile="/tmp/waybar-batt-display"
togglefile="/tmp/waybar-batt-toggle-$UID"
max_samples=18        # 8 × 8s interval ≈ ~1 min average
refresh_interval=4   # only refresh ETA every 6 runs (≈48s if interval=8s)

# Handle toggle clicks
if [ "$1" = "toggle" ]; then
    mode=$(cat "$togglefile" 2>/dev/null || echo "time")
    if [ "$mode" = "time" ]; then
        echo "power" > "$togglefile"
    else
        echo "time" > "$togglefile"
    fi
    exit 0
fi

# read current mode (default "time")
mode=$(cat "$togglefile" 2>/dev/null || echo "time")



bat=$(upower -e | grep BAT | head -n1)
info=$(upower -i "$bat")

capacity=$(echo "$info" | awk '/percentage:/ {print $2}' | tr -d '%')
status=$(echo "$info" | awk -F: '/state:/ {gsub(/^[ \t]+/, "", $2); print $2}')
power=$(echo "$info" | awk '/energy-rate:/ {print $2}')   # in W

# Create state files
touch "$statefile" "$displayfile"

# Append new power reading
echo "$power" >> "$statefile"
tail -n $max_samples "$statefile" > "$statefile.tmp" && mv "$statefile.tmp" "$statefile"

# Compute average power
avg_power=$(awk '{s+=$1} END {if(NR>0) printf "%.2f", s/NR; else print 0}' "$statefile")

# Counter for throttling
countfile="/tmp/waybar-batt-counter"
count=$(cat "$countfile" 2>/dev/null || echo 0)
count=$(( (count + 1) % refresh_interval ))
echo "$count" > "$countfile"

# Only recalc ETA when counter hits 0
if [ "$count" -eq 0 ]; then
    if [[ "$avg_power" != "0" ]]; then
        energy=$(echo "$info" | awk '/energy:/ {print $2}')  # Wh left
        if [ "$status" = "discharging" ]; then
            hours=$(awk -v e="$energy" -v p="$avg_power" 'BEGIN {print e/p}')
            h=$(echo "$hours" | cut -d. -f1)
            m=$(awk -v h="$hours" 'BEGIN {print int((h - int(h)) * 60)}')
            time=$(printf "%d:%02d" "$h" "$m")
        elif [ "$status" = "charging" ]; then
            energy_full=$(echo "$info" | awk '/energy-full:/ {print $2}')
            energy_needed=$(awk -v full="$energy_full" -v now="$energy" 'BEGIN {print full-now}')
            hours=$(awk -v e="$energy_needed" -v p="$avg_power" 'BEGIN {if(p>0) print e/p; else print 0}')
            h=$(echo "$hours" | cut -d. -f1)
            m=$(awk -v h="$hours" 'BEGIN {print int((h - int(h)) * 60)}')
            time=$(printf "%d:%02d" "$h" "$m")
        else
            time="--:--"
        fi
    else
        time="--:--"
    fi
    echo "$time" > "$displayfile"
else
    time=$(cat "$displayfile" 2>/dev/null || echo "--:--")
fi

# Pick icon
if   [ "$capacity" -ge 90 ]; then icon=""
elif [ "$capacity" -ge 70 ]; then icon=""
elif [ "$capacity" -ge 40 ]; then icon=""
elif [ "$capacity" -ge 20 ]; then icon=""
else icon=""; fi

if [ "$status" = "charging" ]; then
    icon="󰟩"
fi

# State class
if   [ "$capacity" -ge 50 ]; then state="full"
elif [ "$capacity" -ge 40 ];  then state="half"
elif [ "$capacity" -ge 25 ];  then state="quarter"
elif [ "$capacity" -ge 20 ];  then state="warning"
else state="critical"; fi

# Decide what to show based on toggle mode
if [ "$mode" = "time" ]; then
    text="$time | $capacity% $icon"
else
    text="$avg_power W | $capacity% $icon"
fi

# Output JSON for Waybar
jq -nc \
  --arg text "$text" \
  --arg class "$state" \
  --arg tooltip "Averaged over ~1 min, ETA refreshed ~$(($refresh_interval * 8))s" \
  '{text:$text, class:$class, tooltip:$tooltip}'

