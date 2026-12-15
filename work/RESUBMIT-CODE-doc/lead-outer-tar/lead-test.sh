#!/bin/bash
set -u
backup_pass=$(cat /data/pass)
VM=$1
echo "versions: $(dpkg-query -W -f='${Package} ${Version}; ' scrypt tar bash); $(date -u +%FT%TZ)"
echo "members of the modified archive (metadata of a real backup made by Qubes OS 4.3.2, plus five added members):"
tar -i -tvf /lead/marker-step1.tar | awk '{print "    " $1, $3, $6, $7, $8}'
mkdir -p /work/home && cd /work/home
echo "my own file, not part of the backup" > my-file.txt
echo "--- the working directory before:"; ls -la | sed -e 's/^/    /'
echo '--- [step 1] tar -i -xvf marker-step1.tar backup-header backup-header.hmac qubes.xml.000.enc'
tar -i -xvf /lead/marker-step1.tar backup-header backup-header.hmac qubes.xml.000.enc 2>&1 | sed -e 's/^/    /'
echo "--- the working directory after step 1:"; ls -la | sed -e 's/^/    /'
echo "    marker-from-step-1.txt: $(cat marker-from-step-1.txt 2>&1)"
echo '--- [step 3] the page command: scrypt dec -P backup-header.hmac backup-header.verified && diff -qs backup-header backup-header.verified'
set +H
echo "backup-header!$backup_pass" |\
    scrypt dec -P backup-header.hmac backup-header.verified && \
    diff -qs backup-header backup-header.verified
echo "    [step 3 exit status $?]"
echo "    my-file.txt now: $(stat -c %s my-file.txt) bytes: $(head -c 60 my-file.txt | tr '\n' ' ')"
echo "--- [step 7] tar -i -xvf marker-step1.tar $VM/"
tar -i -xvf /lead/marker-step1.tar $VM/ 2>&1 | sed -e 's/^/    /'
echo "--- the working directory after step 7:"; ls -la | sed -e 's/^/    /'
echo "    marker-from-step-7.txt: $(cat marker-from-step-7.txt 2>&1)"
echo "--- control: the same steps 1 and 3 with the unmodified metadata"
mkdir -p /work/home2 && cd /work/home2; echo "my own file, not part of the backup" > my-file.txt
tar -i -xvf /lead/plain.tar backup-header backup-header.hmac qubes.xml.000.enc 2>&1 | sed -e 's/^/    /'
echo "backup-header!$backup_pass" | scrypt dec -P backup-header.hmac backup-header.verified && diff -qs backup-header backup-header.verified
ls -la | sed -e 's/^/    /'; echo "    my-file.txt: $(cat my-file.txt)"
echo "[[LEAD-TEST-END]]"
