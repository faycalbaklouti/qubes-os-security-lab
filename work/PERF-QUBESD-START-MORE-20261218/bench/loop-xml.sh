#!/bin/bash
# Load a copy of qubes.xml with a netvm loop (sys-net -> sys-firewall -> sys-net) in offline mode with the code of main
# and of the netvm change (R4.4 lab dom0, as root, read-only for qubesd), and print the netvms after load and the error
# the load check logs. Runs after the in-process session. usage: systemd-run --unit pqm-loop bash /root/pqm/loop-xml.sh
set -u
D=/root/pqm
while systemctl is-active -q pqm-final; do sleep 10; done
O=$D/results/loop
mkdir -p "$O"
python3 - "$O/qubes-loop.xml" <<'PY'
import sys
import lxml.etree
tree = lxml.etree.parse("/var/lib/qubes/qubes.xml")
for dom in tree.find("domains"):
    if dom.findtext("properties/property[@name='name']") == "sys-net":
        props = dom.find("properties")
        for prop in props.findall("property[@name='netvm']"):
            props.remove(prop)
        lxml.etree.SubElement(props, "property", name="netvm").text = "sys-firewall"
tree.write(sys.argv[1], xml_declaration=True, encoding="utf-8")
PY
for arm in main nv; do
    echo "== $arm $(cat $D/trees/$arm/TREE)"
    PYTHONPATH=$D/trees/$arm python3 - "$O/qubes-loop.xml" <<'PY' 2>&1
import logging
import sys
import qubes
logging.basicConfig(level=logging.ERROR, format="%(levelname)s %(name)s: %(message)s")
app = qubes.Qubes(sys.argv[1], offline_mode=True)
for name in ("sys-net", "sys-firewall"):
    print("{} netvm after load: {}".format(name, app.domains[name].netvm))
app.close()
PY
done > "$O/loop-xml.log"
touch "$O/done"
