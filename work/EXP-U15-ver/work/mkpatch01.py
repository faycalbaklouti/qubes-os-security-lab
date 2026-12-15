#!/usr/bin/env python3
# Rewrite firewall_lockdown() in enable-firewall so the lockdown ruleset is loaded in one nft transaction.
import sys
p = sys.argv[1]
s = open(p).read()
start = s.index("firewall_lockdown() {\n")
end = s.index("\n}\n", start) + 3
old = s[start:end]
assert old.count("${nftables_cmd}") == 9, old
new = """firewall_lockdown() {
  ## Load everything as one nftables transaction. With one nft call per step,
  ## nothing is filtered between deleting the old 'inet filter' table and
  ## adding the new chains.
  ${nftables_cmd} --file - <<'EOF'
## Flush old rules.
add table inet nat
add table inet filter

delete table inet nat
delete table inet filter

add table inet nat
add table inet filter

## Set secure defaults.
add chain inet filter input { type filter hook input priority 0; policy drop; }
add chain inet filter forward { type filter hook forward priority 0; policy drop; }
add chain inet filter output { type filter hook output priority 0; policy drop; }
EOF
}
"""
open(p, "w").write(s[:start] + new + s[end:])
