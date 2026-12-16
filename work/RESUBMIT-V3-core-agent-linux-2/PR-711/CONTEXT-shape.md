# Context: QubesOS/qubes-core-agent-linux#711, shape round on the final tree

The artifact is the one commit d11c2dec (tree 326210b1f00e0d154cb0dccb7fa69bab8de226b1) on main 573c5c05 that would
replace the posted 672cdac4. It was written by Claude Fable 5.2 (lane RESUBMIT-CODE-core-agent-linux-w2b) and is
reused unchanged by this lane. Diff vs main: posted 3 files +263 -2; this 1 file +11 -1.

Owner: install_firewall_rules() in network/qubes-setup-dnat-to-ns, the only writer of the dnat-dns chain. It runs nft
with subprocess.check_call() instead of os.execvp(), then deletes the UDP and TCP port 53 conntrack entries for each
Qubes DNS address, output discarded and status ignored as conntrack_drop() in qubesagent/firewall.py does since
d8fb3534 (QubesOS/qubes-issues#9760). The deletion comes after the load so a new query can't recreate the old mapping.
C3.7: 'conntrack -D' call sites in Python 1 on base (conntrack_drop, by source address), 2 on head (by destination and
port). conntrack is required by all three packagings. Callers (qubes-nmhook, setup-ip, network-proxy-setup.sh, the
dhclient hook) keep exit 0, 100 (unchanged rules, before nft runs) and non-zero.

Checks on this tree in this lane: ./run-tests 35 OK, CI's shellcheck line clean (113 files); style-check --kind shape 0
failures, 0 warnings, 12 changed non-test lines. Live (lane w2b, same tree): bare-metal Qubes OS 4.3.2, RPMs and a .deb
from v4.3.48 plus this commit and a control build; the client's open UDP socket moves to the new DNS server, released
and control keep the old one; NetworkManager trigger with SELinux enforcing; Debian 13 net qube.
Earlier council: RCALW2B-711 rounds 1-4 (plan, patch x2, shape); this item's round 1 (plan) chose this code.
