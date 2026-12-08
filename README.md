# battery-glow

A dark-red pulsing outline around every screen when your battery is low.
No daemon: a tiny check runs periodically and the overlay only exists while the battery is low and discharging.

**Needs:** Linux, Python 3 + GTK3 bindings (`python3-gi`), systemd (or cron).

## Install
```
./install.sh            # asks for the trigger percentage and check interval
./install.sh -t 20 -i 30   # or pass them directly (-y = all defaults)
```
Starts automatically at every login. Change settings anytime in `~/.config/battery-glow.conf`.

## Test
```
python3 ~/.local/share/battery-glow/battery-glow-overlay 100
```

## Remove
```
./uninstall.sh
```
# LowGlow
