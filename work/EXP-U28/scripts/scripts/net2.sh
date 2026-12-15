set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
timeout 90 qvm-run -p sys-firewall 'curl -sS -m 20 -o /dev/null -w "sys-firewall https %{http_code}\n" https://www.qubes-os.org' 2>&1
rpm -ql qubes-core-qrexec qubes-core-qrexec-dom0 | grep -E 'bin/' | head -30
python3 -c "import qrexec, os; print(os.path.dirname(qrexec.__file__))"
ls /usr/lib/python3*/site-packages/qrexec/ /usr/lib/python3*/site-packages/qrexec/policy/ 2>/dev/null | head -40

