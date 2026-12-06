#!/usr/bin/env bash
# Start the private XFCE desktop on :1 (VNC, localhost only). Password: ~/.vnc/passwd (set at pod setup).
set -euo pipefail; source "$(dirname "$0")/_common.sh"
need vncserver "Install tigervnc-standalone-server."
[ -f ~/.vnc/passwd ] || die "No VNC password set. Re-run pod setup (20_desktop.sh) with LAB_VNC_PASSWORD."
if ss -ltn | grep -q '127.0.0.1:5901'; then echo "Desktop already running on :1"; exit 0; fi
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
vncserver :1 -geometry 1920x1080 -depth 24 -localhost yes -SecurityTypes VncAuth -rfbport 5901 >/dev/null 2>&1
echo "Desktop :1 started. On the Mac: keep 'ssh lab-cpu' (or lab-gpu) open, then open vnc://localhost:5901 (5902 for lab-gpu)."
