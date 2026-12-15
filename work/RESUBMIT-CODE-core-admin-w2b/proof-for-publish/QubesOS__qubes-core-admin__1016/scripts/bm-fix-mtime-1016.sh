set -u
D=/root/e2e/test; LANE=<lane>; F=/etc/qubes-rpc/qubes.GetDate
exec 9>/root/e2e/LOCK
flock 9
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id): lock held"
cmp $D/qubes.GetDate.stock $F && echo "content: same as the backup of the stock file"
stat -c 'mtime now: %y' $F; stat -c 'mtime of the stock backup: %y' $D/qubes.GetDate.stock
touch -r $D/qubes.GetDate.stock $F
stat -c 'mtime after touch: %y' $F
rpm -V qubes-core-dom0 > $D/rpmV.after2 2>&1
if cmp -s $D/rpmV.before $D/rpmV.after2; then echo "rpm -V qubes-core-dom0: same output as before the test ($(wc -l < $D/rpmV.after2) lines)"; else echo "rpm -V STILL DIFFERENT:"; diff $D/rpmV.before $D/rpmV.after2; fi
sha256sum $F
echo "$(date -u +%FT%TZ) $LANE FIX restored the original mtime of /etc/qubes-rpc/qubes.GetDate (content was already stock); rpm -V output now same as before" >> /root/e2e/SWAP.log
tail -n 3 /root/e2e/SWAP.log
rm -f $D/qubes.GetDate.stock $D/rpmV.after $D/rpmV.after2 $D/rpmV.before; rmdir $D 2>/dev/null; echo "lane dir on the host: $(ls -d $D 2>/dev/null || echo removed)"
echo "== $(date -u +%FT%TZ) lock released"
