# <a name="opt-in-ipv6-firewall-rules-using-ip6-nexthdr-can-be-bypassed-with-an-ipv6-padn-extension-header"></a>IPv6 firewall rules that drop UDP or TCP let packets with an extension header through

With IPv6 enabled on the net qube, root in a client qube can bypass UDP or TCP drop rules with an IPv6 extension header. IPv6 is off by default. If you enabled it, write each qube's firewall as an allow-list, as [Workaround](#workaround) describes.

Upstream [QubesOS/qubes-core-agent-linux#714][pr714] has carried `[sec:low]` since 16 December 2026. No maintainer has answered yet. The attacker is root in a qube with IPv6 enabled. A default app qube gives root through passwordless sudo. The attacker can send traffic past `drop` rules that its firewall qube enforces for it. This needs the `ipv6` feature on the net qube and a rule that drops a protocol ahead of an `accept`. On bare-metal Qubes OS 4.3.2 with the released `qubes-core-agent-4.3.48`, all 4 packets with a Destination Options header passed such rules, and with the fix none did ([proof][proof-live]).

This falls outside the QSB folder because IPv6 is off by default and allow-lists fail closed. Users may believe a qube is restricted when its firewall silently lets traffic through.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM on this tracker's scale, conditional on opt-in IPv6 and `drop` rules ahead of `accept` |
| Tag of this audit | `[sec:low]` on the pull request (`[bug:low]` until 16 December 2026) |
| Threat model | Breaks the qube's firewall, in opt-in IPv6 setups only. Placed outside the QSB folder by the third review pass. |
| Shown by | Live on bare-metal Qubes OS 4.3.2 on 12 December 2026, and in Linux network namespaces with the exact Qubes rules |
| Upstream | [#714][pr714] is open with no maintainer answer (17 December 2026) |
| Fix | One line: match the protocol with `meta l4proto`, as the pull request does |
| Workaround | Allow-list rules, see [Workaround](#workaround) |

## <a name="plain-english-summary"></a>What goes wrong

IPv6 is enabled for a net qube with `qvm-features sys-net ipv6 1`. Then `qubes-firewall` turns each protocol rule of `qvm-firewall` into an nftables rule that tests `ip6 nexthdr <proto>`. This applies to TCP, UDP and ICMP. The test reads only byte 6 of the outer IPv6 header, without following extension headers.

Root in a qube with IPv6 can add an 8-byte `PadN` Destination Options header to its packets. Byte 6 then reads `60` (Destination Options) instead of the real UDP, TCP or ICMPv6 payload. Any IPv6 `drop proto=...` rule fails to match, and the packet falls through to a later `accept` rule.

Allow-list rule sets are not bypassed. A packet that misses `accept proto=tcp dstports=443` still reaches the final `drop`. Only deny-list rules fail open, where a `drop` rule for a protocol comes before an `accept`. 

The live test also showed that `accept proto=udp dstports=N` fails to match UDP packets with the header, so the final `drop` rejects them.

Sending these packets needs `CAP_NET_RAW`. As a normal user, `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`.

## Who is affected

Qubes that use a net qube with the `ipv6` feature set, and whose firewall drops a protocol ahead of an `accept`. By default IPv6 forwarding is disabled and `qubes-antispoof.nft` drops IPv6 from downstream qubes. [Advisory 49, section 3](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups) found that `qubes-ipv6-disabled.nft` is not actually loaded.

| Audited | Version |
|---|---|
| Upstream `qubes-core-agent-linux` | `573c5c057134` (`origin/HEAD`) |
| Live package | `qubes-core-agent-4.3.48-1.fc44` |

The live `firewall.py` (md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`) is identical to upstream `573c5c057134`. Its path is `/usr/lib/python3.14/site-packages/qubesagent/firewall.py`.

## <a name="am-i-affected-safe-dom0-self-check"></a>Am I affected?

Both checks are safe in dom0. The first lists qubes with the `ipv6` feature set. The second marks qubes with protocol `drop` rules as `CHECK`.

```bash
# 1. Check whether IPv6 is enabled on any NetVM or qube:
qvm-ls --raw-list | while read -r vm; do
  v=$(qvm-features "$vm" ipv6 2>/dev/null || true)
  [ -n "$v" ] && echo "$vm: ipv6=$v"
done

# 2. Check whether any qube uses drop-before-accept protocol rules:
qvm-ls --raw-list | while read -r vm; do
  qvm-firewall "$vm" list 2>/dev/null | grep -qE '^\s*[0-9]+\s+drop\s+\S+\s+(tcp|udp|icmp)' && echo "CHECK $vm"
done
```

A qube marked `CHECK` is affected if its net qube has IPv6 enabled and `drop` precedes `accept`.

## <a name="workaround-fix-and-verification"></a>Workaround

If you opt in to IPv6, write each qube's firewall as a default-deny allow-list: `accept` rules for what the qube may reach, then a final `drop`. Don't rely on `drop proto=...` rules ahead of an `accept`.

## Fix and how it was tested

The fix changes one line in `qubesagent/firewall.py:549`. It builds the rule with `' meta l4proto {}'.format(proto)` instead of `' ip6 nexthdr {}'.format(proto)`. It also maps `icmp` to `icmpv6` and updates the unit tests in `test_firewall.py`. The kernel's lookup behind `meta l4proto` skips all extension headers. 

The patch is [`h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch`](../../patches/verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch) for `main`. For `release4.3` use [`r43`](../../patches/verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch). Its `icmp` to `icmpv6` mapping was verified with `nft --debug=netlink` and `ip netns`, and the tests and logs are in the [patch index](../../patches/verified/core-python/README.md). It replaces the [WITHDRAWN combined patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch).

On 12 December 2026 the fix ran on bare-metal Qubes OS 4.3.2, in a firewall qube with IPv6 enabled ([proof][proof-live]). With the released `qubes-core-agent-4.3.48`, 4 PadN packets passed the two `drop` rules. With the fix, 0 did.

| Client rules | Released 4.3.48 | Fixed |
|---|---|---|
| Drop UDP, drop TCP to port 80, then accept | 4, all with the header | 0 |
| Accept TCP to port 443, then drop | 0 | 0 |
| Accept UDP to port 53531, then drop | 2, plain UDP only | 4, plain and with the header |

The rules were `drop proto=udp`, `drop proto=tcp dstports=80` and `accept` in the first row. The other rows used `accept proto=tcp dstports=443` or `accept proto=udp dstports=53531`, then `drop`.

An earlier `ip netns` test reproduced the bug in isolated Linux network namespaces. The test loaded the exact Qubes rules into a real kernel and forwarded packets through them: `qubes-antispoof.nft`, `qubes-ipv6.nft` and the rules of `NftablesWorker`. The verifier re-ran it independently.

| Packet | Got through with `ip6 nexthdr` | With `meta l4proto` |
|---|---|---|
| Plain IPv6 UDP | 0 | 0 |
| UDP with `IPV6_DSTOPTS` | 1 (63B) | 0 |
| TCP to port 80 with `IPV6_DSTOPTS` | 1 (88B) | 0 |

To verify a patched system, run `sudo python3 reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py` and `python3 -m unittest qubesagent.test_firewall`. The first confirms that UDP and TCP:80 packets with `IPV6_DSTOPTS` drop from 1 to 0 under `meta l4proto`.

## Technical details

<details>
<summary>Root cause in the code, the generated bytecode, and why sysctls and conntrack don't stop it</summary>

<a name="root-cause"></a>The rule is built in `qubes-core-agent-linux/qubesagent/firewall.py:546-550` (`NftablesWorker.prepare_rules()`):

```python
if family == 6:
    nft_rule += ' ip6 nexthdr {}'.format(proto)
```

The nftables bytecode (`nft --debug=netlink -c -f -`) shows that the test loads one byte at offset 6 of the network header:

```text
[ payload load 1b @ network header + 6 => reg 1 ]
[ cmp eq reg 1 0x00000011 ]
```

Even when `tcp dport 80` or `udp dport ...` appears later in the same rule (`firewall.py:594-596`), the expressions are AND-ed together. So when byte 6 is `60` (`NEXTHDR_DEST`), the rule evaluates to `False`.

 Per RFC 8200, forwarding routers (`ip6_forward` in `sys-firewall`) don't inspect Destination Options. So `net.ipv6.max_dst_opts_length=0`, set in the optional `network/81-qubes.conf.optional:3`, is consulted only on local delivery (`ip6_input`), never on forwarded traffic.

 Linux `nf_conntrack` walks past `NEXTHDR_DEST` via `ipv6_skip_exthdr()` and marks the packet `NEW`, not `invalid`. So `ct state invalid drop` in `qubes-ipv6.nft` lets it pass.

The trigger is one socket option, set as root inside an IPv6 app qube (it needs `CAP_NET_RAW`, corrected 12 Dec 2026):

```python
sock.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, b"\x00\x00\x01\x04\x00\x00\x00\x00")
```

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

No tested case gave an attacker control of the instruction pointer (`RIP`) or triggered shell or dynamic code execution, before or after the fix (`PC_CONTROLLED = 0`). The check covered the firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch code, with static analysis and tests in isolated network namespaces. Unpatched, these bugs can let unwanted packets through.

<details>
<summary>Results, proof files and rerun command</summary>

The proof index files this result as Class A2: memory-safe Python 3, fixed-argv scripts, and declarative kernel `nf_tables` virtual registers, so `PC_CONTROLLED = 0` before and after the fix by construction.

`py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` found `0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls. `nft` receives rules only over `stdin` with `shell=False`, and `conntrack` receives separate argument arrays.

An isolated-namespace `nft --debug=netlink -c` check against Linux 6.18 `nft_do_chain()` showed that all emitted rules write only to the virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4`, with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts. `43/43` tests pass, with `0` shell executions and `PC_CONTROLLED = 0`.

The proof is [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md), with its JSON verdict [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
```

</details>

## Corrections to this page

On 12 December 2026 the page was corrected: sending these packets needs root (`CAP_NET_RAW`) inside the qube, not an unprivileged process. The same day the bypass was shown end to end on bare-metal Qubes OS 4.3.2.

On 18 December 2026 this page corrected `[bug:low]` to `[sec:low]`. The pull request has carried that tag since 16 December 2026 and opens with the security grounds.

## Review records

<details>
<summary>Finding ID, third-pass review and reproducer</summary>

The finding ID is `H12-03`. The original report is [`h12-net-fw-whonix`](../../verification/adversarial-review/third-pass/h12-net-fw-whonix-result.json). The independent review [`v12-net-fw-whonix`](../../verification/adversarial-review/third-pass/v12-net-fw-whonix-verdict.json) confirmed it as `CONFIRMED_NON_QSB`, `MEDIUM` conditional, and placed it in this folder.

The reproducer is [`reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py`](../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py), with the test `test_c1_ipv6_exthdr`.

</details>

[pr714]: https://github.com/QubesOS/qubes-core-agent-linux/pull/714
[proof-live]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md

Models used: finding by a model the records don't name, verification by Kimi K3 and Claude Opus 5.5, fix by Claude Opus 5.5 and Claude Fable 5.2, fix review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.
