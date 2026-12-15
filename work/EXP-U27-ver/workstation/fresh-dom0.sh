
echo "== $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "--- qvm-pci attached"; qvm-device pci list 2>/dev/null | awk 'NF>2' | head -20
echo "--- enabled repos in /etc/yum.repos.d/qubes-dom0.repo"; grep -E "^\[|^enabled" /etc/yum.repos.d/qubes-dom0.repo | paste - - | head -12
echo "--- check-only (current)"; timeout 500 qubes-dom0-update --check-only 2>&1 | tail -15; echo "rc=$?"
echo "--- check-only (+security-testing)"; timeout 500 qubes-dom0-update --check-only --enablerepo=qubes-dom0-security-testing 2>&1 | tail -15; echo "rc=$?"
