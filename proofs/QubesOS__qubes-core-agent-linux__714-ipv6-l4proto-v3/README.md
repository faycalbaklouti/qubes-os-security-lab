# qubes-firewall: IPv6 `proto=` rules and extension headers (QubesOS/qubes-core-agent-linux#714)

With IPv6 enabled on a net qube, a firewall rule that names a protocol didn't match IPv6 packets that carry an
extension header. A qube could send such packets past rules that drop that protocol. The change makes the generated rule match
the transport protocol after the extension headers. On a live Qubes OS 4.3.2 system, 4 packets passed the drop rules
before and 0 after.

## Live test (12 Dec 2026)

Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and `qubes-core-dom0-4.3.53`, with the `ipv6` feature set on the net qube.
The firewall qube first ran the released agent 4.3.48. Then it ran an RPM built from `v4.3.48` plus this change. The
firewall code is the same on v4.3.48 and main. The client qube sent plain and Destination Options (PadN) UDP and TCP
port 80 packets as root. An unprivileged process got EPERM from `setsockopt(IPV6_DSTOPTS)`.
`tcpdump` ran in the qube upstream of the firewall qube.

| Client rules | released 4.3.48 | with the change |
|---|---|---|
| `drop proto=udp`, `drop proto=tcp dstports=80`, `accept` | 4 (all with the header) | 0 |
| `accept proto=tcp dstports=443`, `drop` | 0 | 0 |
| `accept proto=udp dstports=53531`, `drop` | 2 (plain UDP only) | 4 (plain and with the header) |

Released 4.3.48, first row: the generated rule, one packet that passed it, and the count:

```
		ip6 nexthdr udp reject with icmpv6 admin-prohibited
15:06:42.398872 vif96.0 In  IP6 (flowlabel 0x2d308, hlim 63, next-header DSTOPT (60), payload length 26) fd09:24ef:4179::a89:9 > 2001:db8::77: DSTOPT (padn) 45994 > 53531: [udp sum ok] UDP, length 10
4 packets captured
```

With the change, same row:

```
		meta l4proto udp reject with icmpv6 admin-prohibited
0 packets captured
```

Full logs and scripts: [12 Dec proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md).
The PR's tree is unchanged since that test (`ed6659f6`). Only its commit message was written again.

## Repository tests (16 Dec 2026)

`./run-tests` and the shellcheck line of the CI ran in a Fedora 44 container set up like the repository's CI
([ci-main.txt](ci-main.txt), [ci-commit.txt](ci-commit.txt)). Both gave 35 tests OK and 113 files clean, on main and
on the commit. The test of the generated IPv6 rules, `test_003_prepare_rules6`, fails with the firewall code of main
and passes with the change. The change with the old expectations fails it too ([arms.txt](arms.txt)):

```
### arm 714-new-test-on-main: base origin/main, overlays: qubesagent/test_firewall.py:v3-714
test_003_prepare_rules6 (qubesagent.test_firewall.TestNftablesWorker.test_003_prepare_rules6) ... FAIL
### arm 714-fix-and-new-test: base v3-714, overlays: 
Ran 22 tests in 0.109s
OK
```

## Not covered

- ICMPv6 rules were not sent live. The unit test covers the generated rule.
- Only the Destination Options header was sent.
- Debian templates.

Written with AI assistance: an AI model wrote this page and ran the repository tests, and the live run of 12 Dec is linked with its own logs.
