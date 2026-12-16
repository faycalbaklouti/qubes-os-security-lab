# Facts for mirage/qubes-mirage-firewall#238 (rewrite of our own open issue)

Title (as it should read): A specialtarget=dns rule with proto=udp or proto=tcp lets a client qube send to any address and port [sec:mid]

The issue keeps two numbered points, because palainp refers to "the first point in #238" and "the second point in issue #238" in his PR #243. Keep the numbering: point 1 and point 2.

Repository form: this repository has no issue template. Write plain paragraphs like the examples, no headings needed; at most a short numbered list for the two points and one fold for the trace.

## Point 1 (the security point)

- Security grounds (first lines): the attacker is a compromised client qube (for example malware in an AppVM) behind the Mirage firewall, whose user restricted it with `accept specialtarget=dns proto=udp` (or `proto=tcp`) followed by `drop`. The boundary crossed is the qube's firewall policy set in dom0 with `qvm-firewall`, which the Mirage firewall enforces: the qube can send UDP (or TCP) to any address and port. Precondition: a DNS rule that carries `proto=`; the default rules don't have one, so only users who add such a rule are affected. Shown: on bare-metal Qubes OS 4.3.2, current main forwarded UDP to 198.51.100.7:9999 and 198.51.100.7:53 and TCP SYNs to 198.51.100.7:80, past the drop rule.
- What the user sees: with the rules `accept specialtarget=dns proto=udp` then `drop`, UDP to any address and port still leaves the firewall. With `proto=tcp`, TCP to any address and port leaves. DNS itself still works.
- Who hits it: users of the Mirage firewall who limit a qube to DNS with a rule that includes `proto=`.
- Steps a maintainer can paste (dom0, then the client qube, then the net qube):
  1. `qvm-firewall <client> reset`
  2. `qvm-firewall <client> del --rule-no 0`
  3. `qvm-firewall <client> add accept specialtarget=dns proto=udp`
  4. `qvm-firewall <client> add drop`
  5. In the net qube: `sudo tcpdump -nn -i <vif of the mirage firewall> udp port 9999`
  6. In the client qube, send one UDP packet to an outside address, for example in bash: `echo test > /dev/udp/198.51.100.7/9999` (my run used a small Python probe that does the same; the earlier nested run used this tcpdump command).
- Expected (observation of the documented meaning): only DNS to the Qubes DNS addresses on port 53 leaves the firewall; the packet to 198.51.100.7:9999 is dropped.
- Actual (observed): the packet to 198.51.100.7:9999 leaves the firewall (the test echo server on that address answered).
- Cause pointer (one permalink): in `matches_proto`, a rule with `proto=` takes the `Some rule_proto, _` branch, which checks only the protocol and ports and never `specialtarget`: https://github.com/mirage/qubes-mirage-firewall/blob/80bdb88499771ed74fbeae001f24b58643a2acbb/rules.ml#L36-L41
- Workaround: use `accept specialtarget=dns` without `proto=`; it already means UDP and TCP port 53 to the Qubes DNS addresses only.
- Affected: current main (`80bdb884`, 13 Dec 2026) and the earlier base `1c582c82`.
- Fix: palainp's open PR #243 (not ours). On 13 Dec I tested it on bare-metal Qubes OS 4.3.2 and posted the result there: with #243 only DNS to the Qubes DNS addresses on port 53 leaves the firewall, for both `proto=udp` and `proto=tcp`; normal rules behave as on main.
- Proof page (results table, all raw logs): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/mirage__qubes-mirage-firewall__243-244/243.md
- Decisive lines for one fold (verbatim from the raw logs on that page; the capture is the net qube's sniffer on the firewall's vif, the probe lines are the client's results):

main `80bdb884`, rules `accept proto=udp specialtarget=dns`, `drop`:
```
vif411.0 UDP 10.137.0.7:21252 > 198.51.100.7:9999 payload=b'A-ext-9999'
vif411.0 UDP 10.137.0.7:12203 > 198.51.100.7:53 payload=b'A-ext-53'
udp:198.51.100.7:9999:A-ext-9999         -> reply b'echo:A-ext-9999'
```
#243 `9a2b99ed`, same rules:
```
dnsudp:10.139.1.1:example.com            -> reply 198.51.100.7
udp:198.51.100.7:9999:A-ext-9999         -> no reply (TimeoutError)
udp:198.51.100.7:53:A-ext-53             -> no reply (TimeoutError)
```

## Point 2 (not part of #243)

- What happens: traffic from one client qube to another client qube behind the same Mirage firewall is checked only against the sending qube's rules. With the default rules (`accept`), it is forwarded.
- Linux sys-firewall differs: the Qubes docs say "Normally any networking traffic between qubes is prohibited for security reasons" (https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#enabling-networking-between-two-qubes).
- Status: palainp wrote in #243 that this should probably be denied unless the user adds a rule for it, and that it needs a separate PR because it changes behaviour for users. Not tested in the #243 run.
- Drop from the old body: the line "Item 2 is not a bug". It contradicts the maintainer's view in #243.

## Ending

- Last line: `Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.`

## Leave out

The old nested-lab trace, the 21 dune scenarios, the reference patch and advisory links (the fix is #243 now), the unikernel hashes, the sha256 note, the bare-metal idle-CPU follow-up (already in a comment), lab qube names.
