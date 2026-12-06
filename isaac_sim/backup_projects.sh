#!/usr/bin/env bash
# Create a timestamped tar.gz of the lab (sources, configs, docs, maps; no build outputs) in backups/.
# The real backup is on your Mac: the skill's "save" pulls robotics_lab back before a pod is destroyed.
set -euo pipefail; source "$(dirname "$0")/_common.sh"
F="$LAB/backups/robotics_lab_$(date +%Y%m%d_%H%M%S).tar.gz"
tar czf "$F" -C "$(dirname "$LAB")" --exclude='robotics_lab/backups' --exclude='*/build' --exclude='*/install' --exclude='*/log' --exclude='robotics_lab/datasets' robotics_lab
echo "Backup: $F ($(du -h "$F" | cut -f1))"
ls -1t "$LAB"/backups/robotics_lab_*.tar.gz | tail -n +6 | xargs -r rm -f   # keep the 5 newest
