#!/bin/sh
# battery-glow installer: asks for settings, installs per-user (no root).
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/share/battery-glow"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/battery-glow.conf"

# --- dependency check
command -v python3 >/dev/null || { echo "python3 is required."; exit 1; }
python3 -c "import gi; gi.require_version('Gtk','3.0'); from gi.repository import Gtk; import cairo" 2>/dev/null || {
  echo "Missing GTK3 Python bindings. Install them first:"
  echo "  Debian/Ubuntu: sudo apt install python3-gi python3-gi-cairo gir1.2-gtk-3.0"
  echo "  Fedora:        sudo dnf install python3-gobject python3-cairo gtk3"
  echo "  Arch:          sudo pacman -S python-gobject python-cairo gtk3"
  exit 1; }
ls /sys/class/power_supply/BAT* >/dev/null 2>&1 || echo "Warning: no battery detected (is this a desktop?)."

# --- ask settings (flags: -t PERCENT -i SECONDS -y for defaults)
T=""; I=""; YES=0
while getopts "t:i:y" o; do case $o in t) T=$OPTARG;; i) I=$OPTARG;; y) YES=1;; esac; done
ask() { # prompt default -> value
  [ "$YES" = 1 ] && { echo "$2"; return; }
  printf "%s [%s]: " "$1" "$2" >&2; read -r v; echo "${v:-$2}"; }
isnum() { case "$1" in ''|*[!0-9]*) return 1;; esac; }

[ -n "$T" ] || T=$(ask "Show red glow when battery is at or below (%)" 15)
isnum "$T" && [ "$T" -ge 1 ] && [ "$T" -le 99 ] || { echo "Percentage must be 1-99."; exit 1; }
[ -n "$I" ] || I=$(ask "Check battery every how many seconds" 60)
isnum "$I" && [ "$I" -ge 10 ] || { echo "Interval must be 10 or more."; exit 1; }

# --- install files
mkdir -p "$BIN" "$(dirname "$CONF")"
cp "$SRC/battery-glow-check" "$SRC/battery-glow-overlay" "$BIN/"
chmod +x "$BIN"/battery-glow-*
printf "THRESHOLD=%s\nINTERVAL=%s\n" "$T" "$I" > "$CONF"

# --- schedule: systemd user timer, else cron
if command -v systemctl >/dev/null && systemctl --user show-environment >/dev/null 2>&1; then
  U="$HOME/.config/systemd/user"; mkdir -p "$U"
  cat > "$U/battery-glow.service" <<S
[Unit]
Description=Battery low glow check
[Service]
Type=oneshot
KillMode=process
ExecStart=$BIN/battery-glow-check
S
  cat > "$U/battery-glow.timer" <<S
[Unit]
Description=Battery low glow timer
[Timer]
OnBootSec=30
OnUnitActiveSec=${I}s
AccuracySec=5s
[Install]
WantedBy=timers.target
S
  systemctl --user daemon-reload
  systemctl --user enable --now battery-glow.timer >/dev/null
  echo "Scheduled with systemd (starts at every login)."
else
  M=$(( (I + 59) / 60 ))
  ( crontab -l 2>/dev/null | grep -v battery-glow-check
    echo "*/$M * * * * DISPLAY=\${DISPLAY:-:0} $BIN/battery-glow-check # battery-glow-check" ) | crontab -
  echo "systemd not available: scheduled with cron every $M min."
fi
echo "Done. Glow at <= ${T}%. Change later in $CONF"
echo "Test now: python3 $BIN/battery-glow-overlay 100"
