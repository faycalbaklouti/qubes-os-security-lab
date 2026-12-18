import sys

import lxml.etree as E

path, name, value = sys.argv[1:4]
tree = E.parse(path)
for dom in tree.getroot().iterfind("./domains/domain"):
    props = dom.find("properties")
    found = None if props is None else props.find("property[@name='name']")
    if found is None or found.text != name:
        continue
    netvm = props.find("property[@name='netvm']")
    if netvm is None:
        netvm = E.SubElement(props, "property", name="netvm")
    old = netvm.text
    netvm.text = value
    tree.write(path, encoding="utf-8", xml_declaration=True)
    print("{}: netvm {!r} -> {!r} in {}".format(name, old, value, path))
    break
else:
    sys.exit("no domain {} in {}".format(name, path))
