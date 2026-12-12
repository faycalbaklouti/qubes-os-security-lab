# Live `qvm-firewall` lockdowns fail to terminate established TCP/UDP port-range flows, portless protocols (ICMP/GRE/6in4), and pre-DNAT DNS flows

> **Upstream (checked 12 December 2026):** [`#11321`](https://github.com/QubesOS/qubes-issues/issues/11321) (open); [`QubesOS/qubes-core-agent-linux#704`](https://github.com/QubesOS/qubes-core-agent-linux/pull/704) (open).

> **Verification summary:** Live-reproduced pre-fix ([Trace 12](../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt)) and live-verified post-fix on Qubes OS 4.3.2 ([Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt), evicting active `dport=18080` and ICMP `conntrack` entries with `delta=0` ping replies) using standalone [`11321-qubes-core-agent-linux-conntrack-tightening-{main,r43}.patch`](../../patches/verified/core-python/README.md) (replacing [withdrawn combined patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch), [WITHDRAWN.md](../../patches/WITHDRAWN.md)).

When you tighten `qvm-firewall` rules on a running qube — or when a temporary **"Allow full access for X min"** (`expire=`) rule ends — `sys-firewall`'s connection-revocation code compares port ranges as ASCII strings instead of integers (`H12-01`) and skips every protocol without a destination port (ICMP, ICMPv6, GRE, IPIP, 6in4) as well as pre-DNAT virtual DNS entries (`H12-02`), letting already-established connections continue sending and receiving data indefinitely past the firewall lockdown.

| | |
|---|---|
| **Finding IDs** | `H12-01` (lexicographical string port-range comparison in `is_blocked()`) + `H12-02` (portless protocols skipped by `conntrack_get_connections()` and pre-DNAT DNS mismatch) |
| **Severity** | **MEDIUM** |
| **Packages / Versions tested** | `qubes-core-agent-4.3.48-1.fc44.x86_64`, `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `nftables 1.1.6`, `kernel-6.18.64-1.qubes.fc41` on live Qubes OS 4.3.2 (`latest + security-testing`); live `qubesagent/firewall.py` (`md5=afb7ff8bb317bc5d9b07bda09a6d7b70`) is byte-identical to upstream `qubes-core-agent-linux` (`573c5c057134`) |
| **Threat-model placement** | **Inside the Qubes threat model (QSB candidate)** — breaks dynamic `dom0` `qvm-firewall` revocation and `expire=` rule termination in a default Qubes OS 4.3.2 installation without requiring root in `sys-firewall` or `dom0`. |
| **Proof method** | **Live end-to-end on Qubes OS 4.3.2** ([Trace 12](../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt)): (1) after adding `drop proto=tcp dstports=2000-20000` on `personal`, `sys-firewall` left both active `dport=18080` conntrack entries (`[OFFLOAD]` and `ESTABLISHED`) unflushed because `'2000' <= '18080'` is `False` in ASCII; (2) an active `ping` stream in `personal` kept receiving replies (`24 -> 30` lines, `icmp_seq=25..29`) after full `0 drop` lockdown while a new `ping` process got `100% packet loss` (`Packet filtered`). Also verified in real Linux kernel `ip netns` ([`verify_netfilter_invariants.py`](../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py), arbitrary bidirectional ICMP payloads surviving drop-all) and unit tests ([`test_c2_and_c4.py`](../../reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py), [`test_firewall_bugs.py`](../../reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py)). |
| **Independent reviewers** | Hunter [`h12-net-fw-whonix`](../../verification/adversarial-review/third-pass/h12-net-fw-whonix-result.json) -> Opposite-family verifier [`v12-net-fw-whonix`](../../verification/adversarial-review/third-pass/v12-net-fw-whonix-verdict.json) (`CONFIRMED_QSB`, `MEDIUM` for both `H12-01` and `H12-02`) |
| **Reproducers** | [`reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py`](../../reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py), [`test_firewall_bugs.py`](../../reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py), [`verify_netfilter_invariants.py`](../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py) |
| **Trace** | [`12-live-firewall-runtime-tightening-port-string-and-icmp.txt`](../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt) ([`.cast`](../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.cast)) |
| **Verified standalone fix (`main` & `release4.3`)** | [`11321-qubes-core-agent-linux-conntrack-tightening-main.patch`](../../patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-main.patch) / [`r43`](../../patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-r43.patch) (numeric port-range comparison + TCP/UDP/SCTP/ICMP/`[OFFLOAD]`/IPv6-DNS conntrack eviction: [index & logs](../../patches/verified/core-python/README.md), **[live Qubes 4.3.2 post-fix Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)**; replaces [WITHDRAWN patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) & [`verification.log`](../../patches/third-pass/verification.log)) |
| **Master ledger** | [`08-third-pass-deep-hunt-ledger.md`](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) |

*(Sibling opt-in IPv6 finding `H12-03` fixed in the same patch is documented in [`24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md`](../02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md).)*

## How a Qubes OS user is affected

In `sys-firewall`, both `table ip qubes forward` and `table ip qubes-firewall forward` accept `ct state established,related` **before** checking per-qube rules (and `flowtable qubes-accel` offloads established TCP/UDP flows directly at ingress). That means when you tighten a running qube's firewall rules — or when a temporary **Allow full access for 5 min** window expires — `nftables` only blocks **new** connections; cutting off **already-open** connections depends entirely on `qubes-firewall`'s Python `is_blocked()` + `conntrack_drop()` loop.

Two bugs in that loop let a compromised qube keep already-open connections alive indefinitely:

1. **Port ranges compared alphabetically instead of numerically (`H12-01`):** `dom0` always serializes port rules as `<low>-<high>` strings (`qubes/firewall.py:197`). Because `is_blocked()` compares those values as strings (`rule_port_range[0] <= con_dport <= rule_port_range[1]`):
   - Adding a drop rule like `drop proto=tcp dstports=1-1024` (or `80-443`, or `2000-20000`) fails to kill open connections on ports `22`, `80`, `443`, or `18080` (`'443' <= '1024'` is `False` because `'4' > '1'`; `'80' <= '443'` is `False`; `'2000' <= '18080'` is `False`).
   - Conversely, on a restricted qube (`accept proto=tcp dstports=1024-65535`, `policy=drop`), if you grant temporary full access (`expire=`) and the qube opens connections to privileged ports `22`, `25`, `53`, or `443`, ASCII evaluates `'1024' <= '443' <= '65535'` as **`True`**, so when temporary access ends `sys-firewall` leaves those forbidden connections open indefinitely.
2. **Portless protocols (ICMP/ICMPv6/GRE/IPIP/6in4) and pre-DNAT DNS completely skipped (`H12-02`):** `conntrack_get_connections()` discards any `conntrack -L` line without a `dport=` field. Even if you lock a running qube down completely to `0 drop`, an established ICMP Echo flow (or GRE/6in4 tunnel) continues exchanging arbitrary bidirectional payloads indefinitely as long as one packet is sent every `< 30` seconds to refresh the conntrack timer. In addition, on `sys-net` or a VPN NetVM where `dnat-dns` translates `10.139.1.1:53` to an upstream resolver (such as `10.0.2.3`), `conntrack -L` lists `dst=10.139.1.1` first while `/etc/resolv.conf` holds `10.0.2.3`, so `drop specialtarget=dns` fails to reap existing DNS flows there.

## Am I affected?

Run this read-only check inside `sys-firewall` (or your template VM):

```bash
# Inside sys-firewall (or TemplateVM):
rpm -q qubes-core-agent
python3 -c "import inspect, qubesagent.firewall as f; print(inspect.getsource(f.FirewallWorker.is_blocked))" | grep -n 'rule_port_range'
python3 -c "import inspect, qubesagent.firewall as f; print(inspect.getsource(f.FirewallWorker.conntrack_get_connections))" | grep -n 'if not dst or not dport'
```

If `is_blocked()` compares `rule_port_range[0] <= con_dport` without `int(...)` and `conntrack_get_connections()` contains `if not dst or not dport: continue`, your `qubes-core-agent` is affected.

## Reproducer & Verification

### 1. Live Qubes OS 4.3.2 verification (`Trace 12`)

From [`12-live-firewall-runtime-tightening-port-string-and-icmp.txt`](../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt) on live Qubes OS 4.3.2 (`qubes-core-agent-4.3.48-1.fc44`, `qubes-core-dom0-4.3.53-1.fc41`):

```text
--- Part A (H12-01): Active TCP conntrack entries on port 18080 survive 'drop proto=tcp dstports=2000-20000'
$ qvm-run -p -u root sys-firewall 'conntrack -L -s 10.137.0.10 -p tcp 2>/dev/null | grep 18080 || true'
tcp      6 src=10.137.0.10 dst=10.0.2.2 sport=50940 dport=18080 src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=50940 [OFFLOAD] ...
tcp      6 294 ESTABLISHED src=10.137.0.10 dst=10.0.2.2 sport=39122 dport=18080 [UNREPLIED] ...

$ qvm-firewall personal add --before 0 drop proto=tcp dstports=2000-20000
# After qubes-firewall applies the rule and runs conntrack_drop, both dport=18080 entries remain unflushed:
$ qvm-run -p -u root sys-firewall 'conntrack -L -s 10.137.0.10 -p tcp 2>/dev/null | grep 18080 || true'
tcp      6 src=10.137.0.10 dst=10.0.2.2 sport=50940 dport=18080 src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=50940 [OFFLOAD] ...
tcp      6 285 ESTABLISHED src=10.137.0.10 dst=10.0.2.2 sport=39122 dport=18080 [UNREPLIED] ...

--- Part B (H12-02): Active ICMP echo stream survives full '0 drop' lockdown while new ICMP echo IDs are blocked
$ qvm-run -p personal 'rm -f /tmp/ping-live.log; nohup ping -i 0.4 -n 10.0.2.2 > /tmp/ping-live.log 2>&1 < /dev/null & sleep 1.5; cat /tmp/ping-live.log'
64 bytes from 10.0.2.2: icmp_seq=1 ttl=253 time=6.71 ms
...
$ qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0
$ qvm-run -p personal 'wc -l < /tmp/ping-live.log; sleep 2.5; wc -l < /tmp/ping-live.log; tail -n 5 /tmp/ping-live.log'
24
30
64 bytes from 10.0.2.2: icmp_seq=25 ttl=253 time=7.74 ms
64 bytes from 10.0.2.2: icmp_seq=26 ttl=253 time=6.10 ms
64 bytes from 10.0.2.2: icmp_seq=27 ttl=253 time=5.92 ms
64 bytes from 10.0.2.2: icmp_seq=28 ttl=253 time=5.61 ms
64 bytes from 10.0.2.2: icmp_seq=29 ttl=253 time=5.62 ms

# Negative control: a new ping process (new ICMP ID) started after lockdown is 100% blocked:
$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2 || true'
From 10.138.38.122 icmp_seq=1 Packet filtered
From 10.138.38.122 icmp_seq=2 Packet filtered
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1003ms
```

### 2. Deterministic unit & kernel `netns` verification

```bash
PYTHONDONTWRITEBYTECODE=1 python3 reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py
PYTHONDONTWRITEBYTECODE=1 python3 reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py
```

Historical selected-test results (NOT a verified fix) in [`verification.log`](../../patches/third-pass/verification.log) for [WITHDRAWN patch 05 — DO NOT APPLY](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) (`git apply --check` / `git am` clean against `573c5c057134`):
- `test_h12_01_integer_port_range_comparison` & `test_h12_02_portless_conntrack_and_dnat_dns`: **PRE-FIX FAIL (`rc=1`) -> POST-FIX PASS (`rc=0`)**
- Upstream `qubesagent.test_firewall`: **`22/22` OK**

## Immediate Workaround

Whenever you tighten `qvm-firewall` rules on a **running** qube (or after a temporary `expire=` window ends), explicitly flush that qube's conntrack table in `sys-firewall` (and `sys-net` if it connects directly to `sys-net`):

```bash
# In dom0, flush all active conntrack entries for <vm> inside its NetVM:
VM=personal
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "conntrack -D -s $IP 2>/dev/null || true; conntrack -D -d $IP 2>/dev/null || true"
```

Alternatively, restarting the qube (or disconnecting and reconnecting its NetVM) triggers `vif-route-qubes` to run `conntrack_purge` for its IP address.

## Technical Details

### Upstream locations

- `qubes-core-agent-linux/qubesagent/firewall.py:200-205` (`FirewallWorker.conntrack_drop()` always appends `'--dport', con[2]`)
- `qubes-core-agent-linux/qubesagent/firewall.py:206-235` (`FirewallWorker.conntrack_get_connections()` drops every entry with `if not dst or not dport: continue` at lines `230-231`, and stops on the first `dport=` without isolating the original tuple from the reply tuple)
- `qubes-core-agent-linux/qubesagent/firewall.py:237-276` (`FirewallWorker.is_blocked()` compares string port ranges at lines `250-255` and checks `con_dst in dns_servers` using only `/etc/resolv.conf` at line `271`)
- `qubes-core-agent-linux/qubesagent/firewall.py:619-664` (`apply_rules_family()` conntrack-revocation loop and `NftablesWorker.init()` putting `ct state established,related accept` ahead of `jump qubes-forward`)
- `qubes-core-admin/qubes/firewall.py:196-197` (`DstPorts.rule` always formats as `'{low}-{high}'`)
- `qubes-core-agent-linux/network/vif-route-qubes:140, 215-216` (flowtable offload `qubes-accel` and `conntrack_purge` running only on VIF attach/detach)

### Root cause

1. **`H12-01` (ASCII string comparison):** `is_blocked()` splits `rule['dstports']` on `'-'` and evaluates `rule_port_range[0] <= con_dport and con_dport <= rule_port_range[1]` on Python `str` objects instead of `int`s. Because upstream unit tests (`test_firewall.py:545-546`) only tested equal-digit-length strings (`80-80` vs `80`, `90-92` vs `91`), every mixed-digit range (`1-1024`, `80-443`, `1024-65535`, `2000-20000`) inverted lexicographical ordering.
2. **`H12-02` (portless flows & pre-DNAT DNS):** Linux `nf_conntrack` tracks ICMP echo sessions by `(src, dst, type/code group, id)` (as well as GRE, IPIP, and 6in4 flows) without any `dport=` token in `conntrack -L`. Line `230` (`if not dst or not dport: continue`) drops them completely, and `conntrack_drop()` unconditionally passes `--dport`. For pre-DNAT DNS (`10.139.1.1:53`), `conntrack -L` emits the original virtual Qubes DNS destination before the post-DNAT reply tuple, which does not match `/etc/resolv.conf` on `sys-net` or VPN NetVMs.

### Fix summary

The verified standalone replacements [`11321-qubes-core-agent-linux-conntrack-tightening-main.patch`](../../patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-main.patch) and [`r43`](../../patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-r43.patch) (replacing [WITHDRAWN patch 05 — DO NOT APPLY](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch), and live-verified on Qubes OS 4.3.2 in [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)) update `qubesagent/firewall.py` to:
- Convert `con_dport` and `rule['dstports']` bounds to `int` in `is_blocked()`.
- Retain portless connections (`dport=None`) and numeric protocol numbers for `unknown <num>` entries in `conntrack_get_connections()`, stopping at the second `src=` (reply tuple).
- Omit `--dport` in `conntrack_drop()` when `con[2] is None`.
- Handle `icmp`/`icmpv6` matching and portless rules cleanly in `is_blocked()`, and include `/qubes-netvm-primary-dns` and `/qubes-netvm-secondary-dns` from QubesDB alongside `/etc/resolv.conf` in `dns_servers`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3, fixed-argv scripts, & declarative kernel `nf_tables` virtual registers — structurally `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: firewall, `conntrack`, IPv6 RDNSS, and VPN kill-switch bugs can let unwanted network packets through when unpatched, but they never execute attacker code or control `RIP`. `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` confirms **`0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls** (`nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays). Isolated-namespace `nft --debug=netlink -c` verification against Linux 6.18 `nft_do_chain()` proves all emitted rules write solely to virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4` with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts (`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) (JSON verdict: [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
  ```

