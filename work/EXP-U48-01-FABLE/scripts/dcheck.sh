#!/bin/bash
# Design check for the plan: does "jcat-tool verify" exit 0 and print "PASSED pkcs7" when the jcat item ID
# names a different, genuinely signed file than the one dom0 is about to trust? Test CA only, dom0 scratch dir.
set -euo pipefail
W=/root/e2e/u48f/dcheck
rm -rf "$W"; mkdir -p "$W"/{pki,trusted,untrusted/tmpdir}; cd "$W"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) jcat=$(rpm -q libjcat) openssl=$(rpm -q openssl)"
openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out pki/test-ca.pem -days 2 -subj "/CN=TEST CA" -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign 2>/dev/null
openssl req -newkey rsa:2048 -nodes -keyout s.key -out s.csr -subj "/CN=TEST signer" 2>/dev/null
printf 'basicConstraints=CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=codeSigning\n' > s.ext
openssl x509 -req -in s.csr -CA pki/test-ca.pem -CAkey ca.key -CAcreateserial -days 2 -out s.pem -extfile s.ext 2>/dev/null
# genuine older metadata already trusted by dom0, and its genuine signature + checksum in a jcat
echo '<components><component><id>genuine</id></component></components>' | xz > trusted/firmware.xml.xz
openssl cms -sign -binary -in trusted/firmware.xml.xz -signer s.pem -inkey s.key -outform PEM -out old.p7b
sed -i -e 's/BEGIN CMS/BEGIN PKCS7/' -e 's/END CMS/END PKCS7/' old.p7b
sha256sum trusted/firmware.xml.xz | cut -d' ' -f1 | tr -d '\n' > old.sha256
jcat-tool import old.jcat firmware.xml.xz old.p7b >/dev/null
jcat-tool import old.jcat firmware.xml.xz old.sha256 >/dev/null
# forged new metadata in the untrusted dir; its jcat reuses the genuine blobs under an ID that names the trusted file
echo '<components><component><id>forged</id></component></components>' | xz > untrusted/tmpdir/firmware.xml.xz
python3 - <<'PY'
import gzip, json
d = json.loads(gzip.open("old.jcat").read())
d["Items"][0]["Id"] = "../../trusted/firmware.xml.xz"
d["Items"][0]["AliasIds"] = ["firmware.xml.xz"]
with gzip.open("untrusted/tmpdir/firmware.xml.xz.jcat", "wt") as f:
    json.dump(d, f)
print("forged jcat item:", d["Items"][0]["Id"], d["Items"][0]["AliasIds"], [b["Kind"] for b in d["Items"][0]["Blobs"]])
PY
cd untrusted/tmpdir
echo '$ jcat-tool verify firmware.xml.xz.jcat --public-keys pki   (cwd = untrusted dir, as _jcat_verification runs it)'
set +e
LC_ALL=C jcat-tool verify "$PWD/firmware.xml.xz.jcat" --public-keys "$W/pki"; echo "exit=$?"
echo '$ same, naming the file to check: jcat-tool verify firmware.xml.xz.jcat firmware.xml.xz'
LC_ALL=C jcat-tool verify "$PWD/firmware.xml.xz.jcat" firmware.xml.xz --public-keys "$W/pki"; echo "exit=$?"
echo '$ openssl cms -verify of the same genuine signature over the file dom0 would trust'
openssl cms -verify -inform PEM -in "$W/old.p7b" -content firmware.xml.xz -binary -out /dev/null -CAfile "$W/pki/test-ca.pem" -no-CApath -no-CAstore -purpose codesign; echo "exit=$?"
cd /; rm -rf "$W"; echo "scratch removed"
