. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
hdr "cleanup: every e2e-u36v qube, disposables made from them, the test policy file"
for d in $(dispvms | awk -F'|' '$4 ~ /^e2e-u36v-/ {print $1}'); do
    run qvm-kill $d
    run qvm-remove -f $d
done
for pass in 1 2 3; do
    for q in $(qvm-ls --raw-list | grep '^e2e-u36v-'); do
        if [ "$(qvm-ls --raw-data --fields STATE $q)" != Halted ]; then
            qvm-kill $q > /dev/null 2>&1
        fi
        qvm-remove -f $q > /dev/null 2>&1 && echo "removed $q (pass $pass)"
    done
done
echo "e2e-u36v qubes left: $(qvm-ls --raw-list | grep '^e2e-u36v-' | tr '\n' ' ')"
rm -f /etc/qubes/policy.d/29-e2e-u36v.policy
ls /etc/qubes/policy.d/ | grep -i u36v || echo "no e2e-u36v policy file"
python3 $H/xmlcheck.py
echo "--- rpm -V at the end (compare with the baseline in V.log)"
rpm -V qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-core-qrexec-dom0
echo "(rpm -V rc=$?)"
systemctl is-active qubesd
quiet_check
echo "# END cleanup"
