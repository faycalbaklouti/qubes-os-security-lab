# FACTS (D1) for Whonix/whonix-firewall#22 - input for the prose step, not the body

Written from the final diff (branch rework-3type, tree 935a8d0e49190ebb2a38e5c01f7e57108cf8bf2f, head
dbf0f906707fe71ace07a7fa6a7cec5f49a81bc7, base master 919cbd69 = tag 19.6-1) and the proof folder. Placement: V visible,
T bold "Testing and verification" fold, F plain trace folds, P proof page only, X drop.

Title: the PR title becomes the fix commit's subject plus the tag:
`workstation firewall: reject IPv6 non-TCP output too [bug:low]` (was
`workstation firewall: use meta l4proto != tcp in inet table [bug:low]`).

## Symptom (V; sentence 1 without code names)
- In its default full mode, the Whonix-Workstation firewall lets IPv6 UDP and ICMPv6 out, although it rejects IPv4
  traffic other than TCP. On a Qubes-Whonix 18 workstation, IPv6 UDP datagrams and ICMPv6 echo requests sent by an
  ordinary user process arrive on Whonix-Gateway's interface to the workstation (LIVE below).

## Who and when (V)
- Any Whonix-Workstation with IPv6 on its interface. A Qubes-Whonix 18 workstation has a link-local address on eth0
  out of the box (`disable_ipv6 = 0`). Full mode, no tunnel, `firewall_allow_udp` unset.

## Cause (V, one sentence)
- The output chain is in `table inet filter` and sees both families, but the rule meant to let only TCP leave is
  `ip protocol != tcp`, which matches IPv4 only, so IPv6 non-TCP packets reach the `counter accept` that follows.

## Change (V, behaviour terms)
- The reject becomes `meta l4proto != tcp`, which matches both families.
- Right before it, the three ICMPv6 neighbor discovery messages a host sends (router solicitation, neighbor
  solicitation, neighbor advertisement) are accepted, so IPv6 on the link to the gateway keeps working. Router
  advertisements and redirects are left out on purpose: RFC 4861 says "A host MUST NOT send Router Advertisement
  messages at any time" (section 6.2.4, https://www.rfc-editor.org/rfc/rfc4861#section-6.2.4) and "A host MUST NOT
  send Redirect messages" (section 8.3, https://www.rfc-editor.org/rfc/rfc4861#section-8.3). A workstation is a host,
  so the rule accepts no more than it needs. (The input chain and the gateway and host output chains use a five-type
  rule; this one is narrower on purpose.)
- The three generated example rulesets in `test-output/new/` change with the rule, as earlier rule commits did.
- Tests are in their own commits: commit 1 lets the existing check accept either form of the reject (passes before and
  after), commit 2 is the fix, commit 3 checks that the ND accept, the non-TCP reject and the full-mode accept come in
  that order and exactly as written.

## Behaviour beyond the fix (V, one or two sentences)
- With `firewall_mode=timesync-fail-closed` or `outgoing_allow_ip_list`, outgoing neighbor discovery used to reach the
  final reject and is now accepted; in timesync-fail-closed mode, IPv6 non-TCP from the sdwdate and systemcheck
  accounts is now rejected, as IPv4 non-TCP already was.
- `firewall_allow_udp=true` and tunnel mode generate byte-identical rulesets (P: logs/ci-results.txt, rulesets/).

## Why this design (F, or V if short)
- One family-independent rule instead of a second `ip6 nexthdr` rule; `meta l4proto` also looks past IPv6 extension
  headers.
- Without the ND accept, the new reject would drop the workstation's own neighbor solicitations and advertisements.

## Verification (T: three to five sentences; F: decisive lines only; P: everything)
- Dry-run suite as CI runs it (`tests/test_firewall_dry_run.sh` in a Debian 13 container): 95 passed, 0 failed on master
  and on each of the three commits. The new order check fails (94 passed, 1 failed) with the fix reverted, with the
  two rules swapped, with both moved below the full-mode accept, with the ND verdict changed to drop, with
  `nd-neighbor-advert` removed, and with the five-type list. P: logs/ci-results.txt, logs/suite-*.log.
- Workstation rulesets per mode, master vs fix, all pass `nft --check`: full, timesync-fail-closed and
  outgoing_allow_ip_list differ by the two lines; allow-udp and tunnel are identical. P: rulesets/, logs/ci-results.txt.
- `dpkg-buildpackage -b` of master and of the fix on Debian 13: 3:19.6-1 packages that differ only in
  `/usr/bin/whonix-workstation-firewall`. P: build/.
- Live run on Qubes OS 4.3.2: LIVE below. P: logs/live-*.log.

## LIVE (from logs/live-*.log; T: three sentences, F: the decisive lines below)
- Where: Qubes OS 4.3.2 running in a KVM virtual machine (qubes-core-dom0 4.3.53, Xen 4.19.6), a throwaway workstation qube from the
  whonix-workstation-18 template behind a throwaway gateway qube from whonix-gateway-18 (helper-scripts 3:52.6-1,
  nftables 1.1.3-1). The stock and fixed 3:19.6-1 packages built above were installed with `dpkg -i` in the running
  workstation, in the order stock, fix, stock again, fix again. Templates and dom0 unchanged; dom0 boot_id
  bc0c5942-3438-4f30-a797-90a308f0e0b7 (P only), 16 Dec 2026 07:28-07:55 UTC.
- Probe (`kit/ws-probe6.py`, run as the user account): three IPv6 UDP datagrams each to ff02::1 and to the gateway's
  link-local address, `ping -6 ff02::1%eth0`, an IPv4 UDP datagram (control), an IPv6 TCP connect to the gateway; once
  with an empty neighbor cache and once with a static neighbor entry. A packet socket on the gateway's interface to the
  workstation logs what arrives.
- Stock (19.6-1, script sha256 45af2b0d...): IPv6 UDP sent with no local error; on the gateway 27 IPv6 packets
  arrived, among them the 9 UDP datagrams with the marker and 4 ICMPv6 echo requests. IPv4 UDP rejected locally
  (`Operation not permitted`). Stock again: the same, 26 packets, UDP marker and echo requests again.
- Fix (script sha256 c3f1557e...): every IPv6 UDP send fails locally with `[Errno 1] Operation not permitted`; on the
  gateway only neighbor solicitations and TCP SYNs arrived (14 packets, no UDP, no echo request). Counters:
  `icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } counter packets 6 ... accept`,
  `meta l4proto != tcp counter packets 10 ... reject`. Fix again: the same (13 packets, counters 6 and 10).
- Normal use with the fix: `getent ahostsv4 check.torproject.org` resolves; `curl https://check.torproject.org/api/ip`
  gives `{"IsTor":true,...}`; `https://www.torproject.org/` answers 200; the gateway's tor@default is active (run twice,
  live-5-fix-normal-use.log and live-5b-fix-normal-use-repeat.log). Stock gave `IsTor:true` too (live-1-stock.log).
- timesync-fail-closed with the fix: opted in with a config file, the firewall logged "Running in timesync-fail-closed
  mode", sdwdate succeeded (first_success at 07:51:16) and the firewall then switched to "Running in full mode"
  (live-2-fix-timesync.log). Not run on stock (nothing to compare: the change there is only the ND accept).
- outgoing_allow_ip_list=198.51.100.1: on stock and with the fix, 0 probe packets arrived on the gateway (stock: the
  final reject; fix: the new reject, counter 10). The ND accept counted 0 there, so the live run shows no use of
  outgoing ND in that mode; only the dry-run rulesets show the rule there.
- Not shown live: IPv6 traffic passing the gateway (the gateway's own firewall is not part of this change), and the
  allow-udp and tunnel modes (dry-run identical).
- One trace cut: in the first fix arm the normal-use `curl` printed nothing because that `qvm-run` session ended 3 s
  after curl started; the fix-again arm and the two normal-use runs repeat it with output (P: live-2-fix.log).

Decisive lines for the trace folds (F):
```
# stock, workstation (user)
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): sent 3 datagrams (no local error)
# stock, gateway interface to the workstation
07:46:54 vif575.0 IPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 UDP dport=9999 marker=yes
07:47:00 vif575.0 IPv6 fe80::216:3eff:fe5e:6c00 -> ff02::1 ICMPv6 echo-request
sniffer: done, 27 IPv6 packets arrived

# fix, workstation (user)
IPv6 UDP to ff02::1%eth0 port 9999 (all-nodes multicast): send rejected locally: [Errno 1] Operation not permitted
  icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } counter packets 6 bytes 432 accept
  meta l4proto != tcp counter packets 10 bytes 920 reject
# fix, gateway: only nd-neighbor-solicit and TCP dport=9050 lines
sniffer: done, 14 IPv6 packets arrived

# fix, normal use
{"IsTor":true,"IP":"<Tor exit address, in the log>"}
200
```
(Interface and lab names may be replaced by role names in the body: vif575.0 -> the gateway's interface to the
workstation.)

## Limits (V at most one sentence)
- The packets were seen arriving on the gateway's interface to the workstation; nothing here shows them going past the
  gateway.

## Kind
- `[bug:low]`, unchanged: defense in depth, no security claim.

## References and trailer
- `Fixes #21` (our issue, Whonix/whonix-firewall#21).
- Proof: PROOF_URL (proof-for-publish/Whonix__whonix-firewall__22-rework).
- The disclosure sentence is added by the author from the records after the prose round, not by the writer.
