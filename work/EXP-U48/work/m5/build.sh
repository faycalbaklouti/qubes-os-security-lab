#!/bin/bash
# EXP-U48 method 5: build the stand-in firmware service content in dom0 scratch (trusted side tooling only).
set -euo pipefail
W=/root/completion-20261212/EXP-U48/m5/art
rm -rf "$W"; mkdir -p "$W"; cd "$W"
# test CAs: metadata signing CA (stands in for LVFS CA), TLS CA for fwupd.org stand-in
openssl req -x509 -newkey rsa:2048 -nodes -keyout lvfs-ca.key -out lvfs-ca.pem -days 30 -subj "/O=Test Firmware Service/CN=TEST LVFS CA" -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign,cRLSign 2>/dev/null
openssl req -newkey rsa:2048 -nodes -keyout sign.key -out sign.csr -subj "/O=Test Firmware Service/CN=TEST LVFS signer" 2>/dev/null
printf 'basicConstraints=CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=codeSigning\n' > sign.ext
openssl x509 -req -in sign.csr -CA lvfs-ca.pem -CAkey lvfs-ca.key -CAcreateserial -days 30 -out sign.pem -extfile sign.ext 2>/dev/null
openssl req -x509 -newkey rsa:2048 -nodes -keyout tls-ca.key -out tls-ca.pem -days 30 -subj "/CN=TEST TLS CA" -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign 2>/dev/null
openssl req -newkey rsa:2048 -nodes -keyout srv.key -out srv.csr -subj "/CN=fwupd.org" 2>/dev/null
printf 'subjectAltName=DNS:fwupd.org\nbasicConstraints=CA:FALSE\nextendedKeyUsage=serverAuth\n' > srv.ext
openssl x509 -req -in srv.csr -CA tls-ca.pem -CAkey tls-ca.key -CAcreateserial -days 30 -out srv.pem -extfile srv.ext 2>/dev/null

mkcab() { # name payload-text
  mkdir -p "cab-$1"; printf '%s\n' "$2" > "cab-$1/firmware.rom"
  printf '<component type="firmware"><id>org.heads.x230</id></component>\n' > "cab-$1/firmware.metainfo.xml"
  gcab -c -n "heads-x230-0.2.9-$1.cab" "cab-$1/firmware.rom" "cab-$1/firmware.metainfo.xml" >/dev/null 2>&1 || gcab -c "heads-x230-0.2.9-$1.cab" -C "cab-$1" firmware.rom firmware.metainfo.xml >/dev/null
}
mkcab good "GENUINE-HEADS-ROM-0.2.9"
mkcab evil "EVIL-ROM-ATTACKER-CONTROLLED"
sha() { sha256sum "$1" | cut -d' ' -f1; }
meta() {
  local c=$1
  cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<components origin="lvfs" version="0.9">
  <component type="firmware">
    <id>org.heads.x230.firmware</id>
    <releases>
      <release version="0.2.9">
        <location>https://fwupd.org/downloads/$c</location>
        <checksum type="sha256" filename="$c">$(sha $c)</checksum>
      </release>
    </releases>
  </component>
</components>
EOF
}
mkcase() { mkdir -p "case-$1/downloads"; }
# G: good: metadata signed by test CA, jcat has p7b + sha256, genuine cab
mkcase G; meta heads-x230-0.2.9-good.cab > Gmeta.xml; xz -k -c Gmeta.xml > case-G/downloads/firmware.xml.xz
openssl cms -sign -binary -in case-G/downloads/firmware.xml.xz -signer sign.pem -inkey sign.key -certfile lvfs-ca.pem -outform PEM -out Gsig.p7b
sed -i -e 's/BEGIN CMS/BEGIN PKCS7/' -e 's/END CMS/END PKCS7/' Gsig.p7b
jcat-tool import case-G/downloads/firmware.xml.xz.jcat firmware.xml.xz Gsig.p7b >/dev/null
printf '%s' "$(sha case-G/downloads/firmware.xml.xz)" > Gsha.sha256; jcat-tool import case-G/downloads/firmware.xml.xz.jcat firmware.xml.xz Gsha.sha256 >/dev/null
cp heads-x230-0.2.9-good.cab case-G/downloads/
# F1: forged metadata (points at evil cab), jcat contains only sha256 of the forged file (no signature)
mkcase F1; meta heads-x230-0.2.9-evil.cab > F1meta.xml; xz -k -c F1meta.xml > case-F1/downloads/firmware.xml.xz
printf '%s' "$(sha case-F1/downloads/firmware.xml.xz)" > F1sha.sha256
jcat-tool import case-F1/downloads/firmware.xml.xz.jcat firmware.xml.xz F1sha.sha256 >/dev/null
cp heads-x230-0.2.9-evil.cab case-F1/downloads/
# F2: forged metadata + jcat with the genuine p7b (signature of the good metadata) and sha256 of forged file
mkcase F2; cp case-F1/downloads/firmware.xml.xz case-F2/downloads/
jcat-tool import case-F2/downloads/firmware.xml.xz.jcat firmware.xml.xz Gsig.p7b >/dev/null
jcat-tool import case-F2/downloads/firmware.xml.xz.jcat firmware.xml.xz F1sha.sha256 >/dev/null
cp heads-x230-0.2.9-evil.cab case-F2/downloads/
# F3: forged metadata signed by an attacker's own CA (not the trusted one)
mkcase F3; cp case-F1/downloads/firmware.xml.xz case-F3/downloads/
openssl req -x509 -newkey rsa:2048 -nodes -keyout atk-ca.key -out atk-ca.pem -days 30 -subj "/O=Test Firmware Service/CN=TEST LVFS CA" -addext basicConstraints=critical,CA:TRUE 2>/dev/null
openssl req -newkey rsa:2048 -nodes -keyout atk.key -out atk.csr -subj "/CN=atk" 2>/dev/null
openssl x509 -req -in atk.csr -CA atk-ca.pem -CAkey atk-ca.key -CAcreateserial -days 30 -out atk.pem -extfile sign.ext 2>/dev/null
openssl cms -sign -binary -in case-F3/downloads/firmware.xml.xz -signer atk.pem -inkey atk.key -certfile atk-ca.pem -outform PEM -out F3sig.p7b
sed -i -e 's/BEGIN CMS/BEGIN PKCS7/' -e 's/END CMS/END PKCS7/' F3sig.p7b
jcat-tool import case-F3/downloads/firmware.xml.xz.jcat firmware.xml.xz F3sig.p7b >/dev/null
jcat-tool import case-F3/downloads/firmware.xml.xz.jcat firmware.xml.xz F1sha.sha256 >/dev/null
cp heads-x230-0.2.9-evil.cab case-F3/downloads/
ls -R case-* | head -40
for c in G F1 F2 F3; do echo "== $c"; jcat-tool info case-$c/downloads/firmware.xml.xz.jcat | head -20; done
tar -C "$W" -cf /root/completion-20261212/EXP-U48/m5/standin.tar case-G case-F1 case-F2 case-F3 srv.pem srv.key tls-ca.pem
echo BUILD_OK
