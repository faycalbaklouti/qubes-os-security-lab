# Facts for the body of QubesOS/qubes-core-agent-linux#711

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux-2), 16 Dec 2026, from the final diff (commit d11c2dec,
tree 326210b1) and the proof folder. Place: V visible, T bold Testing and verification fold, F plain fold with
decisive lines, P proof page only. The proof page link is written PROOF_URL.

## What breaks (V)
- A client qube keeps sending DNS queries to the old DNS server after its net qube switches to another one. This
  affects every UDP socket and TCP connection that already sent to a Qubes DNS address (10.139.1.1 or 10.139.1.2).
- The same happens when the net qube is left with no DNS server and the new rules drop DNS: old sockets still reach
  the old server.
- Who: client qubes that keep a DNS socket open across a DNS change of their net qube, for example a resolver
  library or a long-running program. QubesOS/qubes-issues#11376.

## Cause (V)
- NAT rules apply only to new connections. qubes-setup-dnat-to-ns replaces the `dnat-dns` rules, but the conntrack
  entries of connections opened before the change keep their old mapping.

## The change (V)
- After the new rules are loaded, delete the UDP and TCP port 53 conntrack entries for the Qubes DNS addresses.
- Deleting them before the load would let a new query recreate the old mapping.
- nft now runs as a child process (subprocess.check_call) instead of replacing the script (os.execvp), so the
  deletion can run after it.
- conntrack's output is discarded and its status ignored, as conntrack_drop() in qubesagent/firewall.py does since
  commit d8fb3534 (it printed status lines into the journal, QubesOS/qubes-issues#9760).
- Limit (V, one sentence at most): a failing conntrack is not reported; the new rules are still loaded and the exit
  status is 0.

## Verification (T: three to five plain sentences)
- Bare-metal Qubes OS 4.3.2. RPMs built from v4.3.48 plus this commit, and a control build of v4.3.48 alone, each
  installed in a throwaway clone of fedora-44-xfce; the released 4.3.48-1.fc44 package as the third arm. The script is
  identical on v4.3.48, release4.3 and main.
- Chain client -> test net qube -> uplink qube with two stand-in DNS servers, OLD 192.0.2.53 and NEW 198.51.100.53.
  The client holds UDP sockets and TCP connections to both Qubes DNS addresses while the net qube's DNS changes from
  OLD to NEW and then to none.
- Released and control: the open UDP socket to the primary Qubes DNS address keeps reaching OLD (22 / 0 and 23 / 0
  queries OLD / NEW after the switch to NEW). With the commit it moves to NEW (0 / 23), and gets nothing with no DNS
  server (0 / 0). An open TCP connection to port 53 is reset by the new server; a new one works.
- Same result with NetworkManager as the trigger on Fedora 44 with SELinux enforcing (0 denials), and on a Debian 13
  net qube with a .deb built the same way.
- Still working: new sockets get answers after each change; other traffic unchanged; exit status 0 after a change
  and 100 when nothing changed; a failing nft gives status 1.
- `./run-tests` (35 tests) and CI's shellcheck line pass on main and on the commit.
- Not run: a Whonix gateway, IPv6 DNS servers. In the tested qubes net.netfilter.nf_conntrack_tcp_loose was 1; with 0
  an open TCP connection to an unchanged server would be cut too (P, logs/live/tcp-loose.log).
- Full logs: PROOF_URL

## Decisive lines (F, one fold per run, from logs/live/summary-tables.md)
Released package, UDP socket to the primary Qubes DNS address, queries OLD / NEW per phase (DNS=OLD, OLD+NEW, NEW,
none):
```
## dns-stock.log: package 4.3.48-1.fc44.noarch, script sha256 446823d3f5c3...
| UDP socket to the primary Qubes DNS address | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 replies=100 |
```
With the commit:
```
## dns-patched.log: package 4.3.48-1.rccal.pr711b.fc44.noarch, script sha256 aa458b951467...
| UDP socket to the primary Qubes DNS address | 15 / 0 | 21 / 0 | 0 / 23 | 0 / 0 | sent=86 replies=67 |
| TCP connection to the primary address, port 53 | 15 / 0 | 21 / 0 | 0 / 0 | 0 / 0 | sent=42 echoed=0 error=[Errno 104] Connection reset by peer |
```
Control build of v4.3.48:
```
## dns-control.log: package 4.3.48-1.rccal.base.fc44.noarch, script sha256 446823d3f5c3...
| UDP socket to the primary Qubes DNS address | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
```

## References (V, last lines)
- Fixes QubesOS/qubes-issues#11376

## Not for the body
- Model names, lane names, lab host names, dom0 boot ids, KSM state (no timing or memory claim).
- The posted head's history (mocked test, nft pipe): the body describes the code on the branch now.
