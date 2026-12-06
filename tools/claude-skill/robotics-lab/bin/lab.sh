#!/usr/bin/env bash
# lab.sh — Mac-side controller for the disposable cloud robotics lab.
#
#   lab.sh connect  <cpu|gpu> <ip> <port>   write ~/.ssh/config entry lab-cpu / lab-gpu and wait for SSH
#   lab.sh provision <cpu|gpu>              install everything on the pod (base, desktop, ROS stack, Isaac on gpu),
#                                           push ~/robotics_lab, build the workspace, run check_environment.sh
#   lab.sh push <cpu|gpu>                   copy ~/robotics_lab (sources) Mac -> pod
#   lab.sh save <cpu|gpu>                   copy ~/robotics_lab pod -> Mac (no build outputs) and git-commit on the Mac
#   lab.sh verify <cpu|gpu> [--full]        run check_environment.sh on the pod
#   lab.sh status                           show ssh entries + local lab git status
# With RUNPOD_API_KEY (env or ~/.robotics-lab/api_key) you can also:
#   lab.sh up <cpu|gpu>                     create the pod (stock-aware GPU order), connect, provision
#   lab.sh down <cpu|gpu>                   save, then TERMINATE the pod and confirm it is gone
# Without an API key, ask Claude: "start my robotics lab" / "save and destroy my lab" (uses the Runpod MCP).
set -euo pipefail
SKILL=$(cd "$(dirname "$0")/.." && pwd)
LAB=${LAB_DIR:-$HOME/robotics_lab}
CONF=$HOME/.robotics-lab; mkdir -p "$CONF"; chmod 700 "$CONF"
SSH="ssh -o ClearAllForwardings=yes -o BatchMode=yes -o ConnectTimeout=20"
RSYNC_EX=(--exclude build/ --exclude install/ --exclude log/ --exclude __pycache__/ --exclude '*.pyc' --exclude backups/ --exclude .git/)
die(){ echo "ERROR: $*" >&2; exit 1; }
host(){ case "${1:-}" in cpu|gpu) echo "lab-$1";; *) die "say cpu or gpu";; esac; }
vncpw(){ [ -f "$CONF/vnc.env" ] || (umask 077; printf 'LAB_VNC_PASSWORD=%s\n' "$(openssl rand -base64 12 | tr -d '/+=' | cut -c1-8)" > "$CONF/vnc.env"); sed -n 's/^LAB_VNC_PASSWORD=//p' "$CONF/vnc.env"; }

cmd_connect(){ python3 "$SKILL/bin/lab-ssh-config.py" "$(host "$1")" "$2" "$3"
  for i in $(seq 1 30); do $SSH "$(host "$1")" true 2>/dev/null && { echo "SSH OK: $(host "$1")"; return; }; sleep 5; done
  die "SSH to $(host "$1") not reachable"; }

cmd_push(){ local h; h=$(host "$1")
  $SSH "$h" 'command -v rsync >/dev/null || (apt-get update -qq && apt-get install -y -qq rsync >/dev/null)'
  # --update: never overwrite a file that is newer on the receiving side
  rsync -azu -e "$SSH" "${RSYNC_EX[@]}" "$LAB/" "$h:/root/robotics_lab/"; echo "pushed ~/robotics_lab -> $h"; }

cmd_save(){ local h; h=$(host "$1")
  # --update: files edited on the Mac after the last push are kept; pod changes newer than the Mac copy come back
  rsync -azu -e "$SSH" "${RSYNC_EX[@]}" --exclude datasets/ "$h:/root/robotics_lab/" "$LAB/"
  (cd "$LAB" && git add -A && if git diff --cached --quiet; then echo "save: no changes"; else git commit -qm "lab save from $h $(date +%F_%T)" && echo "saved + committed in $LAB ($(git log -1 --format=%h))"; fi)
}

cmd_verify(){ $SSH "$(host "$1")" "bash ~/robotics_lab/scripts/check_environment.sh ${2:-}" || true; }

cmd_provision(){ local kind=$1 h; h=$(host "$1")
  $SSH "$h" 'mkdir -p /root/lab-setup'; scp -q -o ClearAllForwardings=yes "$SKILL"/pod/*.sh "$h:/root/lab-setup/"
  echo "[1/5] base layer";  $SSH "$h" 'bash /root/lab-setup/10_base.sh' | tail -3
  echo "[2/5] desktop";     $SSH "$h" "LAB_VNC_PASSWORD='$(vncpw)' bash /root/lab-setup/20_desktop.sh"
  echo "[3/5] ROS 2 stack"; $SSH "$h" 'bash /root/lab-setup/30_ros_stack.sh' | tail -4
  if [ "$kind" = gpu ]; then
    echo "[3b] Isaac Sim + Isaac Lab (~10-20 min)"; $SSH "$h" 'bash /root/lab-setup/40_isaac.sh' | grep -E '^\[40_isaac\]' | tail -6
  fi
  echo "[4/5] push + build"; cmd_push "$kind"
  $SSH "$h" 'source /etc/profile.d/50-robotics-lab.sh; cd ~/robotics_lab/ros2_ws && colcon build --symlink-install 2>&1 | tail -2'
  echo "[5/5] verify"; cmd_verify "$kind"
  echo; echo "Ready. VS Code: Remote-SSH -> $h.  3D desktop: run 'ssh $h' on the Mac, then Finder Cmd+K vnc://localhost:$([ "$kind" = gpu ] && echo 5902 || echo 5901)  (password: $CONF/vnc.env)"
}

cmd_status(){ grep -A2 -E '^Host lab-(cpu|gpu)' ~/.ssh/config 2>/dev/null || echo "no lab ssh entries"
  (cd "$LAB" && git log -1 --format='last save: %h %cd' 2>/dev/null; git status --short | head); }

# ---------------- optional: direct Runpod API (needs an API key) ----------------
apikey(){ [ -n "${RUNPOD_API_KEY:-}" ] || { [ -f "$CONF/api_key" ] && RUNPOD_API_KEY=$(<"$CONF/api_key"); } || true
  [ -n "${RUNPOD_API_KEY:-}" ] || die "No RUNPOD_API_KEY. Ask Claude to do this through the Runpod MCP instead."; }
api(){ curl -sS -X "$1" "https://api.runpod.io/v2$2" -H "Authorization: Bearer $RUNPOD_API_KEY" -H "Content-Type: application/json" ${3:+--data "$3"} -w '\n%{http_code}'; }

cmd_up(){ apikey; local kind=$1 pod="" body resp code key boot specs=()
  key=$(cat ~/.ssh/id_ed25519.pub) || die "no ~/.ssh/id_ed25519.pub (create one: ssh-keygen -t ed25519)"
  boot=$(cat "$SKILL/pod/boot_cmd.sh")
  if [ "$kind" = cpu ]; then specs=("SECURE|cpu|cpu3g"); else
    for g in "NVIDIA RTX PRO 4500 Blackwell" "NVIDIA GeForce RTX 4090" "NVIDIA GeForce RTX 5090" "NVIDIA L40S" \
             "NVIDIA RTX 6000 Ada Generation" "NVIDIA RTX PRO 6000 Blackwell Server Edition"; do
      specs+=("COMMUNITY|gpu|$g" "SECURE|gpu|$g"); done
  fi
  for s in "${specs[@]}"; do IFS='|' read -r cloud typ id <<<"$s"; echo "trying $id ($cloud)..."
    body=$(python3 - "$kind" "$cloud" "$typ" "$id" "$key" "$boot" <<'PY'
import json, sys
kind, cloud, typ, gid, key, boot = sys.argv[1:]
b = {"name": f"lab-{kind}", "image": "osrf/ros:jazzy-desktop-full", "cloud": cloud, "ports": ["22/tcp"],
     "entrypoint": ["/bin/bash", "-c"], "cmd": [boot], "env": {"PUBLIC_KEY": key.strip()}}
if typ == "cpu":
    b.update(cpu={"id": gid, "vcpuCount": 8}, disk=80)
else:
    b.update(gpu={"id": gid, "count": 1, "minCudaVersion": "13.2"}, disk=100)
    b["env"].update(NVIDIA_DRIVER_CAPABILITIES="all", ACCEPT_EULA="Y", PRIVACY_CONSENT="Y", OMNI_KIT_ALLOW_ROOT="1")
print(json.dumps(b))
PY
)
    resp=$(api POST /pods "$body"); code=${resp##*$'\n'}; resp=${resp%$'\n'*}
    if [[ "$code" == 2* ]]; then
      pod=$(python3 -c "import json,sys;print(json.load(sys.stdin)['id'])" <<<"$resp"); echo "$pod" > "$CONF/pod_$kind"
      echo "created $pod ($id, \$$(python3 -c "import json,sys;print(json.load(sys.stdin)['cost'])" <<<"$resp")/hr)"; break
    fi
  done
  [ -n "$pod" ] || die "no capacity for any option right now"
  local ipport=""
  for i in $(seq 1 60); do r=$(api GET "/pods/$pod"); r=${r%$'\n'*}
    ipport=$(python3 -c "import json,sys;d=json.load(sys.stdin).get('ssh',{}).get('direct') or {};print(d.get('host',''),d.get('port',''))" <<<"$r")
    [ -n "${ipport// /}" ] && break; sleep 10; done
  # shellcheck disable=SC2086
  cmd_connect "$kind" $ipport; cmd_provision "$kind"; }

cmd_down(){ apikey; local kind=$1 pod; pod=$(cat "$CONF/pod_$kind" 2>/dev/null) || die "no recorded $kind pod"
  cmd_save "$kind" || { read -rp "save failed - terminate anyway? [y/N] " a; [[ $a == y* ]] || exit 1; }
  r=$(api DELETE "/pods/$pod"); echo "terminate -> HTTP ${r##*$'\n'}"
  r=$(api GET "/pods/$pod")
  if [[ "${r##*$'\n'}" == 404 ]]; then echo "confirmed gone"; mv "$CONF/pod_$kind" "$CONF/pod_$kind.terminated"; python3 "$SKILL/bin/lab-ssh-config.py" --remove "lab-$kind"
  else echo "still visible: ${r%$'\n'*}"; fi; }

c=${1:-}; shift || true
case "$c" in
  connect) cmd_connect "$@";; provision) cmd_provision "$@";; push) cmd_push "$@";; save) cmd_save "$@";;
  verify) cmd_verify "$@";; status) cmd_status;; up) cmd_up "$@";; down) cmd_down "$@";;
  *) sed -n '2,17p' "$0"; exit 1;;
esac
