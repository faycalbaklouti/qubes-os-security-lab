# Whonix/whonix-firewall#22: the workstation firewall rejects IPv6 non-TCP output too

In its default full mode, the Whonix-Workstation firewall rejects outgoing IPv4 traffic other than TCP but lets
IPv6 UDP and ICMPv6 out. The rule meant to let only TCP leave is `ip protocol != tcp`, which matches IPv4 only,
although the chain is in `table inet filter` and sees both families.

This page holds the evidence for the revision of [Whonix/whonix-firewall#22](https://github.com/Whonix/whonix-firewall/pull/22)
(fixes [#21](https://github.com/Whonix/whonix-firewall/issues/21)). The change, in three commits on master
919cbd69 (tag 19.6-1):

1. `tests: match the workstation non-TCP reject in either form` (passes before and after the fix)
2. `workstation firewall: reject IPv6 non-TCP output too` (the fix and the three generated rulesets)
3. `tests: check workstation output rule order` (fails without the fix)

The patch is [series.patch](series.patch). The final tree is `935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f`.

The fix replaces `ip protocol != tcp counter reject` with `meta l4proto != tcp counter reject`, and accepts, right
before it, the three ICMPv6 neighbor discovery messages a host sends:

```
add rule inet filter output icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } counter accept
add rule inet filter output meta l4proto != tcp counter reject
```

Router advertisements and redirects are not accepted: [RFC 4861](https://www.rfc-editor.org/rfc/rfc4861#section-6.2.4)
says "A host MUST NOT send Router Advertisement messages at any time" and "A host MUST NOT send Redirect messages"
([section 8.3](https://www.rfc-editor.org/rfc/rfc4861#section-8.3)).

## Results

| Check | Stock 19.6-1 | With the fix |
|---|---|---|
| IPv6 UDP from a user process, live | sent; 9 marked datagrams arrive on the gateway | `[Errno 1] Operation not permitted`; none arrive |
| ICMPv6 echo to ff02::1, live | 4 echo requests arrive on the gateway | none arrive |
| IPv4 UDP, live (control) | rejected locally | rejected locally |
| Neighbor discovery and IPv6 TCP, live | leave | leave (ND accept counter 6) |
| HTTPS over Tor, live | `"IsTor":true` | `"IsTor":true`, torproject.org answers 200 |
| timesync-fail-closed mode, live | - | sdwdate succeeds, then full mode loads |
| Dry-run suite, as CI runs it | 95 passed, 0 failed | 95 passed, 0 failed on each commit |
| New order check | fails | passes; fails in 6 mutated trees |

## Live run on Qubes OS 4.3.2

Ran on 16 Dec 2026, 07:28 to 07:58 UTC, on Qubes OS 4.3.2 running in a KVM virtual machine (qubes-core-dom0
4.3.53, Xen 4.19.6, dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`). Two throwaway qubes were created for it and removed afterwards:

| Name in the logs | Role |
|---|---|
| `rv3wfw-gw` | gateway qube from the `whonix-gateway-18` template, net qube `sys-firewall` |
| `rv3wfw-ws` | workstation qube from the `whonix-workstation-18` template, net qube `rv3wfw-gw` |

The workstation runs helper-scripts 3:52.6-1 and nftables 1.1.3-1, with IPv6 on by default
(`net.ipv6.conf.eth0.disable_ipv6 = 0`, a link-local address on eth0). The stock and fixed packages built below were
installed with `dpkg -i` in the running workstation in this order: stock, fix, stock again, fix again. Templates and
dom0 packages were not changed. A qrexec policy denied `qubes.UpdatesProxy` for both qubes during the run.

In each arm, [kit/ws-probe6.py](kit/ws-probe6.py) runs as the workstation's user account. It sends three IPv6 UDP
datagrams to ff02::1 and three to the gateway's link-local address, and it pings ff02::1. It also sends one IPv4 UDP
datagram as a control and opens one IPv6 TCP connection to the gateway. It runs twice, once with an empty neighbor cache and once
with a static neighbor entry for the gateway, so that unicast IPv6 doesn't depend on neighbor discovery. Meanwhile
[kit/gw-sniff6.py](kit/gw-sniff6.py) logs, on a packet socket, every IPv6 packet that arrives on the gateway's
interface to the workstation. Netfilter isn't touched. [kit/arm.sh](kit/arm.sh) and [kit/ws-side.sh](kit/ws-side.sh)
drive one arm. [kit/live-r4.sh](kit/live-r4.sh) and [kit/run-all.sh](kit/run-all.sh) run them all.

Stock ([logs/live-1-stock.log](logs/live-1-stock.log)):

```
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): sent 3 datagrams (no local error)
IPv4 UDP to 10.137.0.24 port 9999 (control): send rejected locally: [Errno 1] Operation not permitted
07:46:54 vif575.0 IPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 UDP dport=9999 marker=yes
07:47:00 vif575.0 IPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 ICMPv6 echo-request
07:47:03 vif575.0 IPv6 fe80::216:3eff:fe5e:6c00 -> fe80::fcff:ffff:feff:ffff UDP dport=9999 marker=yes
sniffer: done, 27 IPv6 packets arrived
```

Fix ([logs/live-2-fix.log](logs/live-2-fix.log)):

```
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): send rejected locally: [Errno 1] Operation not permitted
IPv6 UDP to fe80::fcff:ffff:feff:ffff%eth0 port 9999 (gateway link-local): send rejected locally: [Errno 1] Operation not permitted
		icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } counter packets 6 bytes 432 accept
		meta l4proto != tcp counter packets 10 bytes 920 reject
sniffer: done, 14 IPv6 packets arrived
```

The 14 packets in the fix arm are neighbor solicitations and TCP SYNs to port 9050 only. With the stock package
installed again, the marked UDP datagrams and echo requests arrive again, 26 packets in all
([logs/live-3-stock-again.log](logs/live-3-stock-again.log)). With the fix installed again, the result matches the
first fix arm: 13 packets, counters 6 and 10 ([logs/live-4-fix-again.log](logs/live-4-fix-again.log)).

Normal use with the fix ([logs/live-5-fix-normal-use.log](logs/live-5-fix-normal-use.log), repeated in
[logs/live-5b-fix-normal-use-repeat.log](logs/live-5b-fix-normal-use-repeat.log)):

```
[rv3wfw-ws:user]$ curl --max-time 240 -sS https://check.torproject.org/api/ip; echo
{"IsTor":true,"IP":"<Tor exit address, in the log>"}
[rv3wfw-ws:user]$ curl --max-time 240 -sS -o /dev/null -w "%{http_code}\n" https://www.torproject.org/
200
[rv3wfw-gw:root]$ systemctl is-active tor@default; ...
active
```

In the first fix arm, the log ends 3 s after the normal-use `curl` started, with neither its output nor its exit
code. The fix-again arm and the two normal-use runs repeat the check, and they show the output.

Restricted modes, with the fix:

- `firewall_mode=timesync-fail-closed` ([logs/live-2-fix-timesync.log](logs/live-2-fix-timesync.log)): the firewall
  logs "Running in timesync-fail-closed mode", sdwdate succeeds (`first_success` at 07:51:16), and the firewall then
  logs "Running in full mode".
- `outgoing_allow_ip_list=198.51.100.1` ([logs/live-2b-fix-iplist.log](logs/live-2b-fix-iplist.log), stock in
  [logs/live-1b-stock-iplist.log](logs/live-1b-stock-iplist.log)): 0 probe packets arrive on the gateway on both
  builds. The neighbor discovery accept counted 0 in this mode, so the live run doesn't show outgoing neighbor
  discovery being used here. Only the generated ruleset shows the rule.

Not covered live: whether IPv6 traffic would pass the gateway (the gateway's own firewall is outside this change), and
the `firewall_allow_udp=true` and tunnel modes, whose generated rulesets are byte-identical before and after.

[logs/live-setup.log](logs/live-setup.log) has the setup, and [kit/cleanup-r4.sh](kit/cleanup-r4.sh) removed the
qubes and the policy afterwards.

## Dry-run suite and generated rulesets

All of this ran in the Debian 13 container of [ci/Containerfile](ci/Containerfile), driven by
[ci/r4-verify.sh](ci/r4-verify.sh). The full output is in [logs/ci-results.txt](logs/ci-results.txt).

- `tests/test_firewall_dry_run.sh` runs as CI runs it, through [ci/run-suite.sh](ci/run-suite.sh). It gives 95
  passed, 0 failed on master and on each commit: [base](logs/suite-base.log), [n1](logs/suite-n1.log),
  [n2](logs/suite-n2.log), [n3](logs/suite-n3.log). `tests/test_reloadfirewall_errexit.sh` exits 0 on each.
- The new order check fails, with 94 passed and 1 failed, in six mutated copies of the final tree:

  | Mutation | Log |
  |---|---|
  | fix reverted, tests kept | [suite-reverted.log](logs/suite-reverted.log) |
  | the two rules swapped | [suite-swapped.log](logs/suite-swapped.log) |
  | both moved below the full-mode accept | [suite-below-accept.log](logs/suite-below-accept.log) |
  | neighbor discovery verdict set to drop | [suite-nd-drop.log](logs/suite-nd-drop.log) |
  | `nd-neighbor-advert` removed | [suite-nd-no-advert.log](logs/suite-nd-no-advert.log) |
  | the five-type list | [suite-nd-five.log](logs/suite-nd-five.log) |

- Workstation rulesets for each mode, generated with `--dry-run` ([ci/ws-modes.sh](ci/ws-modes.sh)), all pass
  `nft --check`. The full, timesync-fail-closed and outgoing_allow_ip_list rulesets differ from master by the two
  lines above. The allow-udp and tunnel rulesets are identical ([rulesets/](rulesets/)). The tracked
  `test-output/new/` files match the generated ones, apart from container user IDs.

## Packages

`dpkg-buildpackage -b -us -uc` of master and of the final tree ([ci/build-debs.sh](ci/build-debs.sh)) both give
`whonix-firewall 3:19.6-1`. They differ only in `/usr/bin/whonix-workstation-firewall`: sha256 `45af2b0d...` stock,
`c3f1557e...` fixed ([build/sums-stock.txt](build/sums-stock.txt), [build/sums-fix.txt](build/sums-fix.txt)).
These are the packages installed in the live run.

Written with AI assistance: an AI model wrote the patch, the tests and this page, and ran every test shown here.

<!-- models: Whonix/whonix-firewall#22 -->
## Models used for each step of Whonix/whonix-firewall#22

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (session 'Deep audit h12 networking, firewall & Whonix', 1 Dec; RESUBMIT-ATTRIB, copied from #21) |
| verification | Gemini 4 Carbon (lane L5b, 13 Dec proof, RESUBMIT-ATTRIB); Claude Opus 5.5 (this lane: dry-run suite per commit, six mutation arms, per-mode rulesets, package builds, live run on Qubes OS 4.3.2 on 16 Dec; transcript out.jsonl, every assistant message claude-opus-5-5) |
| code | Claude Opus 5.5 (this lane, all three commits written in this lane's sessions; the original ce33b36f had no recorded author, RESUBMIT-ATTRIB patch: unknown, so none of it was kept) |
| review | earlier review of ce33b36f: unknown (RESUBMIT-ATTRIB review: none recorded), GPT 6.3 Astra, council RESUBMIT-V3-Whonix-whonix-firewall-PR-22: round 1 plan (blocking 3), round 2 patch (blocking 3), round 3 shape (shrink 1), round 4 shape on tree 935a8d0e (ship), GPT 6.3 Astra, council RESUBMIT-V3-Whonix-whonix-firewall-PR-22-body round 1: cut-only prose round and reader test on body and title (clean) |
| text | PR body: Claude Opus 5.5 in the clean-context prose_writer.py session (writer model claude-opus-5-5), from FACTS.md, the final diff and merged PRs #10, #9, #8; template checklists removed and the disclosure sentence added by Claude Opus 5.5 (this lane); cuts by GPT 6.3 Astra taken as is. Commit messages and title: Claude Opus 5.5 (this lane). Proof README: Claude Opus 5.5 (this lane). Earlier body (being replaced): Gemini 4 Carbon and Gemini 4 Neon (RESUBMIT-ATTRIB). |
| kind judgement | [bug:low] kept from the earlier record; the judging model is not recorded (RESUBMIT-ATTRIB has no step); re-checked by Claude Opus 5.5 in this lane: no security claim, packets were shown arriving on the gateway's interface only |
<!-- /models: Whonix/whonix-firewall#22 -->
