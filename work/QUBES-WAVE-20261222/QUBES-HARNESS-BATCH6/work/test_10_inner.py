import os
import socket
import subprocess
import sys
import types
import unittest.mock

qdb_mod = types.ModuleType("qubesdb")
class RealSpecQubesDBError(Exception):
    pass

class RealSpecQubesDB:
    def __init__(self, *a, **kw):
        self.entries = {}
    def read(self, k):
        return self.entries.get(k)
    def write(self, path, val):
        raw_p = path.encode() if isinstance(path, str) else bytes(path)
        raw_v = val.encode() if isinstance(val, str) else bytes(val)
        if len(raw_p) >= 64 or len(raw_v) >= 3072:
            raise RealSpecQubesDBError(0, "Error")
        self.entries[path] = raw_v
    def rm(self, path):
        if path.endswith("/"):
            for k in [x for x in list(self.entries) if x.startswith(path)]:
                del self.entries[k]
        else:
            self.entries.pop(path, None)
    def multiread(self, prefix):
        return {k: v for k, v in self.entries.items() if k.startswith(prefix)}
    def list(self, prefix):
        return [k for k in self.entries if k.startswith(prefix)]
    def watch(self, path):
        pass

qdb_mod.Error = RealSpecQubesDBError
qdb_mod.QubesDB = RealSpecQubesDB
sys.modules["qubesdb"] = qdb_mod

import qubesagent.firewall as fw_mod

def ct_list(src):
    r = subprocess.run(["conntrack", "-L", "--family", "ipv4", "--src", src],
                       capture_output=True, text=True)
    return [l.strip() for l in r.stdout.splitlines() if l.strip()]

def ct_flush():
    subprocess.run(["conntrack", "-F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def main():
    rel = sys.argv[1]
    subprocess.check_call(["ip", "link", "set", "lo", "up"])

    worker = fw_mod.NftablesWorker()
    worker.qdb = RealSpecQubesDB()
    worker.init()

    ct_flush()
    src1 = "10.137.0.10"
    subprocess.check_call([
        "conntrack", "-I", "-s", src1, "-d", "203.0.113.99",
        "-p", "tcp", "--sport", "40001", "--dport", "443",
        "--state", "ESTABLISHED", "--timeout", "120",
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    big_rrset = [(socket.AF_INET, socket.SOCK_STREAM, 6, "", (f"198.51.100.{i}", 0)) for i in range(1, 196)]
    rules_big = [{"action": "accept", "dsthost": "big.example.test"}, {"action": "drop"}]
    big_exc = None
    with unittest.mock.patch.object(worker, "resolve_dns", return_value=big_rrset), \
         unittest.mock.patch.object(worker, "dns_addresses", return_value=["10.139.1.1"]):
        try:
            worker.apply_rules(src1, rules_big)
        except Exception as exc:
            big_exc = f"{type(exc).__name__}{exc.args}"

    surviving_after_big = ct_list(src1)
    print(f"[{rel}] Q44-G-0159-02 (>=3072B RRset, 195 IPs): apply_rules_raised={big_exc} "
          f"blocked_443_conntrack_survived={any('dport=443' in l for l in surviving_after_big)}")

    host_47 = "h" * 43 + ".biz"
    path_64 = f"/dns/{src1}/{host_47}"
    host_48 = "h" * 44 + ".biz"
    path_65 = f"/dns/{src1}/{host_48}"
    small_rr = [(socket.AF_INET, socket.SOCK_STREAM, 6, "", ("198.51.100.1", 0))]
    exc_64 = None
    exc_65 = None
    with unittest.mock.patch.object(worker, "resolve_dns", return_value=small_rr), \
         unittest.mock.patch.object(worker, "dns_addresses", return_value=["10.139.1.1"]):
        try:
            worker.apply_rules(src1, [{"action": "accept", "dsthost": host_47}, {"action": "drop"}])
        except Exception as exc:
            exc_64 = f"{type(exc).__name__}{exc.args}"
        try:
            worker.apply_rules(src1, [{"action": "accept", "dsthost": host_48}, {"action": "drop"}])
        except Exception as exc:
            exc_65 = f"{type(exc).__name__}{exc.args}"
    print(f"[{rel}] Q44-G-0159-02 (path len off-by-one): len64={len(path_64)}_raised={exc_64} | len65={len(path_65)}_raised={exc_65}")

    ct_flush()
    src2 = "10.137.0.20"
    subprocess.check_call([
        "conntrack", "-I", "-s", src2, "-d", "203.0.113.10",
        "-p", "tcp", "--sport", "41001", "--dport", "18080",
        "--state", "ESTABLISHED", "--timeout", "120",
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.check_call([
        "conntrack", "-I", "-s", src2, "-d", "203.0.113.10",
        "-p", "icmp", "--icmp-type", "8", "--icmp-code", "0", "--icmp-id", "777",
        "--timeout", "120",
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.check_call([
        "conntrack", "-I", "-p", "tcp",
        "-s", src2, "-d", "10.139.1.1", "--sport", "41002", "--dport", "53",
        "--reply-src", "192.168.100.1", "--reply-dst", src2, "--reply-port-src", "53", "--reply-port-dst", "41002",
        "--state", "ESTABLISHED", "--timeout", "120",
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    tight_rules = [
        {"action": "drop", "proto": "tcp", "dstports": "2000-20000"},
        {"action": "drop", "proto": "icmp"},
        {"action": "drop", "dst4": "192.168.100.1/32"},
        {"action": "accept"},
    ]
    with unittest.mock.patch.object(worker, "dns_addresses", return_value=["192.168.100.1"]):
        worker.apply_rules(src2, tight_rules)

    rem = ct_list(src2)
    survived_18080 = any("dport=18080" in l for l in rem)
    survived_icmp = any(l.startswith("icmp") for l in rem)
    survived_post_dnat_dst4 = any("192.168.100.1" in l and "dport=53" in l for l in rem)

    with unittest.mock.patch.object(worker, "dns_addresses", return_value=["192.168.100.1"]):
        sctp_dns_blocked = worker.is_blocked(
            [{"action": "accept", "specialtarget": "dns"}, {"action": "drop"}],
            ("sctp", "192.168.100.1", "53"),
            {},
        )

    rr_iter = iter([
        [(socket.AF_INET, socket.SOCK_STREAM, 6, "", ("198.51.100.1", 0))],
        [(socket.AF_INET, socket.SOCK_STREAM, 6, "", ("198.51.100.2", 0))],
    ])
    dup_rules = [
        {"action": "drop", "dsthost": "rr.example.test", "proto": "tcp", "dstports": "80"},
        {"action": "accept", "dsthost": "rr.example.test", "proto": "tcp", "dstports": "443"},
        {"action": "accept"},
    ]
    with unittest.mock.patch.object(worker, "resolve_dns", side_effect=lambda h, f: next(rr_iter)), \
         unittest.mock.patch.object(worker, "dns_addresses", return_value=["192.168.100.1"]):
        nft_txt, ret_dns = worker.prepare_rules("qbs-10-137-0-20", dup_rules, 4)
        dup_dsthost_blocked = worker.is_blocked(dup_rules, ("tcp", "198.51.100.1", "80"), ret_dns)

    print(f"[{rel}] Q44-G-0159-03 kernel conntrack survivors: tcp_18080_in_2000_20000={survived_18080} "
          f"portless_icmp={survived_icmp} post_dnat_dst4_192_168_100_1={survived_post_dnat_dst4}")
    print(f"[{rel}] Q44-G-0159-03 logic checks: sctp_53_blocked_under_dns_only={sctp_dns_blocked} "
          f"dup_dsthost_first_rr_ip_blocked={dup_dsthost_blocked} (ret_dns={ret_dns})")

if __name__ == "__main__":
    main()
