#!/bin/bash
# Integration test arms on a host without a default net qube: the test framework needs one, so give the
# test-only /var/lib/qubes/qubes-class-test.xml a throwaway net qube as default_netvm for the duration.
# usage: integ-run.sh <test id> <rpm>
set -u
D=/root/e2e/PERF-855-BEN
TEST=$1; RPM=$2
NET=e2e-p855-net
TPL=$(qubes-prefs default_template)
qvm-check -q $NET 2>/dev/null || qvm-create --class AppVM --template "$TPL" --label gray --property netvm= --property provides_network=True $NET
qvm-start --skip-if-running $NET
python3 - <<EOF
import lxml.etree
tree = lxml.etree.parse("/var/lib/qubes/qubes.xml")
props = tree.getroot().find("properties")
for p in props.findall("property"):
    if p.get("name") == "default_netvm":
        props.remove(p)
p = lxml.etree.SubElement(props, "property", name="default_netvm")
p.text = "$NET"
tree.write("/var/lib/qubes/qubes-class-test.xml", encoding="utf-8", xml_declaration=True)
print("class xml written: default_netvm", p.text)
EOF
bash $D/integ.sh stock-final "$TEST"
bash $D/integ.sh patched-final "$TEST" "$RPM"
rm -f /var/lib/qubes/qubes-class-test.xml /var/lib/qubes/qubes-test.xml
echo "class xml removed: $(ls /var/lib/qubes/qubes-class-test.xml 2>&1 | head -1)"
