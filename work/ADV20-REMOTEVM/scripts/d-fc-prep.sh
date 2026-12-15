qvm-run -q -p --no-gui a20-work 'echo "ADV20 note written in a20-work $(date -u +%FT%TZ)" > /home/user/adv20-note.txt; cat /home/user/adv20-note.txt; ls -la /usr/bin/qvm-copy-to-vm /usr/bin/qvm-copy' < /dev/null
for q in a20-vault a20-drop; do qvm-run -q -p --no-gui $q 'rm -rf /home/user/QubesIncoming; echo cleared in $(hostname)' < /dev/null; done
grep -n 'qubes.Filecopy' /etc/qubes/policy.d/*.policy
