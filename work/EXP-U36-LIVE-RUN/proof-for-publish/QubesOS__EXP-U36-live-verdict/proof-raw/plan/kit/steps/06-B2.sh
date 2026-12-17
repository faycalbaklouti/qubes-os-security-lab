. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-2: file back end on a full filesystem"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
M=/mnt/e2e-u36v-full
g $R root "mkdir -p $M && mount -t tmpfs -o size=64k,mode=1777 tmpfs $M && df -B1 $M | tail -1"
g $R user "touch $M/e2e-u36v.log; dd if=/dev/zero of=$M/fill bs=4k 2>&1 | tail -1; df -B1 $M | tail -1; ls -la $M"
run qvm-features $R vm-config.log-backend file://$M/e2e-u36v.log
g $R root 'date +%s > /tmp/t62; cat /tmp/t62'
g $S1 user "printf 'full fs line 1 from snd1\nfull fs line 2 from snd1\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $S2 user "printf 'full fs line 1 from snd2\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $R root "ls -la $M/e2e-u36v.log; cat $M/e2e-u36v.log; journalctl --no-pager -o short-iso --since @\$(cat /tmp/t62) | grep -E 'qubes.Log|full fs line' | tail -10"
echo "== 06-2b: control after freeing space"
g $R user "rm -f $M/fill; df -B1 $M | tail -1"
g $S1 user "printf 'line after freeing space\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $R root "ls -la $M/e2e-u36v.log; cat $M/e2e-u36v.log"
g $R root "umount $M"
echo "# END 06-B2"
