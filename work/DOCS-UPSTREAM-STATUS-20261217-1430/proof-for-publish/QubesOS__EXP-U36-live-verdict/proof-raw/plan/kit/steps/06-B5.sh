. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "06-5: a relative file:// path, then cleanup of item 06"
R=e2e-u36v-logvm
S1=e2e-u36v-snd1
S2=e2e-u36v-snd2
run qvm-features $R vm-config.log-backend file://relative.log
g $S1 user "printf 'relative path test line\n' | timeout 30 qrexec-client-vm $R qubes.Log; echo guest_rc=\$?"
g $R root 'ls -la /home/user/relative.log /relative.log 2>&1; tail -3 /home/user/relative.log 2>/dev/null; find / -xdev -name relative.log 2>/dev/null | head'
echo "== 06-6: cleanup"
run rm -f /etc/qubes/policy.d/29-e2e-u36v.policy
python3 $H/pol.py $S1 $R qubes.Log
for q in $S1 $S2 $R; do
    down $q
done
run qvm-remove -f $S1 $S2 $R
echo "# END 06-B5"
