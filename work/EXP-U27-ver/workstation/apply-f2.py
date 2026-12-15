#!/usr/bin/env python3
"""EXP-U27-ver: apply the reviewed finding-02 change to a qubes-core-agent-linux tree (run in the repo root)."""
p = "vm-systemd/network-proxy-setup.sh"
s = open(p).read()
anchor = 'if [ -n "${network}" ]; then\n\n'
assert s.count(anchor) == 1, "anchor in network-proxy-setup.sh"
check = '''    # qubes-firewall is ordered before this service. If it is enabled but
    # did not start, forwarding would let connected qubes bypass their
    # firewall rules, so leave it off; the unit retries until it is up.
    if qsvc qubes-firewall && \\
            ! systemctl -q is-active qubes-firewall.service; then
        echo "qubes-firewall is enabled but not running," \\
            "not enabling IP forwarding" >&2
        exit 1
    fi

'''
open(p, "w").write(s.replace(anchor, anchor + check, 1))
p = "vm-systemd/qubes-network.service"
s = open(p).read()
anchor = "ExecStop=/usr/lib/qubes/init/network-proxy-stop.sh\n"
assert s.count(anchor) == 1, "anchor in qubes-network.service"
open(p, "w").write(s.replace(anchor, anchor + "Restart=on-failure\nRestartSec=5s\n", 1))
print("applied")
