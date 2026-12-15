#!/bin/bash
set -u
cd /build
apt-get -qq update >/dev/null 2>&1 && apt-get -qq install -y --no-install-recommends build-essential libssl-dev ca-certificates curl bzip2 >/dev/null 2>&1
echo "page's RPM link: $(curl -sS -o /dev/null -w '%{http_code}' -m 30 https://yum.qubes-os.org/r4.0/current/vm/fc28/rpm/scrypt-1.2.1-1.fc28.x86_64.rpm)"
curl -sS -L -m 120 -o scrypt-1.2.1.tgz https://www.tarsnap.com/scrypt/scrypt-1.2.1.tgz; echo "download exit $?"
sha256sum scrypt-1.2.1.tgz
tar xzf scrypt-1.2.1.tgz && cd scrypt-1.2.1 && ./configure >/dev/null 2>&1 && make >/dev/null 2>&1; echo "build exit $?"
./scrypt --version 2>&1 | head -1
export PATH=/build/scrypt-1.2.1:$PATH
command -v scrypt
backup_pass=$(cat /data/pass)
BK=$(ls /data/c/qubes-2* | head -1)
mkdir -p /work && cd /work
tar -i -xf $BK backup-header qubes.xml.000.enc; backup_id=$(sed -n 's/^backup-id=//p' backup-header)
VM=$(tar -i -tf $BK | grep 'private.img.000.enc' | cut -d/ -f1); tar -i -xf $BK $VM/
echo "--- scrypt 1.2.1 on a part made by Qubes OS 4.3.2 (scrypt 1.3.3): good part to a file"
echo "$backup_id!$VM/private.img.001!$backup_pass" | scrypt dec -P $VM/private.img.001.enc /work/out; echo "    exit $?; $(stat -c %s /work/out 2>/dev/null) bytes"
cp $VM/private.img.001.enc /work/bad.enc; printf '\x5a' | dd of=/work/bad.enc bs=1 seek=1000000 conv=notrunc status=none
mkdir -p /work/b/$VM; cp /work/bad.enc /work/b/$VM/private.img.001.enc
echo "--- modified part to a file"
(cd /work/b && echo "$backup_id!$VM/private.img.001!$backup_pass" | scrypt dec -P $VM/private.img.001.enc /work/out2; echo "    exit $?; $(stat -c %s /work/out2 2>/dev/null) bytes written")
echo "--- wrong passphrase to a file"
echo "$backup_id!$VM/private.img.001!wrong" | scrypt dec -P $VM/private.img.001.enc /work/out3; echo "    exit $?; out3: $(stat -c %s /work/out3 2>/dev/null || echo 'not created')"
echo "--- the changed step 8 commands with scrypt 1.2.1, untouched backup"
. /cmds/changed/gz/step8.sh
sha256sum $VM/private.img | cut -d' ' -f1
echo "files left in /tmp: $(ls -A /tmp | wc -l)"
echo "--- the changed step 8 commands with scrypt 1.2.1, last part modified"
rm -f $VM/private.img; cp /work/bad.enc $VM/private.img.001.enc
. /cmds/changed/gz/step8.sh
ls -la $VM/private.img 2>&1
echo "--- the changed step 6 commands with scrypt 1.2.1"
. /cmds/changed/gz/step6.sh
sha256sum qubes.xml
echo "[[SCRYPT121-END]]"
