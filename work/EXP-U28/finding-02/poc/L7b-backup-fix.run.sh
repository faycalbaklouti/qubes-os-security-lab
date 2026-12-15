set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L7b-backup-fix.log) 2>&1
echo "== L7b patched emergency-restore steps (qubes-doc branch u28-emergency-restore-verify-first) $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
W=/root/completion-20261212/EXP-U28/backup; cd $W
B=$W/$(cd $W && ls out/qubes-* | head -1); echo "backup: $B"
backup_pass=u28-backup-pass-1
patched() { # $1 = backup file, $2 = work dir; page steps 1-5 as written, then the patched steps 6 and 8
  rm -rf $2; mkdir -p $2; cd $2
  tar -i -xf $1 backup-header backup-header.hmac qubes.xml.000.enc
  set +H
  echo "backup-header!$backup_pass" | scrypt dec -P backup-header.hmac backup-header.verified && diff -qs backup-header backup-header.verified
  backup_id=$(sed -n 's/^backup-id=//p' backup-header)
  echo "-- patched step 6:"
  echo "$backup_id!qubes.xml.000!$backup_pass" |\
      scrypt dec -P qubes.xml.000.enc qubes.xml.000 && \
      gzip -d < qubes.xml.000 | tar -xv
  echo "[step 6 exit $?]"; ls -l qubes.xml 2>&1 | tail -1
  BP=$(tar -i -tf $1 | grep -o '^vm[0-9]*' | sort -u | head -1)
  tar -i -xf $1 $BP/
  echo "-- patched step 8, first command (parts: $(ls $BP | tr '\n' ' ')):"
  (find $BP/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
      f_dec=${f_enc%.enc}; \
      echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null || exit 1; \
      done) && echo "All parts verified"
  rc=$?; echo "[first command exit $rc]"
  if [ $rc = 0 ]; then
    echo "-- second command (the first printed All parts verified):"
    find $BP/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
        f_dec=${f_enc%.enc}; \
        echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
        done | gzip -d | tar -xv
    echo "[second command exit $?]"; sha256sum $BP/private.img
  else
    echo "-- second command not run (the patched page says to stop here)"; ls $BP
  fi
  cd $W
}
echo; echo "######## ARM after-1: patched steps on the untouched backup"; patched $B $W/p-clean
echo; echo "######## ARM after-2: patched steps on the bit-flipped backup (tampered-backup from L7)"; patched $W/tampered-backup $W/p-tampered
echo; echo "######## ARM revert: the page's original step 8 on the bit-flipped backup"
cd $W/p-tampered; backup_id=$(sed -n 's/^backup-id=//p' backup-header); BP=$(ls -d vm*)
find $BP/ -name 'private.img.*.enc' | sort -V | while read f_enc; do \
    f_dec=${f_enc%.enc}; \
    echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break; \
    done | gzip -d | tar -xv
echo "[page pipeline exit $?]"; sha256sum $BP/private.img; cd $W
echo; echo "######## qubes.xml part with one bit flipped: page's step 6 vs patched step 6"
python3 - $B $W/tampered-xml-backup <<'PY'
import sys, tarfile, shutil
src, out = sys.argv[1:3]
with tarfile.open(src, ignore_zeros=True) as tf:
    off = [m.offset_data for m in tf if m.name == "qubes.xml.000.enc"][0]
shutil.copyfile(src, out)
with open(out, "r+b") as f:
    f.seek(off + 96 + 1000); b = f.read(1)[0]; f.seek(off + 96 + 1000); f.write(bytes([b ^ 1]))
print("flipped bit 0 of qubes.xml.000.enc ciphertext byte", 96 + 1000)
PY
rm -rf $W/x-page && mkdir $W/x-page && cd $W/x-page && tar -i -xf $W/tampered-xml-backup backup-header qubes.xml.000.enc; backup_id=$(sed -n 's/^backup-id=//p' backup-header)
echo "-- page's step 6:"; echo "$backup_id!qubes.xml.000!$backup_pass" | scrypt dec -P qubes.xml.000.enc | gzip -d | tar -xv; echo "[exit $?]"; ls -l qubes.xml 2>&1
rm -rf $W/x-fix && mkdir $W/x-fix && cd $W/x-fix && tar -i -xf $W/tampered-xml-backup backup-header qubes.xml.000.enc
echo "-- patched step 6:"; echo "$backup_id!qubes.xml.000!$backup_pass" | scrypt dec -P qubes.xml.000.enc qubes.xml.000 && gzip -d < qubes.xml.000 | tar -xv; echo "[exit $?]"; ls -l qubes.xml 2>&1
cd $W
echo; echo "######## regression: a backup with several parts, restored with the patched steps"
ready e2e-u28-bk
qvm-run -p e2e-u28-bk 'head -c 230000000 /dev/urandom > ~/big.bin; sync; sha256sum ~/big.bin' < /dev/null
qvm-shutdown --wait e2e-u28-bk
rm -rf $W/out2; mkdir $W/out2; qvm-backup --yes --passphrase-file $W/pass.txt --compress $W/out2 e2e-u28-bk > /dev/null 2>&1; echo "[qvm-backup exit $?]"
B2=$(ls $W/out2/qubes-* | head -1); ls -l $B2; tar -i -tf $B2 | grep private.img
patched $B2 $W/p-multi
mkdir -p $W/mnt2 && mount -o loop,ro $W/p-multi/$(cd $W/p-multi && ls -d vm*)/private.img $W/mnt2 && sha256sum $W/mnt2/home/user/big.bin; umount $W/mnt2

echo '[[SCRIPT-END L7b-backup-fix]]'
