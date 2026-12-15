"""Internal diagnostic only. Run with the selected source archive on PYTHONPATH."""

from io import BytesIO
from unittest.mock import patch

from qubesagent.test_firewall import FirewallWorker


worker = FirewallWorker()
rules = [
    {"proto": "tcp", "dstports": "2000-20000", "action": "drop"},
    {"proto": "tcp", "dstports": "1024-65535", "action": "accept"},
    {"action": "drop"},
]
for port in (18080, 443, 30000):
    with patch("subprocess.Popen") as listing:
        listing().__enter__().stdout = BytesIO(
            f"tcp      6 30 ESTABLISHED src=192.0.2.1 dst=192.0.2.2 sport=34567 "
            f"dport={port} src=192.0.2.2 dst=192.0.2.1 sport={port} "
            "dport=34567 [ASSURED] mark=0 use=1\n".encode()
        )
        (connection,) = worker.conntrack_get_connections(4, "192.0.2.1")
    print(port, "fields", len(connection), "blocked", worker.is_blocked(rules, connection, {}))
