#!/bin/bash

if pgrep -x rofi >/dev/null; then
    pkill -x rofi
else
    /usr/local/bin/network_manager
fi
