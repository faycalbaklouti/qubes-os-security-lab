#!/bin/bash
# Integration test arms for the branch on ben-grande:cache-devices-xml, on a host without a
# default net qube: the test framework needs one, so the test-only qubes-class-test.xml gets a
# throwaway net qube as default_netvm for the duration (as integ-run.sh did for the package arms).
# Arms: ben's base and ben's head, each with our integration test file, then our head.
# usage: integ-src-run.sh <test id>     (run under flock /root/e2e/LOCK)
set -u
D=/root/e2e/PERF-855-BEN
TEST=$1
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
for arm in ben-base ben-head ours; do
    bash $D/integ-src.sh src-$arm "$TEST" $D/src-$arm
done
rm -f /var/lib/qubes/qubes-class-test.xml /var/lib/qubes/qubes-test.xml
qvm-shutdown --wait --timeout 120 $NET; qvm-remove -f $NET
echo "class xml removed: $(ls /var/lib/qubes/qubes-class-test.xml 2>&1 | head -1); net qube: $(qvm-check $NET 2>&1)"
echo "INTEG_SRC_DONE"
