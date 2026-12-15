#!/bin/bash
D=/root/completion-20261212/EXP-U40
exec >> "$D/runner2.log" 2>&1
wait_done() {
  until [ -e "$D/done-$1" ]; do sleep 30; done
  echo "== $(date -u +%FT%TZ) $1 done"
}
wait_updated() {
  until [ -e "$D/done-$1" ] || grep -q "^== $1 update end" "$D/pipeline-$1.log" 2>/dev/null; do sleep 30; done
  echo "== $(date -u +%FT%TZ) $1 updated"
}
chain_flatpak() {
  wait_updated debian-13
  echo "== $(date -u +%FT%TZ) flatpak debian-13 start"
  python3 "$D/flatpak_u40.py" debian-13
  echo "== $(date -u +%FT%TZ) flatpak debian-13 end"
  wait_updated fedora-44-gnome
  echo "== $(date -u +%FT%TZ) flatpak fedora-44-gnome start"
  python3 "$D/flatpak_u40.py" fedora-44-gnome
  echo "== $(date -u +%FT%TZ) flatpak fedora-44-gnome end"
  touch "$D/chain-flatpak-done"
}
chain_min() {
  wait_done debian-13-minimal
  wait_done fedora-44-minimal
  echo "== $(date -u +%FT%TZ) minfw start"
  python3 "$D/net_u40.py" minsetup minfw cleanup
  echo "== $(date -u +%FT%TZ) minfw end, openinvm minimal start"
  python3 "$D/openinvm_u40.py" debian-13-minimal fedora-44-minimal
  echo "== $(date -u +%FT%TZ) openinvm minimal end"
  wait_updated fedora-44-gnome
  wait_updated debian-13
  python3 "$D/openinvm_u40.py" fedora-44-gnome debian-13
  echo "== $(date -u +%FT%TZ) openinvm gnome and debian-13 end"
  touch "$D/chain-min-done"
}
chain_flatpak &
chain_min &
wait
echo "== $(date -u +%FT%TZ) runner2 all done"
