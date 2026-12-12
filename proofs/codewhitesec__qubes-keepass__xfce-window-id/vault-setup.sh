#!/bin/bash
# Runs as "user" in the throwaway vault qube. Builds a test KeePassXC
# database with one entry, exposes its root group to KeePassXC's Secret
# Service integration (what the README has you do in the database settings),
# and writes the KeePassXC settings the README asks for.
set -eu
P=k1a-db-password
cd ~; rm -f k1a.kdbx k1a.xml
printf '%s\n%s\n' "$P" "$P" | keepassxc-cli db-create -q -p k1a.kdbx
printf '%s\n%s\n' "$P" "e2e-secret-pw-4711" | keepassxc-cli add -q -u alice --url https://example.test -p k1a.kdbx "Test Login" 
printf '%s\n' "$P" | keepassxc-cli export -q -f xml k1a.kdbx > k1a.xml
python3 - <<'PY'
import base64, uuid, xml.etree.ElementTree as ET
t = ET.parse("k1a.xml"); r = t.getroot()
g = r.find("Root/Group/UUID").text
gid = "{%s}" % uuid.UUID(bytes=base64.b64decode(g))
meta = r.find("Meta"); cd = meta.find("CustomData")
if cd is None: cd = ET.SubElement(meta, "CustomData")
it = ET.SubElement(cd, "Item"); ET.SubElement(it, "Key").text = "FDO_SECRETS_EXPOSED_GROUP"; ET.SubElement(it, "Value").text = gid
t.write("k1a.xml", encoding="utf-8", xml_declaration=True)
print("exposed group", gid)
PY
rm -f k1a.kdbx
printf '%s\n%s\n' "$P" "$P" | keepassxc-cli import -q -p k1a.xml k1a.kdbx
rm -f k1a.xml
printf '%s\n' "$P" | keepassxc-cli ls -q k1a.kdbx
mkdir -p ~/.config/keepassxc ~/.local/bin
cat > ~/.config/keepassxc/keepassxc.ini <<'I'
[General]
ConfigVersion=2
UpdateCheckMessageShown=true

[FdoSecrets]
Enabled=true
ShowNotification=false
ConfirmAccessItem=false
I
