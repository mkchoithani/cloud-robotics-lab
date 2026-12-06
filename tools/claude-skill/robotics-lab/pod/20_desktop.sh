#!/usr/bin/env bash
# 20_desktop.sh — private remote desktop: XFCE on TigerVNC display :1, bound to localhost only.
# Reach it from the Mac through the SSH tunnel (LocalForward) -> Screen Sharing vnc://localhost:590x.
# Password comes from $LAB_VNC_PASSWORD (passed by the skill, never stored in git).
set -euo pipefail
: "${LAB_VNC_PASSWORD:?set LAB_VNC_PASSWORD}"
mkdir -p /root/.vnc
printf '%s\n' "$LAB_VNC_PASSWORD" | vncpasswd -f > /root/.vnc/passwd
chmod 600 /root/.vnc/passwd
cat > /root/.vnc/xstartup <<'EOF'
#!/bin/sh
unset SESSION_MANAGER DBUS_SESSION_BUS_ADDRESS
export XDG_SESSION_TYPE=x11
exec dbus-launch --exit-with-session startxfce4
EOF
chmod +x /root/.vnc/xstartup
vncserver -kill :1 >/dev/null 2>&1 || true
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
# -localhost yes: nothing listens on a public interface. VncAuth works with macOS Screen Sharing.
vncserver :1 -geometry 1920x1080 -depth 24 -localhost yes -SecurityTypes VncAuth -rfbport 5901 >/var/log/lab-vnc.log 2>&1
sleep 2
ss -ltn | grep -q '127.0.0.1:5901' && echo "[20_desktop] VNC :1 listening on 127.0.0.1:5901 (localhost only)" || { cat /var/log/lab-vnc.log; exit 1; }
