import sys
import types
import logging
from io import BytesIO
from unittest.mock import patch, Mock

qubesdb_stub = types.ModuleType("qubesdb")
class QubesDBError(Exception):
    pass
class FakeQubesDB:
    QDB_MAX_PATH = 64
    QDB_MAX_DATA = 3072
    def __init__(self):
        self.entries = {}
    def read(self, key):
        return self.entries.get(key)
    def rm(self, path):
        if path.endswith('/'):
            for k in list(self.entries):
                if k.startswith(path):
                    del self.entries[k]
        else:
            self.entries.pop(path, None)
    def write(self, path, val):
        # Exact limits from qubes-core-qubesdb/daemon/db-cmds.c:43,126
        if len(path.encode()) >= self.QDB_MAX_PATH:
            raise QubesDBError(0, "Error")
        val_bytes = val.encode() if isinstance(val, str) else val
        if len(val_bytes) >= self.QDB_MAX_DATA:
            raise QubesDBError(0, "Error")
        self.entries[path] = val_bytes
    def multiread(self, prefix):
        return {k: v for k, v in self.entries.items() if k.startswith(prefix)}
    def list(self, prefix):
        return [k for k in self.entries if k.startswith(prefix)]
qubesdb_stub.QubesDB = FakeQubesDB
qubesdb_stub.Error = QubesDBError
sys.modules["qubesdb"] = qubesdb_stub

sys.path.insert(0, "/srv/qubes-lab/runs/2026-12-01-deep-hunt/upstream-src/qubes-core-agent-linux")
import qubesagent.firewall as fw

class TestNftWorker(fw.NftablesWorker):
    def __init__(self):
        self.qdb = FakeQubesDB()
        self.log = logging.getLogger("test")
        self.chains = {4: set(), 6: set()}
        self.loaded = []
    def run_nft(self, nft_input):
        self.loaded.append(nft_input)
    @staticmethod
    def dns_addresses(family=None):
        return ["10.139.1.1", "10.139.1.2"] if family == 4 else ["2001::1"]

w = TestNftWorker()

print("=== TEST A: is_blocked() lexicographical port-range bug ===")
rules_blocklist = [
    {"action": "drop", "proto": "tcp", "dstports": "80-443"},
    {"action": "accept"},
]
for port in ("80", "100", "443"):
    res = w.is_blocked(rules_blocklist, ("tcp", "93.184.216.34", port), {})
    print(f"  blocklist drop 80-443 + accept | port={port} -> is_blocked={res} (EXPECTED True)")
    assert res is False, "Expected bug to manifest"

rules_allow_high = [
    {"action": "accept", "proto": "tcp", "dstports": "1024-65535"},
    {"action": "drop"},
]
for port in ("22", "53", "443", "587"):
    res = w.is_blocked(rules_allow_high, ("tcp", "93.184.216.34", port), {})
    print(f"  allowlist accept 1024-65535 + drop | port={port} -> is_blocked={res} (EXPECTED True)")
    assert res is False, "Expected bug to manifest"

rules_allow_22_443 = [
    {"action": "accept", "proto": "tcp", "dstports": "22-443"},
    {"action": "drop"},
]
for port in ("2222", "3389", "31337"):
    res = w.is_blocked(rules_allow_22_443, ("tcp", "93.184.216.34", port), {})
    print(f"  allowlist accept 22-443 + drop | port={port} -> is_blocked={res} (EXPECTED True)")
    assert res is False, "Expected bug to manifest"

print("=== TEST B: conntrack_get_connections() ignores ICMP and generic IP protocols ===")
ct_out = (
    b"icmp     1 28 src=10.137.0.10 dst=1.1.1.1 type=8 code=0 id=1234 src=1.1.1.1 dst=10.138.38.122 type=0 code=0 id=1234 mark=0 use=1\n"
    b"unknown  47 598 src=10.137.0.10 dst=203.0.113.10 src=203.0.113.10 dst=10.138.38.122 [ASSURED] mark=0 use=1\n"
    b"tcp      6 431999 ESTABLISHED src=10.137.0.10 dst=93.184.216.34 sport=50000 dport=443 src=93.184.216.34 dst=10.138.38.122 sport=443 dport=50000 [ASSURED] mark=0 use=1\n"
)
with patch("subprocess.Popen") as mock_popen:
    mock_popen.return_value.__enter__.return_value.stdout = BytesIO(ct_out)
    conns = w.conntrack_get_connections(4, "10.137.0.10")
print(f"  conntrack_get_connections returned: {conns}")
assert conns == {("tcp", "93.184.216.34", "443")}, "Expected icmp and unknown/47 to be skipped"

print("=== TEST C: update_dns_info() crashes handle_addr on >=3072B DNS value or 64B path, skipping conntrack_drop ===")
w.qdb.entries["/qubes-firewall/10.137.0.10/policy"] = b"drop"
w.qdb.entries["/qubes-firewall/10.137.0.10/0000"] = b"action=accept dsthost=many.example.com"
fake_addrinfo = [(2, 1, 6, "", (f"198.51.100.{i}", 0)) for i in range(1, 161)]
w.conntrack_get_connections = Mock(return_value={("tcp", "1.1.1.1", "443")})
w.conntrack_drop = Mock()
with patch.object(w, "resolve_dns", return_value=fake_addrinfo):
    try:
        w.handle_addr("10.137.0.10")
        print("  ERROR: expected crash!")
        sys.exit(1)
    except QubesDBError as e:
        print(f"  160 A records -> UNCAUGHT QubesDBError: {e}, conntrack_drop called={w.conntrack_drop.called}")
        assert not w.conntrack_drop.called

host47 = "a" * 35 + ".example.com"
assert len(f"/dns/10.137.0.10/{host47}") == 64
w.qdb.entries["/qubes-firewall/10.137.0.10/0000"] = f"action=accept dsthost={host47}".encode()
with patch.object(w, "resolve_dns", return_value=[(2, 1, 6, "", ("198.51.100.1", 0))]):
    try:
        w.handle_addr("10.137.0.10")
        print("  ERROR: expected crash!")
        sys.exit(1)
    except QubesDBError as e:
        print(f"  64-byte path -> UNCAUGHT QubesDBError: {e}, conntrack_drop called={w.conntrack_drop.called}")
        assert not w.conntrack_drop.called

print("=== TEST D: prepare_rules() emits ip6 nexthdr instead of meta l4proto ===")
nft_str, _ = w.prepare_rules("qbs-fd09--1", [
    {"action": "drop", "proto": "tcp", "dstports": "443-443"},
    {"action": "accept"},
], 6)
print(nft_str)
assert "ip6 nexthdr tcp" in nft_str
print("ALL UNIT TESTS CONFIRMED!")
