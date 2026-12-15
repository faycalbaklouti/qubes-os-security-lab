# Helpers for the package-swap sessions of the test on the bare-metal test host (sourced after lib.sh).
SITE=/usr/lib/python3.13/site-packages
STOCKNVR=qubes-core-dom0-4.3.53-1.fc41.noarch
# wait until no LVM command runs (volume commits of qubes that just stopped have finished)
settle() { local i
  for i in $(seq 1 60); do
    pgrep -x lvm >/dev/null || { sleep 2; pgrep -x lvm >/dev/null || return 0; }
    sleep 1
  done; echo "WARN: LVM commands kept running for 60 s"; }
waitqubesd2() { local i; for i in $(seq 1 20); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }
# qubesd does not start while Xen has a domain that never ran (paused, no QubesDB daemon):
# destroy such a domain if it is one of this test's qubes
destroy_halfstarted() { local n
  for n in $(xl list | awk 'NR>1 && $1 ~ /^test-/ && $5 ~ /p/ {print $1}'); do
    [ -e /var/run/qubes/qubesdb.$n.sock ] && continue
    echo "destroying $n: paused in Xen without a QubesDB daemon"; xl destroy "$n"
  done; }
props() { grep -o 'property name="[a-z_0-9]*"' /var/lib/qubes/qubes.xml | sort -u; }
# property names that qubes.xml did not have before the session: reset them wherever they are stored,
# so that the stock qubesd can load the file again
reset_new_props() { local before=$1 new n
  new=$(comm -13 "$before" <(props) | sed 's/property name="\(.*\)"/\1/')
  [ -z "$new" ] && { echo "no property names in qubes.xml besides those from before the session"; return 0; }
  for n in $new; do
    python3 - "$n" <<'PY' | while read -r vm; do echo "reset $n on $vm"; if [ "$vm" = "(global)" ]; then qubes-prefs --default "$n"; else qvm-prefs --default "$vm" "$n"; fi; done
import sys
import xml.etree.ElementTree as ET
root = ET.parse("/var/lib/qubes/qubes.xml").getroot()
for prop in root.findall("./properties/property"):
    if prop.get("name") == sys.argv[1]:
        print("(global)")
for dom in root.findall("./domains/domain"):
    name = None
    hit = False
    for prop in dom.findall("./properties/property"):
        if prop.get("name") == "name":
            name = prop.text
        if prop.get("name") == sys.argv[1]:
            hit = True
    if hit and name:
        print(name)
PY
  done
  echo "property names still new: [$(comm -13 "$before" <(props) | tr '\n' ' ')]"; }
# swap_core <rpm> <note>: install a qubes-core-dom0 package and restart qubesd and qmemman
swap_core() { local R=$1 NOTE=$2
  echo "[swap] $(ts) before: $(rpm -q qubes-core-dom0)"
  rpm -K "$R" | tail -1 | sed 's|.*/||'
  settle; quiet_for_qubesd; destroy_halfstarted
  rpm -Uvh --oldpackage --replacepkgs --quiet "$R" || { echo "[swap] rpm failed"; return 1; }
  systemctl restart qubesd
  if ! waitqubesd2; then
    echo "[swap] qubesd does not answer, trying once more"; journalctl -u qubesd --since -1min --no-pager -o cat | tail -3
    destroy_halfstarted; systemctl reset-failed qubesd; systemctl start qubesd; waitqubesd2 || return 1
  fi
  systemctl restart qubes-qmemman; sleep 2
  echo "[swap] $(ts) after: $(rpm -q qubes-core-dom0)  qubesd: $(systemctl is-active qubesd)  qmemman: $(systemctl is-active qubes-qmemman)"
  echo "$(ts) $LANE SWAP $(rpm -q qubes-core-dom0) ($NOTE)" >> /root/shared/SWAP.log; }
