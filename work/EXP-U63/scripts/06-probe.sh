echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
qvm-run -p --no-autostart -u root sys-whonix 'ls -la /run/qubes-rpc/ 2>&1; echo; echo "## sdwdate-gui.ConnectCheck"; cat /etc/qubes-rpc/sdwdate-gui.ConnectCheck; echo; ls -la /etc/qubes/rpc-config/ 2>&1 | head' 2>&1 | head -80
