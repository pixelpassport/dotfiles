#!/bin/bash

# Fetch location from IP geolocation service
location=$(curl -s https://ipinfo.io/json | jq -r '.city + ", " + .country')

state="stopped"


# Fallback if request fails
#if [ -z "$location" ] || [ "$location" = "null, null" ]; then
#    location="Unknown"
#fi

if ~/.config/waybar/scripts/waybar-tailscale/waybar-tailscale.sh --status | grep -q '"class": "connected"'; then
    state="connected"
fi

# Waybar expects JSON output
echo "{\"text\": \"$location\", \"tooltip\": \"Public VPN location: $location\"}"

