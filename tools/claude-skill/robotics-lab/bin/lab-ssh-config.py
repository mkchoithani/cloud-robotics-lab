#!/usr/bin/env python3
"""Write/replace a "Host <alias>" block in ~/.ssh/config for a Runpod lab pod.

Usage: lab-ssh-config.py <alias> <ip> <port> [vnc_local_port]
       lab-ssh-config.py --remove <alias>

Pods are disposable, so IP/port change every time: host-key checking is disabled
for these aliases only. The VNC desktop is never exposed publicly; it is forwarded
over SSH (pod localhost:5901 -> Mac localhost:<vnc_local_port>).
"""
import os, re, sys

p = os.path.expanduser("~/.ssh/config")
os.makedirs(os.path.dirname(p), mode=0o700, exist_ok=True)
s = open(p).read() if os.path.exists(p) else ""

def strip(alias, text):
    text = re.sub(rf"(?m)^# robotics-lab: {re.escape(alias)}\n", "", text)
    return re.sub(rf"(?m)^Host {re.escape(alias)}\n(?:[ \t].*\n?)*", "", text)

if sys.argv[1] == "--remove":
    s = strip(sys.argv[2], s)
else:
    alias, ip, port = sys.argv[1:4]
    vnc = sys.argv[4] if len(sys.argv) > 4 else ("5902" if alias.endswith("gpu") else "5901")
    s = strip(alias, s).rstrip() + "\n\n" if s.strip() else ""
    s = strip(alias, s)
    s = s.rstrip() + ("\n\n" if s.strip() else "") + f"""# robotics-lab: {alias}
Host {alias}
    HostName {ip}
    Port {port}
    User root
    IdentityFile ~/.ssh/id_ed25519
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    LogLevel ERROR
    ServerAliveInterval 30
    LocalForward {vnc} localhost:5901
"""
open(p, "w").write(s.rstrip() + "\n")
os.chmod(p, 0o600)
print(f"~/.ssh/config updated: {sys.argv[-1] if sys.argv[1]=='--remove' else sys.argv[1]}")
