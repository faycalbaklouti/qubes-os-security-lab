# class-xml.py <qubes.xml> <qubes-class-test.xml> <netvm>: the test-only copy of qubes.xml with a default net qube,
# because the test base reads self.app.default_netvm.name in its cleanup and this host has none.
import sys

import lxml.etree

src, dst, netvm = sys.argv[1:]
tree = lxml.etree.parse(src)
props = tree.getroot().find("properties")
for p in props.findall("property[@name='default_netvm']"):
    props.remove(p)
lxml.etree.SubElement(props, "property", name="default_netvm").text = netvm
tree.write(dst, encoding="utf-8", xml_declaration=True, pretty_print=True)
print("test-only default_netvm:", netvm)
