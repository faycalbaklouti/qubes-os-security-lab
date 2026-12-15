#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/80-vmupdate.log 2>&1
echo "=== EXP-U51 80-vmupdate $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
SKIP=whonix-gateway-18,whonix-workstation-18
svc() { for q in sys-net sys-firewall sys-usb; do printf '%-13s state=%-8s root is_outdated=%s\n' $q "$(qvm-ls --raw-data -O state $q)" "$(qvm-volume info $q:root is_outdated 2>/dev/null)"; done; }
fake_update() {
  qvm-run -p --no-gui -u root fedora-44-xfce 'for p in tzdata less nano zlib-ng-compat; do if dnf -q -y downgrade $p >/dev/null 2>&1; then echo "downgraded $p to $(rpm -q $p)"; break; fi; done; dnf -q check-update | head -3' 2>&1
  qvm-shutdown --wait fedora-44-xfce
}
echo "### templates; service qubes (sys-net, disposable sys-firewall and sys-usb all come from fedora-44-xfce)"; qvm-ls --raw-data -O name,class,template | grep -E "TemplateVM|^sys-"; svc
echo "##### ARM 1: page as written: qubes-vm-update -T   (lab: Whonix templates skipped because sys-whonix is off)"
T0=$(date +%s); qubes-vm-update -T --skip $SKIP 2>&1 | tail -25; echo "rc=${PIPESTATUS[0]} after $(( $(date +%s) - T0 ))s"; svc
echo "##### ARM 2: patched page: qubes-vm-update -T --restart  (after a fresh pending update in fedora-44-xfce)"
fake_update
T0=$(date +%s); qubes-vm-update -T --restart --skip $SKIP 2>&1 | tail -25; echo "rc=${PIPESTATUS[0]} after $(( $(date +%s) - T0 ))s"; svc
echo "##### ARM 3: page as written again: qubes-vm-update -T"
fake_update
T0=$(date +%s); qubes-vm-update -T --skip $SKIP 2>&1 | tail -25; echo "rc=${PIPESTATUS[0]} after $(( $(date +%s) - T0 ))s"; svc
echo "### leave the lab with up-to-date service qubes"; for q in sys-firewall sys-usb sys-net; do qvm-shutdown --wait $q >/dev/null 2>&1; done; qvm-start sys-net sys-firewall sys-usb >/dev/null 2>&1; svc

echo "=== END 80-vmupdate $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/80-vmupdate.done
