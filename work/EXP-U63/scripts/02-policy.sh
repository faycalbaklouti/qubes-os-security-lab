echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
ls -la /etc/qubes/policy.d/
echo '--- GetDate / OpenURL / OpenInVM / whonix / sdwdate / anon-vm lines'
grep -n -E 'GetDate|OpenURL|OpenInVM|whonix|sdwdate|anon-vm|anon-gateway' /etc/qubes/policy.d/*.policy
rpm -qf /etc/qubes/policy.d/90-default.policy /etc/qubes/policy.d/80-whonix.policy 2>&1
