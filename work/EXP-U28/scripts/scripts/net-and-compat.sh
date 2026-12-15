set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

cat /etc/qubes/policy.d/35-compat.policy; echo ----; ls /etc/qubes/policy.d/include /etc/qubes-rpc/policy/include; echo ----
cat /etc/qubes/policy.d/50-config-input.policy; echo ----; cat /etc/qubes/policy.d/10-lab-updates.policy; echo ----
timeout 90 qvm-run -p sys-net 'cat /proc/sys/kernel/random/boot_id; ip -4 -br a; curl -sS -m 20 -o /dev/null -w "sys-net https %{http_code}\n" https://www.qubes-os.org' 2>&1
timeout 90 qvm-run -p sys-firewall 'curl -sS -m 20 -o /dev/null -w "sys-firewall https %{http_code}\n" https://www.qubes-os.org' 2>&1
rpm -ql qubes-core-qrexec | grep -E 'bin/|policy/(parser|utils|tools)' | head -30

