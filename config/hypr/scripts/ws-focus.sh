#!/bin/bash
# Focus a workspace without stranding the pointer on a DPMS-dark output.
#
# The number keys used to dispatch `focus({ workspace = N })` directly. While
# docked, panel.sh keeps the laptop panel dark, but the persistent workspaces
# 1-5 still live there — so focusing one of them warped the cursor onto an
# unlit screen and the pointer looked gone. This lights whichever output holds
# the target workspace first, then focuses it. A workspace that does not exist
# yet is created on the focused output, which gets the same treatment.
#
# The laptop panel is brought back through panel.sh, so it comes back parked
# beside the external monitor and with its "forced on" flag set, exactly as if
# SUPER + ALT + E had been pressed.

set -u

ws="${1:?usage: $0 <workspace>}"
INTERNAL="eDP-1"
PANEL="$HOME/.config/hypr/scripts/panel.sh"

# Monitor holding the workspace, empty when the workspace does not exist yet.
target=$(hyprctl workspaces -j 2>/dev/null | python3 -c '
import json, sys
ws = sys.argv[1]
try:
    workspaces = json.load(sys.stdin)
except Exception:
    sys.exit(0)
for w in workspaces:
    if w["name"] == ws:
        print(w["monitor"])
        break
' "$ws")

# A new workspace appears on the focused output.
if [ -z "$target" ]; then
    target=$(hyprctl monitors -j 2>/dev/null | python3 -c '
import json, sys
try:
    monitors = json.load(sys.stdin)
except Exception:
    sys.exit(0)
for m in monitors:
    if m.get("focused"):
        print(m["name"])
        break
' )
fi

# 1 when that output exists and its backlight is off.
dark=0
if [ -n "$target" ]; then
    dark=$(hyprctl monitors -j 2>/dev/null | python3 -c '
import json, sys
name = sys.argv[1]
try:
    monitors = json.load(sys.stdin)
except Exception:
    print(0); sys.exit(0)
for m in monitors:
    if m["name"] == name:
        print(0 if m.get("dpmsStatus") else 1)
        break
else:
    print(0)
' "$target")
fi

if [ "$dark" = "1" ]; then
    if [ "$target" = "$INTERNAL" ]; then
        "$PANEL" on
    else
        hyprctl dispatch "hl.dsp.dpms({action=\"enable\", monitor=\"$target\"})" >/dev/null 2>&1
    fi
fi

hyprctl dispatch "hl.dsp.focus({workspace = $ws})" >/dev/null 2>&1
