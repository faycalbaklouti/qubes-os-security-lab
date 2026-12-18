# Tightening the firewall of a running qube can leave existing connections open

A compromised qube can keep some connections open after you tighten its firewall. `sys-firewall` should cut such connections when the rules change, and when a temporary "Allow full access for X min" rule ends. Two bugs in its revocation code leave many of them open indefinitely. The attacker controls only the qube. The firewall is enforced outside the qube, in its net qube (`sys-firewall` by default), with rules that you set in dom0. The precondition is that the qube opened the connection while the rules still allowed it. A live test on Qubes OS 4.3.2 showed two cases. An open TCP connection to port 18080 survived a new `drop` rule for the ports 2000-20000. A running ping kept getting replies after a full lockdown.

## What to do

No official update contains the fix yet. Whenever you tighten the `qvm-firewall` rules of a running qube, flush the connection tracking entries of that qube yourself. Do the same after a temporary `expire=` window ends. Flush them in the qube's net qube: `sys-firewall` by default, or `sys-net` if the qube connects to it directly. The command below finds that net qube with `qvm-prefs`. Replace `personal` with the name of the qube whose rules you changed:

```bash
# In dom0, flush all active conntrack entries for <vm> inside its NetVM:
VM=personal
IP=$(qvm-prefs "$VM" ip)
NETVM=$(qvm-prefs "$VM" netvm)
qvm-run -p -u root "$NETVM" "conntrack -D -s $IP 2>/dev/null || true; conntrack -D -d $IP 2>/dev/null || true"
```

Alternatively, restart the qube, or disconnect and reconnect its net qube. That makes `vif-route-qubes` run `conntrack_purge` for the qube's IP address.

### Am I affected?

Run this read-only check inside the qube's net qube (`sys-firewall` by default), or in the template of that net qube:

```bash
# Inside sys-firewall (or TemplateVM):
rpm -q qubes-core-agent
python3 -c "import inspect, qubesagent.firewall as f; print(inspect.getsource(f.FirewallWorker.is_blocked))" | grep -n 'rule_port_range'
python3 -c "import inspect, qubesagent.firewall as f; print(inspect.getsource(f.FirewallWorker.conntrack_get_connections))" | grep -n 'if not dst or not dport'
```

Your `qubes-core-agent` is affected if both of these are true:

- `is_blocked()` compares `rule_port_range[0] <= con_dport` without `int(...)`.
- `conntrack_get_connections()` contains `if not dst or not dport: continue`.

No advisory in this repository is an official Qubes Security Bulletin.

| At a glance | Details |
|---|---|
| Affected | `qubes-core-agent-4.3.48-1.fc44.x86_64` with `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, tested live on Qubes OS 4.3.2. Upstream `qubes-core-agent-linux` at `573c5c057134` has the same code. |
| Upstream status, checked 18 December 2026 | [`qubes-issues#11321`][issue] is open. The pull request [`qubes-core-agent-linux#704`][pr704] is open, revised on 16 December 2026, and has no maintainer review yet. |
| Fix | The upstream pull request, and standalone patches in this repository. Both are described under "The fix". |
| Rating in this repository | MEDIUM |

## Who is affected, and why it is in the threat model

You are affected if you change the firewall rules of a qube while it runs, or use temporary rules. Connections can then stay open after you revoke access in dom0, or after a temporary rule expires. This happens in a default installation of Qubes OS 4.3.2, and the attacker needs no root access in `sys-firewall` or dom0. That puts the bugs inside the Qubes threat model.

## How the bugs work

In `sys-firewall`, two nftables chains accept `ct state established,related` before they check the rules of each qube. They are `table ip qubes forward` and `table ip qubes-firewall forward`. `flowtable qubes-accel` also offloads established TCP and UDP flows directly at ingress.

So `nftables` only blocks new connections when you tighten the rules of a running qube, or when a temporary "Allow full access for 5 min" window expires. Cutting off connections that are already open depends entirely on a loop in the Python code of `qubes-firewall`. In that loop, `is_blocked()` decides and `conntrack_drop()` removes the entry. Two bugs in that loop let a compromised qube keep open connections alive indefinitely.

### Port ranges are compared as strings

Port rules always arrive from dom0 as `<low>-<high>` strings (`qubes/firewall.py:197`). `is_blocked()` compares those values as strings, with `rule_port_range[0] <= con_dport <= rule_port_range[1]`. These examples show where the ordering goes wrong:

| Comparison as strings | Result |
|---|---|
| `'443' <= '1024'` | `False`, because `'4' > '1'` |
| `'80' <= '443'` | `False` |
| `'2000' <= '18080'` | `False` |
| `'1024' <= '443' <= '65535'` | `True` |

This fails in both directions:

- A new drop rule `drop proto=tcp dstports=1-1024` doesn't kill open connections to the ports 22, 80 or 443, as the first row shows for port 443. In the same way, the range `80-443` misses port 80, and `2000-20000` misses port 18080. Trace 12 showed the last case live.
- A restricted qube may have `accept proto=tcp dstports=1024-65535` with `policy=drop`. You grant it temporary full access with `expire=`, and it opens connections to the privileged ports 22, 25, 53 or 443. When the temporary access ends, the last row of the table applies. `sys-firewall` leaves those forbidden connections open indefinitely.

### Protocols without ports and DNS flows are skipped

`conntrack_get_connections()` reads the output of `conntrack -L`. It discards every line that has no `dport=` field. That skips every protocol without a destination port: ICMP, ICMPv6, GRE, IPIP and 6in4.

Even if you lock a running qube down completely to `0 drop`, an established ICMP Echo flow continues. So does a GRE or 6in4 tunnel. The flow can exchange arbitrary payloads in both directions indefinitely, as long as one packet every `< 30` seconds refreshes the conntrack timer.

DNS flows are affected on `sys-net` and on a VPN net qube. There, `dnat-dns` sends the virtual DNS address `10.139.1.1:53` on to an upstream resolver. `/etc/resolv.conf` lists that upstream resolver, for example `10.0.2.3`, but the conntrack listing shows the virtual address first. So `drop specialtarget=dns` fails to remove existing DNS flows there.

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| An open TCP connection inside a newly blocked port range survives | Shown live ([Trace 12][trace12]). After the new drop rule, `sys-firewall` left both active `dport=18080` entries unflushed: one `[OFFLOAD]` and one `ESTABLISHED`. |
| A running ping survives a full lockdown | Shown live ([Trace 12][trace12]). After `0 drop`, the active ping kept receiving replies: its log grew from 24 to 30 lines, with `icmp_seq=25..29`. A new `ping` process got 100% packet loss and `Packet filtered`. |
| ICMP payloads pass in both directions after drop-all | Verified in a real Linux kernel with `ip netns`, by the [namespace test][netns]. |
| GRE and 6in4 flows, and DNS flows behind `dnat-dns` | Source analysis and unit tests. Not shown live. |
| ICMPv6 flows | Source analysis only for the bug. After the fix, unit tests of the `11321` patches cover their matching and deletion. Not shown live. |
| IPIP flows | Source analysis only. Not shown live. |
| This repository's patch removes the entries | Shown live on Qubes OS 4.3.2 ([Trace 28][trace28]). The active `dport=18080` and ICMP entries were evicted, with `delta=0` ping replies. |
| The upstream pull request cuts the open TCP connection and the running ping | Shown live on bare metal with installed packages, for its first version ([proof folder][proof704]) and for the revision of 16 December 2026 ([record of the revision][proof704r]). For the revision, DNS rules, GRE and ESP entries, protocols that conntrack lists as unknown, and IPv6 were unit-tested only. |

## Evidence

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 in the main lab of this audit, where Qubes runs as a KVM virtual machine |
| Repositories | `latest + security-testing` |
| Agent | `qubes-core-agent-4.3.48-1.fc44.x86_64` |
| Agent networking | `qubes-core-agent-networking-4.3.48-1.fc44.noarch` |
| Firewall tools and kernel | `nftables 1.1.6`, `kernel-6.18.64-1.qubes.fc41` |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41` |

The live `qubesagent/firewall.py` has `md5=afb7ff8bb317bc5d9b07bda09a6d7b70`. It is byte-identical to upstream `qubes-core-agent-linux` at `573c5c057134`.

### The live test

The test qube is `personal`. Part A of the trace is the port range case. It adds `drop proto=tcp dstports=2000-20000` while two TCP connections to port 18080 are open. Part B is the ICMP case.

<details>
<summary>Trace 12: the open TCP entries and the running ping survive the new rules, and a new ping is blocked (30 lines)</summary>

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

</details>

The full trace is [`12-live-firewall-runtime-tightening-port-string-and-icmp.txt`](../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt).

### Unit tests and the kernel namespace test

[`test_c2_and_c4.py`][unit1] and [`test_firewall_bugs.py`][unit2] are unit tests. [`verify_netfilter_invariants.py`][netns] runs in a real Linux kernel with `ip netns`.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py
PYTHONDONTWRITEBYTECODE=1 python3 reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py
```

Historical results exist for the old combined patch 05, which is withdrawn, must not be applied and is not a verified fix. They are in [`verification.log`](../../patches/third-pass/verification.log). That [patch](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) applied cleanly to commit `573c5c057134`. Both `git apply --check` and `git am` passed. The file under that name is now a placeholder without a diff, and the original is kept as [`05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch`](../../patches/third-pass/withdrawn/05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch).

- Two tests failed before the fix with `rc=1` and passed after the fix with `rc=0`. They are `test_h12_01_integer_port_range_comparison` and `test_h12_02_portless_conntrack_and_dnat_dns`.
- The upstream suite `qubesagent.test_firewall` passed, 22/22.

## Implementation details

For port ranges, `is_blocked()` splits the `dstports` value of the rule at the hyphen. It then evaluates `rule_port_range[0] <= con_dport and con_dport <= rule_port_range[1]` on Python `str` objects instead of integers. The upstream unit tests at `test_firewall.py:545-546` only cover strings with the same number of digits, such as the range 80-80 against port 80 and 90-92 against 91. Compared as strings, port numbers of different lengths can sort in the wrong order. Examples are the ranges 1-1024, 80-443, 1024-65535 and 2000-20000.

For protocols without ports, Linux `nf_conntrack` tracks ICMP echo sessions by `(src, dst, type/code group, id)`. It tracks GRE, IPIP and 6in4 flows too. None of them has a `dport=` token in `conntrack -L`. Line `230` drops them completely: `if not dst or not dport: continue`. `conntrack_drop()` passes `--dport` unconditionally.

For DNS before DNAT (`10.139.1.1:53`), `conntrack -L` emits the original virtual Qubes DNS destination before the reply tuple after DNAT. That destination does not match `/etc/resolv.conf` on `sys-net` or on VPN net qubes.

<details>
<summary>Code locations in qubes-core-agent-linux and qubes-core-admin</summary>

- `qubes-core-agent-linux/qubesagent/firewall.py:200-205`: `FirewallWorker.conntrack_drop()` always appends `'--dport', con[2]`.
- `qubes-core-agent-linux/qubesagent/firewall.py:206-235`: `FirewallWorker.conntrack_get_connections()` drops every entry with `if not dst or not dport: continue` at lines `230-231`. It also stops on the first `dport=` without isolating the original tuple from the reply tuple.
- `qubes-core-agent-linux/qubesagent/firewall.py:237-276`: `FirewallWorker.is_blocked()` compares string port ranges at lines `250-255`. At line `271` it checks `con_dst in dns_servers` using only `/etc/resolv.conf`.
- `qubes-core-agent-linux/qubesagent/firewall.py:619-664`: the conntrack revocation loop of `apply_rules_family()`, and `NftablesWorker.init()`, which puts `ct state established,related accept` ahead of `jump qubes-forward`.
- `qubes-core-admin/qubes/firewall.py:196-197`: `DstPorts.rule` always formats as `'{low}-{high}'`.
- `qubes-core-agent-linux/network/vif-route-qubes:140, 215-216`: the flowtable offload `qubes-accel`, and `conntrack_purge`, which runs only on VIF attach and detach.

</details>

## The fix

### The pull request upstream

[`qubes-core-agent-linux#704`][pr704] compares port ranges as integers and removes conntrack entries of protocols without ports. It was tested on bare-metal Qubes OS 4.3.2, from packages installed in the template of the firewall qube. Its [proof folder][proof704] in this repository records the runs before and after the change.

Since 16 December 2026 the pull request has three commits, with head `bb68edc878d2`. The first makes conntrack entries carry their ICMP type, the second is the fix, and the third adds its tests. So the pull request also matches the ICMP type of a rule. The [record of the revision][proof704r] tested it on bare-metal Qubes OS 4.3.2, with Fedora 44 and Debian 13 firewall qubes:

| Change of the client's rules | Stock, or the fix reverted | With the pull request |
|---|---|---|
| `drop proto=tcp dstports=2000-20000`: bytes on the open connections to ports 18080 and 30000 | 5000 and 5000 | 0 and 5000 |
| `drop proto=icmp icmptype=8`: replies to a running ping | 48 | 0 |
| `drop proto=icmp`, after a reset and a new ping: replies | 48 | 0 |

After each `qvm-firewall reset`, new connections worked again in every arm.

### The patches in this repository

The standalone patch is available for `main` and `release4.3`:

- [`11321-qubes-core-agent-linux-conntrack-tightening-main.patch`](../../patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-main.patch)
- [`11321-qubes-core-agent-linux-conntrack-tightening-r43.patch`](../../patches/verified/core-python/11321-qubes-core-agent-linux-conntrack-tightening-r43.patch)

It adds a numeric comparison of port ranges, and conntrack eviction for TCP, UDP, SCTP, ICMP, `[OFFLOAD]` entries and IPv6 DNS.

<details>
<summary>The four changes in qubesagent/firewall.py</summary>

- It converts `con_dport` and the bounds of `rule['dstports']` to `int` in `is_blocked()`.
- In `conntrack_get_connections()` it retains portless connections (`dport=None`). It also retains numeric protocol numbers for `unknown <num>` entries, and it stops at the second `src=`, the reply tuple.
- It omits `--dport` in `conntrack_drop()` when `con[2] is None`.
- It handles `icmp` and `icmpv6` matching and portless rules cleanly in `is_blocked()`. It adds `/qubes-netvm-primary-dns` and `/qubes-netvm-secondary-dns` from QubesDB to `dns_servers`, alongside `/etc/resolv.conf`.

</details>

The live test after the fix is [Trace 28][trace28], on Qubes OS 4.3.2. The [patch index](../../patches/verified/core-python/README.md) has the logs.

The patch replaces the [withdrawn combined patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch), which is listed in [WITHDRAWN.md](../../patches/WITHDRAWN.md).

A related finding needs opt-in IPv6. It has its own patch, `h12-04-qubes-core-agent-linux-ipv6-l4proto`, in the [patch index](../../patches/verified/core-python/README.md). The finding is documented in [`24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md`](../02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md).

## Code execution: what was checked

The analysis covers bugs in the firewall, in `conntrack`, in IPv6 RDNSS and in the VPN kill switch. Unpatched, they can let unwanted network packets through. The analysis found that they don't execute attacker code or control the instruction pointer. It classifies them as Class A2: memory-safe Python 3, scripts with a fixed argv, and declarative virtual registers of the kernel `nf_tables`. Structurally, `PC_CONTROLLED = 0` before and after the fixes.

<details>
<summary>What the analysis checked</summary>

`py_ast_boundary_check.py --assert-clean` ran on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns`. It confirms `0` uses of `ctypes`, `eval` or `exec`, and `0` calls with `shell=True`. `nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays.

`nft --debug=netlink -c` ran in an isolated namespace and was checked against `nft_do_chain()` of Linux 6.18. It proves that all emitted rules write solely to the virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4`, with bounded verdicts `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP`.

`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
```

## References

| Item | Where |
|---|---|
| Live test before the fix | [Trace 12][trace12] ([`.cast`][cast12]) |
| Live test after the fix | [Trace 28][trace28] |
| Live test of the pull request | [proof folder][proof704] |
| Unit tests | [`test_c2_and_c4.py`][unit1], [`test_firewall_bugs.py`][unit2] |
| Kernel namespace test | [script][netns] |
| First report of the findings | [hunt result][hunt] |
| Verifier from the opposite model family | [verdict][verdict]: `CONFIRMED_QSB`, `MEDIUM` for both bugs |
| Ledger | [third-pass ledger][ledger] |

[issue]: https://github.com/QubesOS/qubes-issues/issues/11321
[pr704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[proof704]: ../../proofs/QubesOS__qubes-core-agent-linux__704/README.md
[proof704r]: ../../proofs/QubesOS__qubes-core-agent-linux__704-conntrack/README.md
[trace12]: ../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt
[cast12]: ../../traces/12-live-firewall-runtime-tightening-port-string-and-icmp.cast
[trace28]: ../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt
[unit1]: ../../reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py
[unit2]: ../../reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py
[netns]: ../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py
[hunt]: ../../verification/adversarial-review/third-pass/h12-net-fw-whonix-result.json
[verdict]: ../../verification/adversarial-review/third-pass/v12-net-fw-whonix-verdict.json
[ledger]: ../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger][ledger] records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. Text by Claude Fable 5.2, with edits by Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
