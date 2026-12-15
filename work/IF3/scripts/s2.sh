set -u
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
F=/usr/lib/python3.13/site-packages/qrexec/policy/admin_client.py
grep -n "def call\|def policy_get\|def policy_replace\|strip\|split\|decode\|encode\|subprocess" $F
echo "## admin.py"
A=/usr/lib/python3.13/site-packages/qrexec/policy/admin.py
grep -n "def policy_get\|def policy_replace\|def _replace\|def _get\|strip\|split(\|write_text\|read_text\|def _validate\|token" $A | head -60
