#!/bin/bash
# Finding 02 check: tags of a disposable whose dvm template is assigned to dom0's GUI/audio.
# Run as root in the lab u23 dom0 (private nested Qubes OS 4.3.2 lab; KSM on at L0).
set -u
D=/root/admin-api-audit
F=$D/f02; mkdir -p $F
exec > >(tee -a $F/check-stock.log) 2>&1
echo "=== f02 check start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
rpm -q qubes-core-dom0
echo "--- the disposable template (outside sys-gui's and sys-audio's scope):"
qvm-prefs other-dvm | grep -E '^(guivm|audiovm|template_for_dispvms) '
echo "tags: $(qvm-tags other-dvm list | tr '\n' ' ')"
echo "global: default_guivm=$(qubes-prefs default_guivm) default_audiovm=$(qubes-prefs default_audiovm)"
qvm-check -q other-disp 2>/dev/null && qvm-remove -f other-disp
echo "+ qvm-create -C DispVM -t other-dvm -l red other-disp"
qvm-create -C DispVM -t other-dvm -l red other-disp
echo "--- the named disposable right after creation:"
qvm-prefs other-disp | grep -E '^(guivm|audiovm) '
echo "tags: $(qvm-tags other-disp list | tr '\n' ' ')"
echo "--- after a qubesd restart (domain-load):"
systemctl restart qubesd; for i in $(seq 30); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 2; done
echo "tags: $(qvm-tags other-disp list | tr '\n' ' ')"
echo "--- what sys-gui (formula 'ro' policy) and sys-audio may do to it, through qrexec-client-vm:"
for src in sys-gui sys-audio; do
  for call in "admin.vm.property.Get+guivm" "admin.vm.tag.List" "admin.vm.volume.List" "admin.vm.CurrentState" "admin.vm.property.Get+audiovm"; do
    out=$(qvm-run -p $src "qrexec-client-vm other-disp $call </dev/null 2>&1 | tr '\0' ' ' | head -c 160" </dev/null)
    echo "$src $call -> $out"
  done
  echo "$src admin.vm.List(dom0) shows other-disp: $(qvm-run -p $src 'qrexec-client-vm dom0 admin.vm.List </dev/null | tr "\0" "\n" | grep -c other-disp' </dev/null)"
done
echo "--- control: vault (guivm dom0, not a disposable):"
qvm-run -p sys-gui "qrexec-client-vm vault admin.vm.tag.List </dev/null 2>&1 | head -c 100" </dev/null; echo
echo "=== f02 check end $(date -u +%FT%TZ)"
