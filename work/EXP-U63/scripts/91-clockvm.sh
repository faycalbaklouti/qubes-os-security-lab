echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
echo "clockvm: $(qubes-prefs clockvm)"; qvm-ls --raw-data --fields NAME,STATE "$(qubes-prefs clockvm)"
sed -n 30,40p /etc/qubes/policy.d/90-default.policy
ls -la /etc/qubes-rpc/qubes.GetDate; sha256sum /etc/qubes-rpc/qubes.GetDate
