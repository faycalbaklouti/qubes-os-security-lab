#!/bin/bash
D=/root/completion-20261212/EXP-U40
exec >> "$D/runner.log" 2>&1
wait_done() {
  until [ -e "$D/done-$1" ]; do sleep 30; done
  echo "== $(date -u +%FT%TZ) $1 ready"
}
chain1() {
  wait_done fedora-44-xfce
  wait_done debian-13-xfce
  echo "== $(date -u +%FT%TZ) chain1 network phases start"
  python3 "$D/net_u40.py" setup walk probe u27fail u27fix u27revert harden prs
  wait_done debian-13-minimal
  wait_done fedora-44-minimal
  python3 "$D/net_u40.py" minfw cleanup
  python3 "$D/misc_u40.py" unpacker fedora-44-xfce debian-13-xfce
  python3 "$D/misc_u40.py" k1 debian-13-xfce
  python3 "$D/misc_u40.py" connectudp debian-13-xfce
  echo "== $(date -u +%FT%TZ) chain1 done"
  touch "$D/chain1-done"
}
chain2() {
  wait_done debian-13
  echo "== $(date -u +%FT%TZ) chain2 flatpak debian-13 start"
  python3 "$D/flatpak_u40.py" debian-13
  wait_done debian-13-xfce
  wait_done debian-13-minimal
  python3 "$D/openinvm_u40.py" debian-13:fix debian-13-xfce:fix debian-13-minimal
  wait_done fedora-44-gnome
  python3 "$D/flatpak_u40.py" fedora-44-gnome
  wait_done fedora-44-minimal
  python3 "$D/openinvm_u40.py" fedora-44-gnome fedora-44-minimal
  echo "== $(date -u +%FT%TZ) chain2 done"
  touch "$D/chain2-done"
}
chain1 &
chain2 &
wait
