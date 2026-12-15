#!/bin/bash
# r44-audit bring-up checks on the R4.4 development lab (run as root in dom0): versions, services, system qubes,
# qrexec, network from an AppVM, a disposable, and whether newer packages exist in rdevel/current-testing.
L=/root/completion-20261212/r44-audit
exec > >(tee $L/bringup.log) 2>&1
ok() { printf '%-58s %s\n' "$1" "$2"; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "environment: private nested lab r44 on lab host (QEMU/KVM, emulated VT-d), KSM on at L0; installed from Qubes-devel.202612061907 ISO"
cat /etc/qubes-release
echo "### versions"
xl info | grep -E '^(xen_major|xen_minor|xen_extra|xen_commandline|nr_cpus|total_memory|free_memory)'
echo "dom0 kernel: $(uname -r)"
rpm -q qubes-release xen-hypervisor xen-runtime kernel qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 \
  qubes-gui-daemon qubes-audio-daemon python3-qubesadmin qubes-core-admin-client qubes-usb-proxy-dom0 qubes-db-dom0 \
  qubes-desktop-linux-manager kernel-qubes-vm xfwm4 lightdm
echo "default VM kernel: $(qubes-prefs default_kernel)"
echo "### services"
for u in qubesd qubes-qmemman qubes-db-dom0 qubes-meminfo-writer-dom0 lightdm sshd lab-virtio-sshd; do ok "systemctl is-active $u" "$(systemctl is-active $u 2>&1)"; done
echo "### templates and qubes"
qvm-ls --raw-data --fields name,class,state,template,netvm,virt_mode | column -t -s'|'
for t in fedora-44-xfce debian-13-xfce; do ok "template $t agent" "$(qvm-features $t os-version 2>/dev/null) $(qvm-features $t qrexec 2>/dev/null)"; done
echo "### system qubes"
for q in sys-net sys-firewall sys-usb; do
  qvm-check -q --running $q || { t0=$(date +%s); qvm-start $q 2>&1 | tail -1; echo "  started $q in $(( $(date +%s)-t0 ))s"; }
  ok "$q running" "$(qvm-check --running $q 2>&1)"
done
qvm-pci ls 2>/dev/null | grep -E 'attached|required' | sed 's/^/  /'
echo "### qrexec"
for q in sys-net sys-firewall sys-usb; do ok "qvm-run $q" "$(timeout 120 qvm-run -p $q 'echo qrexec-ok $(uname -r)' 2>&1 | tail -1)"; done
echo "### network from an AppVM (untrusted -> sys-firewall -> sys-net)"
t0=$(date +%s); qvm-start --skip-if-running untrusted 2>&1 | tail -1; echo "  untrusted started in $(( $(date +%s)-t0 ))s"
for i in 1 2 3; do timeout 60 qvm-run -p untrusted 'curl -sS -o /dev/null -w "HTTPS %{http_code} %{time_total}s\n" https://yum.qubes-os.org/rdevel/current-testing/host/fc41/repodata/repomd.xml' 2>&1 | tail -1; done
echo "### disposable"
qubes-prefs default_dispvm; qvm-ls --raw-data --fields name,state,template | grep -E '^disp' | sed 's/^/  preloaded: /'
t0=$(date +%s); timeout 600 qvm-run -p --dispvm=default-dvm 'echo "running in $(hostname) kernel $(uname -r)"' 2>&1 | tail -2; echo "  qvm-run --dispvm=default-dvm took $(( $(date +%s)-t0 ))s, exit ${PIPESTATUS[0]}"
echo "### package freshness (dom0, rdevel/current-testing)"
timeout 900 qubes-dom0-update --enablerepo=qubes-dom0-current-testing --check-only 2>&1 | tail -5; echo "  check-only exit ${PIPESTATUS[0]}"
qvm-shutdown --wait untrusted >/dev/null 2>&1
echo "BRINGUP_DONE $(date -u +%FT%TZ)"
