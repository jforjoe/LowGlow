#!/bin/sh
systemctl --user disable --now battery-glow.timer 2>/dev/null
rm -f "$HOME/.config/systemd/user/battery-glow."{service,timer}
systemctl --user daemon-reload 2>/dev/null
crontab -l 2>/dev/null | grep -v battery-glow-check | crontab - 2>/dev/null
pkill -f battery-glow-overlay 2>/dev/null
rm -rf "$HOME/.local/share/battery-glow" "${XDG_CONFIG_HOME:-$HOME/.config}/battery-glow.conf"
echo "battery-glow removed."
