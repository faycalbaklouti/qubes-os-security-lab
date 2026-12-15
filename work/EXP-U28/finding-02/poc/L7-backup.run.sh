set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L7-backup.log) 2>&1
W=/root/completion-20261212/EXP-U28/backup; rm -rf $W; mkdir -p $W; cd $W
echo "== L7 backup-emergency-restore-v4.rst $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; rpm -q scrypt qubes-core-admin-client
qvm-check -q e2e-u28-bk 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm='' e2e-u28-bk
qvm-prefs e2e-u28-bk maxmem 0; qvm-prefs e2e-u28-bk memory 800; ready e2e-u28-bk
qvm-run -p e2e-u28-bk 'head -c 8000000 /dev/urandom > ~/random.bin; echo "ORIGINAL marker" > ~/marker.txt; sync; sha256sum ~/random.bin ~/marker.txt' < /dev/null
qvm-run -p e2e-u28-bk 'cat ~/random.bin' < /dev/null > random.bin; sha256sum random.bin
qvm-shutdown --wait e2e-u28-bk
printf 'u28-backup-pass-1\n' > pass.txt
mkdir -p out; qvm-backup --yes --passphrase-file pass.txt --compress $W/out e2e-u28-bk 2>&1 | tail -5
B=$(cd $W && ls out/qubes-* | head -1); echo "backup file: $B ($(stat -c %s $W/$B) bytes)"; tar -tvf $W/$B
emergency() { # $1 = backup file, $2 = work dir; steps 1-8 of the page, commands as written
  rm -rf $2; mkdir -p $2; cd $2
  tar -i -xvf $1 backup-header backup-header.hmac qubes.xml.000.enc
  backup_pass=u28-backup-pass-1
  set +H
  echo "backup-header!$backup_pass" |\
      scrypt dec -P backup-header.hmac backup-header.verified && \
      diff -qs backup-header backup-header.verified
  cat backup-header
  backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  echo "$backup_id!qubes.xml.000!$backup_pass" |\
      scrypt dec -P qubes.xml.000.enc | gzip -d | tar -xv
  echo "[step 6 pipeline exit status: $?]"
  echo "-- page step 7 (xmlstarlet listing; same XPath with python3 here, xmlstarlet is not in dom0):"; python3 /root/completion-20261212/EXP-U28/bp.py qubes.xml | grep -v "^ *$" | grep -E " vm[0-9]+/$|^e2e" 
  BP=$(python3 /root/completion-20261212/EXP-U28/bp.py qubes.xml | awk '$1=="e2e-u28-bk"{print $2}'); BP=${BP%/}
  echo "backup-path of e2e-u28-bk: $BP"
  tar -i -xvf $1 $BP
  find $BP -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
      done | gzip -d | tar -xv
  echo "[step 8 pipeline exit status: $?]"
  ls -l $BP
  sha256sum $BP/private.img; mkdir -p mnt && mount -o loop,ro $BP/private.img mnt && sha256sum mnt/home/user/random.bin mnt/home/user/marker.txt; umount mnt 2>/dev/null
  cd $W
}
echo; echo "######## ARM A: page steps on the untouched backup"
emergency $W/$B $W/restore-clean
echo; echo "######## tamper: flip one ciphertext bit in the private.img chunk (needs no passphrase)"
rm -rf tam; mkdir -p tam
BP=$(tar -i -tf $W/$B | grep -o '^vm[0-9]*' | sort -u | head -1); MEM=$(tar -i -tf $W/$B | grep "^$BP/private.img" | sort -V | tail -1); echo "chunk member: $MEM"
(cd tam && tar -i -xf $W/$B $MEM)
bid=$(sed -n 's/^backup-id=//p' restore-clean/backup-header)
echo "$bid!${MEM%.enc}!u28-backup-pass-1" | scrypt dec -P tam/$MEM chunk.plain && ls -l chunk.plain
python3 /root/completion-20261212/EXP-U28/tamper2.py $W/$B $MEM chunk.plain random.bin $W/tampered-backup
cmp -l $W/$B $W/tampered-backup; ls -l $W/$B $W/tampered-backup
echo; echo "######## ARM B: page steps on the tampered backup"
emergency $W/tampered-backup $W/restore-tampered
echo "[differing bytes between clean and tampered restore of private.img: $(cmp -l restore-clean/$BP/private.img restore-tampered/$BP/private.img | wc -l)]"
cmp -l restore-clean/$BP/private.img restore-tampered/$BP/private.img | head -3
echo; echo "######## scrypt dec to an output FILE when the HMAC check fails (behaviour the fix relies on)"
rm -rf tam2; mkdir tam2; (cd tam2 && tar -i -xf $W/tampered-backup $MEM); echo "$bid!${MEM%.enc}!u28-backup-pass-1" | scrypt dec -P tam2/$MEM out-file.test; echo "[scrypt exit $?]"; ls -l out-file.test 2>&1

echo '[[SCRIPT-END L7-backup]]'
