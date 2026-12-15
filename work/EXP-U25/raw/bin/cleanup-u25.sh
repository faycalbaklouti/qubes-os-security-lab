#!/bin/bash
# EXP-U25 cleanup: stop lab u25u2, delete both lab dirs, the ISO copies and kernel packages. Prints what it removed.
set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for lab in u25u u25u2; do
  pf=/srv/e2e/$lab/vm/qemu.pid
  if [ -f "$pf" ]; then
    p=$(cat "$pf")
    if [ -r /proc/$p/cmdline ] && tr '\0' ' ' < /proc/$p/cmdline | grep -q -- "-name qubes-$lab "; then
      kill "$p" && echo "stopped qemu $p for $lab"
      for i in $(seq 1 30); do [ -d /proc/$p ] || break; sleep 1; done
      [ -d /proc/$p ] && { kill -9 "$p"; echo "killed -9 $p"; }
    else
      echo "$lab: no running qemu for pid file"
    fi
  fi
done
for d in /srv/e2e/u25u /srv/e2e/u25u2 /srv/qubes-lab/runs/EXP-U25/iso /srv/qubes-lab/runs/EXP-U25/kpkgs; do
  [ -e "$d" ] && { du -sh "$d"; rm -rf "$d" && echo "removed $d"; }
done
rm -rf /srv/qubes-lab/runs/EXP-U25/gnupg.* 2>/dev/null
echo "## left"; ls -d /srv/e2e/u25* 2>&1; ls /srv/qubes-lab/runs/EXP-U25; find / -xdev -name 'Qubes-R4.2*.iso' 2>/dev/null | head -3; echo "(end)"
