#!/bin/bash
cd /srv/qubes-lab/repos
ls -d *whonix* 2>/dev/null | tr '\n' ' '; echo
for r in qubes-whonix; do
  [ -d $r ] || continue
  echo "== $r $(git -C $r log -1 --format='%h %cs')"
  git -C $r grep -n -i "network-proxy-setup\|qubes-firewall\|qubes-network\|ip_forward" -- . | cut -c1-210 | head -40
done
echo "== covered-clean section on whonix (EXP-U27)"
grep -n -i "whonix" /srv/qubes-lab/runs/completion-20261212/EXP-U27/covered-clean.md | cut -c1-400 | head -12
