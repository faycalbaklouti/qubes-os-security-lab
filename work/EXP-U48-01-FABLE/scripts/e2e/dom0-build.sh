#!/bin/bash
# dom0 scratch: test CAs, TLS stand-in certificate, and the cases the stand-in serves (G signed by a test CA, F1 forged
# with a SHA-256-only jcat, LVFS genuine files fetched from fwupd.org and cdn.fwupd.org).
set -euo pipefail
B=/root/e2e/u48f
W=$B/art
rm -rf "$W"
mkdir -p "$W"
cd "$W"
q() { "$@" > /dev/null 2>&1; }
q openssl req -x509 -newkey rsa:2048 -noenc -keyout lvfs-ca.key -out lvfs-ca.pem -days 7 \
  -subj "/O=Test Firmware Service/CN=TEST LVFS CA" -addext basicConstraints=critical,CA:TRUE \
  -addext keyUsage=critical,keyCertSign,cRLSign
q openssl req -newkey rsa:2048 -noenc -keyout sign.key -out sign.csr -subj "/O=Test Firmware Service/CN=TEST LVFS signer"
printf 'basicConstraints=CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=codeSigning\n' > sign.ext
q openssl x509 -req -in sign.csr -CA lvfs-ca.pem -CAkey lvfs-ca.key -CAcreateserial -days 7 -out sign.pem -extfile sign.ext
q openssl req -x509 -newkey rsa:2048 -noenc -keyout tls-ca.key -out tls-ca.pem -days 7 -subj "/CN=TEST TLS CA" \
  -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign
q openssl req -newkey rsa:2048 -noenc -keyout srv.key -out srv.csr -subj "/CN=fwupd.org"
printf 'subjectAltName=DNS:fwupd.org,DNS:cdn.fwupd.org\nbasicConstraints=CA:FALSE\nextendedKeyUsage=serverAuth\n' > srv.ext
q openssl x509 -req -in srv.csr -CA tls-ca.pem -CAkey tls-ca.key -CAcreateserial -days 7 -out srv.pem -extfile srv.ext
mkdir -p pki
cp lvfs-ca.pem pki/

mkcab() {
  mkdir -p "cab-$1"
  printf '%s\n' "$2" > "cab-$1/firmware.rom"
  printf '<component type="firmware"><id>org.heads.x230</id></component>\n' > "cab-$1/firmware.metainfo.xml"
  q gcab -c -n "heads-x230-0.2.9-$1.cab" "cab-$1/firmware.rom" "cab-$1/firmware.metainfo.xml"
}
sha() { sha256sum "$1" | cut -d' ' -f1; }
meta() {
  cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<components origin="lvfs" version="0.9">
  <component type="firmware">
    <id>org.heads.x230.firmware</id>
    <releases>
      <release version="0.2.9">
        <location>https://fwupd.org/downloads/$1</location>
        <checksum type="sha256" filename="$1">$(sha "$1")</checksum>
      </release>
    </releases>
  </component>
</components>
EOF
}
mkcab good "GENUINE-HEADS-ROM-0.2.9"
mkcab evil "ROM-CHOSEN-BY-THE-UPDATEVM"

mkdir -p case-G/downloads case-F1/downloads case-LVFS/downloads
meta heads-x230-0.2.9-good.cab | xz > case-G/downloads/firmware.xml.xz
q openssl cms -sign -binary -in case-G/downloads/firmware.xml.xz -signer sign.pem -inkey sign.key -outform PEM -out G.p7b
sed -i -e 's/BEGIN CMS/BEGIN PKCS7/' -e 's/END CMS/END PKCS7/' G.p7b
printf '%s' "$(sha case-G/downloads/firmware.xml.xz)" > G.sha256
q jcat-tool import case-G/downloads/firmware.xml.xz.jcat firmware.xml.xz G.p7b
q jcat-tool import case-G/downloads/firmware.xml.xz.jcat firmware.xml.xz G.sha256
cp heads-x230-0.2.9-good.cab case-G/downloads/

meta heads-x230-0.2.9-evil.cab | xz > case-F1/downloads/firmware.xml.xz
printf '%s' "$(sha case-F1/downloads/firmware.xml.xz)" > F1.sha256
q jcat-tool import case-F1/downloads/firmware.xml.xz.jcat firmware.xml.xz F1.sha256
cp heads-x230-0.2.9-evil.cab case-F1/downloads/

cp "$B"/bundle/lvfs/firmware* case-LVFS/downloads/
cp "$B"/bundle/e2e/serve.py .
tar -cf standin.tar case-G case-F1 case-LVFS srv.pem srv.key tls-ca.pem serve.py

echo "== cases (host $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id))"
for c in G F1; do
  echo "case $c: firmware.xml.xz sha256 $(sha case-$c/downloads/firmware.xml.xz)"
  LC_ALL=C jcat-tool info "case-$c/downloads/firmware.xml.xz.jcat" | grep -E 'ID|Kind|Flags' | sed 's/^/    /'
done
echo "case F1 cab firmware.rom: $(cat cab-evil/firmware.rom), case G cab firmware.rom: $(cat cab-good/firmware.rom)"
echo "case LVFS files: $(cd case-LVFS/downloads && sha256sum * | sed 's/  / /' | tr '\n' ';')"
