import sys, os, subprocess, ipaddress

QDB_BUILD = "<lanes>/QUBES-HARNESS-BATCH8/work/build_qubesdb"

def run_tree_worker(rel):
    admin_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin"
    agent_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-agent-linux"
    sys.path.insert(0, admin_path)
    sys.path.insert(1, agent_path)
    sys.path.insert(2, QDB_BUILD)
    import qubes.firewall as qfw
    import qubesagent.firewall as afw

    cases = [
        "1.2.3.4/032",
        "192.168.1.0/024",
        "10.0.0.0/010",
        "10.0.0.0/08",
        "10.0.0.0/09",
        "10.0.0.0/000010",
        "2001:db8::1/064",
        "2001:db8::1/0128",
        "2001:db8::1/010",
        "1.2.3.4/32",
    ]

    class MemQdb:
        def __init__(self, entries):
            self._e = entries
        def read(self, k): return self._e.get(k)
        def list(self, prefix): return sorted(k for k in self._e if k.startswith(prefix))
        def multiread(self, prefix): return {k: v for k, v in self._e.items() if k.startswith(prefix)}
        def write(self, k, v): self._e[k] = v.encode() if isinstance(v, str) else v
        def rm(self, k): self._e.pop(k, None)

    for c in cases:
        r = qfw.Rule.from_api_string(f"action=accept dsthost={c}")
        fam = 6 if r.dsthost.type == "dst6" else 4
        ip_match = "ip6" if fam == 6 else "ip"
        addr = "fd00::5" if fam == 6 else "10.137.0.5"
        qdb_entries = {
            f"/qubes-firewall/{addr}/0000": r.rule.encode(),
            f"/qubes-firewall/{addr}/policy": b"drop",
        }
        w = afw.NftablesWorker.__new__(afw.NftablesWorker)
        w.qdb = MemQdb(qdb_entries)
        rules = w.read_rules(addr)
        nft_input, _ = w.prepare_rules("qbs-test", rules, fam)
        setup = (
            f"table {ip_match} qubes-firewall {{\n"
            "  set dns-addr { type " + ("ipv6_addr" if fam == 6 else "ipv4_addr") + "; }\n"
            "  chain forward {\n"
            "    type filter hook forward priority 0; policy accept;\n"
            "  }\n"
            "  chain qbs-test {\n"
            "  }\n"
            "}\n"
        )
        c_cmd = f"nft -f - <<'EOF'\n{setup}EOF\nnft -c -f -"
        c_res = subprocess.run(["unshare", "-Urn", "sh", "-c", c_cmd], input=nft_input, capture_output=True, text=True)
        l_cmd = f"nft -f - <<'EOF'\n{setup}EOF\nnft -f - && nft list chain {ip_match} qubes-firewall qbs-test"
        l_res = subprocess.run(["unshare", "-Urn", "sh", "-c", l_cmd], input=nft_input, capture_output=True, text=True)
        loaded_daddr = [l.strip() for l in l_res.stdout.splitlines() if "daddr" in l]
        try:
            net = ipaddress.ip_network(str(r.dsthost), strict=False)
            ip_res = f"OK({net})"
        except Exception as e:
            ip_res = f"ERR({type(e).__name__}: {e})"
        print(
            f"CASE {c:16s} | DstHost.prefixlen={r.dsthost.prefixlen:3d} rule={r.rule!r:38s} | "
            f"ip_network={ip_res:22s} | nft_c={c_res.returncode} loaded={loaded_daddr}"
        )
        if c_res.returncode != 0:
            first_err = [l for l in c_res.stderr.splitlines() if "Error:" in l]
            print(f"    nft_err: {first_err}")

    r_drop = qfw.Rule.from_api_string("action=drop dsthost=1.2.3.4/032")
    w = afw.NftablesWorker.__new__(afw.NftablesWorker)
    w.qdb = MemQdb({
        "/qubes-firewall/10.137.0.5/0000": r_drop.rule.encode(),
        "/qubes-firewall/10.137.0.5/policy": b"accept",
    })
    rules_drop = w.read_rules("10.137.0.5")
    b_exact = w.is_blocked(rules_drop, ("tcp", "1.2.3.4", "80"), {})
    b_neighbor = w.is_blocked(rules_drop, ("tcp", "1.2.3.5", "80"), {})
    nft_drop, _ = w.prepare_rules("qbs-test", rules_drop, 4)
    setup_drop = "table ip qubes-firewall {\n  set dns-addr { type ipv4_addr; }\n  chain qbs-test {\n  }\n}\n"
    l_drop = subprocess.run(
        ["unshare", "-Urn", "sh", "-c", f"nft -f - <<'EOF'\n{setup_drop}EOF\nnft -f - && nft list chain ip qubes-firewall qbs-test"],
        input=nft_drop, capture_output=True, text=True
    )
    print(f"DESYNC_DROP 1.2.3.4/032: is_blocked(1.2.3.4)={b_exact} is_blocked(1.2.3.5)={b_neighbor} | nft_loaded={[l.strip() for l in l_drop.stdout.splitlines() if 'daddr' in l]}")

if __name__ == "__main__":
    if len(sys.argv) == 2 and sys.argv[1] in ("r44", "r43"):
        run_tree_worker(sys.argv[1])
    else:
        for rel in ("r44", "r43"):
            print(f"\n================ TREE: {rel} ================")
            r = subprocess.run([sys.executable, __file__, rel], capture_output=True, text=True)
            print(r.stdout, end="")
            if r.stderr:
                print("STDERR:", r.stderr, end="")
