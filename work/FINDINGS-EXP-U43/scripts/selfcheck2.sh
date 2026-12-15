echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "date=$(date -u +%FT%TZ)"
echo "ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo '$ rpm -q qubes-core-dom0 qubes-core-admin-client qubes-desktop-linux-common'
rpm -q qubes-core-dom0 qubes-core-admin-client qubes-desktop-linux-common
echo '$ qvm-ls --tags qmcp-lead --fields NAME,NETVM'
qvm-ls --tags qmcp-lead --fields NAME,NETVM; echo "[exit code $?]"
echo '$ qvm-ls --tags ai-managed --fields NAME,NETVM'
qvm-ls --tags ai-managed --fields NAME,NETVM; echo "[exit code $?]"
echo '$ qvm-ls --tags created-by-dom0 --fields NAME,NETVM | head -3'
qvm-ls --tags created-by-dom0 --fields NAME,NETVM | head -3
echo '$ qvm-ls --raw-list --tags ai-managed'
qvm-ls --raw-list --tags ai-managed; echo "[exit code $?]"
echo '$ for q in $(qvm-ls --raw-list --tags ai-managed); do for f in menu-items default-menu-items; do printf "%s %s: %s\n" "$q" "$f" "$(qvm-features "$q" "$f")"; done; done'
for q in $(qvm-ls --raw-list --tags ai-managed); do for f in menu-items default-menu-items; do printf '%s %s: %s\n' "$q" "$f" "$(qvm-features "$q" "$f")"; done; done; echo "[exit code $?]"
echo '$ the same loop over the qubes with the tag created-by-dom0, first four lines'
for q in $(qvm-ls --raw-list --tags created-by-dom0); do for f in menu-items default-menu-items; do printf '%s %s: %s\n' "$q" "$f" "$(qvm-features "$q" "$f")"; done; done | head -4
echo '$ qvm-prefs default-dvm netvm'
qvm-prefs default-dvm netvm; echo "[exit code $?]"
