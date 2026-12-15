set -u
echo "== $(date -u +%FT%TZ) arm: $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
sha256sum /usr/lib/python3.13/site-packages/qubes/api/admin.py
echo "test-app is $(qvm-ls --raw-data --fields state test-app): template=$(qvm-prefs test-app template) active_template=$(qvm-prefs test-app active_template)"
echo "fedora-44-xfce: test-public=$(qvm-features fedora-44-xfce test-public) test-secret=$(qvm-features fedora-44-xfce test-secret)"
echo "debian-13-xfce: test-public=$(qvm-features debian-13-xfce test-public) test-secret=$(qvm-features debian-13-xfce test-secret)"
t0=$(date '+%Y-%m-%d %H:%M:%S')
echo "--- in test-mgmt: qrexec-client-vm test-app <method>+<argument>   (NUL bytes of the answer shown as |)"
for m in admin.vm.feature.CheckWithTemplate admin.vm.feature.CheckWithTemplateAndAdminVM; do
  for a in test-public test-public+deferred test-secret test-secret+deferred test-secret+x test-secret+ test-secret+deferred+x test-missing test-missing+deferred test-missing+x; do
    printf '%s+%s\n    -> %s\n' "$m" "$a" "$(qvm-run --pass-io --no-gui test-mgmt "/home/user/call.sh test-app $m+$a" </dev/null 2>&1)"
  done
done
echo "--- qubesd journal: failed calls since $t0"
journalctl -u qubesd --since "$t0" --no-pager -o cat | grep -E 'failed call' | cut -c1-260
echo "--- must keep working"
echo "dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public -> $(qubesd-query -e --fail dom0 admin.vm.feature.CheckWithTemplate test-app test-public | tr '\000' '|')"
echo "dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public+deferred -> $(qubesd-query -e --fail dom0 admin.vm.feature.CheckWithTemplate test-app test-public+deferred | tr '\000' '|')"
echo "dom0: qvm-features fedora-44-xfce test-secret -> $(qvm-features fedora-44-xfce test-secret)"
echo "dom0: qvm-ls -> $(qvm-ls --raw-data --fields name,state test-mgmt test-app | tr '\n' ' ')"
qvm-shutdown --wait --timeout 120 test-mgmt; echo "qvm-shutdown --wait test-mgmt: rc=$? state=$(qvm-ls --raw-data --fields state test-mgmt)"
qvm-start test-mgmt; echo "qvm-start test-mgmt: rc=$? state=$(qvm-ls --raw-data --fields state test-mgmt)"
echo "qvm-run in test-mgmt -> $(qvm-run --pass-io --no-gui test-mgmt 'echo ran-as-$(whoami)' </dev/null 2>&1)"
echo "qubesd journal, 'unhandled exception' lines since $t0: $(journalctl -u qubesd --since "$t0" --no-pager -o cat | grep -ci 'unhandled exception')"
