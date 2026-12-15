#!/bin/bash
D=/root/completion-20261212/EXP-U40
exec >> "$D/runner2.log" 2>&1
wait_done() {
  until [ -e "$D/done-$1" ]; do sleep 30; done
  echo "== $(date -u +%FT%TZ) $1 done"
}
echo "== $(date -u +%FT%TZ) runner3 start (Flatpak moved to the standing lab e2e1-lab2)"
wait_done debian-13-minimal
wait_done fedora-44-minimal
echo "== $(date -u +%FT%TZ) minfw start"
python3 "$D/net_u40.py" minsetup minfw cleanup
echo "== $(date -u +%FT%TZ) minfw end, openinvm minimal start"
python3 "$D/openinvm_u40.py" debian-13-minimal fedora-44-minimal
echo "== $(date -u +%FT%TZ) openinvm minimal end"
wait_done debian-13
python3 "$D/openinvm_u40.py" debian-13
echo "== $(date -u +%FT%TZ) openinvm debian-13 end"
wait_done fedora-44-gnome
python3 "$D/openinvm_u40.py" fedora-44-gnome
echo "== $(date -u +%FT%TZ) openinvm fedora-44-gnome end"
touch "$D/chain-min-done"
echo "== $(date -u +%FT%TZ) runner3 all done"
