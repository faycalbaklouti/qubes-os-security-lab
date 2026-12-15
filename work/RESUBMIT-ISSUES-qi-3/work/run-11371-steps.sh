
set -u
r() { printf '$ %s\n' "$1"; eval "$1"; rc=$?; [ $rc -eq 0 ] || printf '[rc=%d]\n' $rc; }
cleanup() { for q in tags-disp tags-disp2 tags-dvm tags-gui; do qvm-check -q "$q" 2>/dev/null && qvm-remove -q -f "$q"; done; }
trap cleanup EXIT
for q in tags-disp tags-disp2 tags-dvm tags-gui; do if qvm-check -q "$q" 2>/dev/null; then echo "NAME IN USE: $q"; trap - EXIT; exit 9; fi; done
echo "# $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
r 'cat /etc/qubes-release'
r 'rpm -q qubes-core-dom0 qubes-core-admin-client'
r 'qubes-prefs default_guivm; qubes-prefs default_audiovm'
echo
echo "# Case 1: disposable template without a GUI or audio qube"
r 'qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True tags-dvm'
r "qvm-prefs tags-dvm guivm ''"
r "qvm-prefs tags-dvm audiovm ''"
r 'qvm-tags tags-dvm list'
r 'qvm-create --class DispVM --template tags-dvm --label red tags-disp'
r 'qvm-prefs tags-disp guivm'
r 'qvm-prefs tags-disp audiovm'
r 'qvm-tags tags-disp list'
echo
echo "# Case 2: disposable template whose GUI and audio qube is another qube"
r 'qvm-create --class AppVM --template fedora-44-xfce --label red tags-gui'
r 'qvm-prefs tags-dvm guivm tags-gui'
r 'qvm-prefs tags-dvm audiovm tags-gui'
r 'qvm-tags tags-dvm list'
r 'qvm-create --class DispVM --template tags-dvm --label red tags-disp2'
r 'qvm-prefs tags-disp2 guivm'
r 'qvm-prefs tags-disp2 audiovm'
r 'qvm-tags tags-disp2 list'
echo
echo "# Clean-up"
r 'qvm-remove -q -f tags-disp tags-disp2'
r 'qvm-remove -q -f tags-dvm'
r 'qvm-remove -q -f tags-gui'
trap - EXIT
r "qvm-ls --raw-list | grep -c '^tags-'"
echo "# $(date -u +%FT%TZ) end"
