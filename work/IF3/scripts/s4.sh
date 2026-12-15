set -u
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
P=/usr/lib/python3.13/site-packages/qrexec
ls $P/tools/ | grep -i polic
echo "## CLI editor"; cat $P/tools/qubes_policy_editor.py 2>/dev/null | sed -n 1,200p | grep -n "strip\|write\|read\|replace\|get(\|policy_get\|editor\|def " 
echo "## client.call"; grep -n "def call" -A30 $P/client.py | head -50
echo "## rpm owners"; rpm -qf /usr/bin/qubes-policy-editor /usr/bin/qubes-policy-editor-gui /usr/bin/qubes-policy 2>&1
