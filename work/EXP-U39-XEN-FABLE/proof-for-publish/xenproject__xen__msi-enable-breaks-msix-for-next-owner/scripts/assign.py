import xml.etree.ElementTree as ET

tree = ET.parse("/var/lib/qubes/qubes.xml")
for domain in tree.getroot().iter("domain"):
    names = [p.text for p in domain.iter("property") if p.get("name") == "name"]
    name = names[0] if names else "?"
    for devices in domain.iter("devices"):
        for dev in devices:
            if dev.get("id") == "00_11.0":
                options = [(o.get("name"), o.text) for o in dev.iter("option")]
                print("ASSIGN", name, dev.attrib, options)
