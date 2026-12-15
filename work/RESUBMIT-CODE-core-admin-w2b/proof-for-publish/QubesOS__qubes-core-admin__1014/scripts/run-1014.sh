set -u
echo "== $(date -u +%FT%TZ) arm: $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
(cd /usr/lib/python3.13/site-packages/qubes && sha256sum ext/gui.py ext/audio.py)
t0=$(date '+%Y-%m-%d %H:%M:%S')
tags() { qvm-tags "$1" | grep -E '^(guivm|audiovm)-' | sort | tr '\n' ' '; }
show() { echo "    $1: guivm=[$(qvm-prefs "$1" guivm)] audiovm=[$(qvm-prefs "$1" audiovm)] tags: $(tags "$1")"; }
ask() {
  for try in 1 2 3 4 5 6 7 8 9 10 11 12; do
    out=$(qvm-run --pass-io --no-gui test-gui "/home/user/call.sh $1 admin.vm.List" </dev/null 2>&1 | tr '\n' ' ')
    case "$out" in *"connection timeout"*) sleep 8;; *) break;; esac
  done
  echo "    in test-gui: qrexec-client-vm $1 admin.vm.List -> $out(try $try)"
}
both() {
  d=$(qubesd-query -e --fail dom0 admin.vm.CreateDisposable test-dvm | tr -d '\000' | cut -c2-)
  echo "  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):"; show "$d"
  [ "${1:-}" = policy ] && ask "$d"
  qvm-remove -f "$d"
  qvm-create --class DispVM --template test-dvm --label red test-named
  echo "  named disposable (qvm-create --class DispVM --template test-dvm):"; show test-named
  [ "${1:-}" = policy ] && ask test-named
  qvm-remove -f test-named
}
echo "system defaults: default_guivm=$(qubes-prefs default_guivm) default_audiovm=$(qubes-prefs default_audiovm)"
echo "--- case 1: the system default guivm and audiovm are dom0; test-dvm uses test-gui for both"
qvm-prefs test-dvm guivm test-gui; qvm-prefs test-dvm audiovm test-gui; show test-dvm; both
echo "--- case 2: the system default guivm and audiovm are dom0; test-dvm has none"
qvm-prefs test-dvm guivm ''; qvm-prefs test-dvm audiovm ''; show test-dvm; both
qvm-prefs --default test-dvm audiovm
echo "--- case 3: the system default guivm is test-gui; test-dvm is set to dom0"
qubes-prefs default_guivm test-gui; qvm-prefs test-dvm guivm dom0
echo "system defaults: default_guivm=$(qubes-prefs default_guivm) default_audiovm=$(qubes-prefs default_audiovm)"
show test-dvm; both policy
echo "--- case 4: the system default guivm is test-gui; test-dvm has no guivm"
qvm-prefs test-dvm guivm ''; show test-dvm; both policy
echo "--- must keep working"
echo "  a) test-dvm on the system default guivm (test-gui): its disposables belong to test-gui"
qvm-prefs --default test-dvm guivm; show test-dvm; both policy
qubes-prefs default_guivm dom0
echo "  b) the system default guivm back on dom0, test-dvm on the defaults"
echo "system defaults: default_guivm=$(qubes-prefs default_guivm) default_audiovm=$(qubes-prefs default_audiovm)"
show test-dvm; both
echo "  c) qvm-run --dispvm=test-dvm -> $(timeout 400 qvm-run --pass-io --no-gui --dispvm=test-dvm 'echo ran-in-$(qubesdb-read /name)' </dev/null 2>&1 | tail -n 1)"
echo "  disposables left: [$(qvm-ls --raw-list | grep -E '^(disp[0-9]+|test-named)$' | tr '\n' ' ')]"
echo "qubesd journal, 'unhandled exception' lines since $t0: $(journalctl -u qubesd --since "$t0" --no-pager -o cat | grep -ci 'unhandled exception')"
