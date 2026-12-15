# Fact list for the #11352 reply, the proof README and the counts-page update

Written before the texts (description skill D1.1). Version of 15 Dec 2026, after ryrona2 answered our comment.
Every count was recounted in this session from the raw run files (`recount.py`, output in RECOUNT.txt: 77 runs,
0 mismatches against runs.md, 0 problems), and every code line was read again in the pinned sources.
Placement: V = visible in the reply, P = proof page only, X = dropped. The reply carries no run count; "V, result
only" means the reply states the outcome and the proof page holds the numbers.

## The thread (anonymous API, 2026-12-15T09:35Z)

Issue open, not locked, 11 comments, labels `P: default`, `needs diagnosis`, `C: networking`, `affects-4.3`. No
maintainer has commented. The reporter (emanruse) wrote on 14 Dec 07:30Z that they refuse to discuss with machines.

- T1, the question (ryrona2, 14 Dec 05:12Z, comment 7688352715): can traffic leak while sys-firewall starts up or
  shuts down: is the firewall service started before any follow-up qube, and are all qubes using sys-firewall shut
  down before the service stops, even in corner cases? If that is leak safe, fail open or closed doesn't matter much.
- T2, our comment 7695607994 (14 Dec 10:31Z, edited 11:39Z, body sha256 85ddc414..., unchanged since): nothing
  forbidden got through while the firewall qube shut down (10 runs) or started normally (2 runs); with a failed
  start (6 runs, broken Python import) every forbidden packet got through, because `qubes-network` doesn't require
  `qubes-firewall`; "That's the fail-closed request #2248; no connected qube can cause that failure." It links the
  counts page at commit fbb956ee.
- T3, what T2 got wrong or left out. Its runs kept the client running: the firewall qube was shut down with
  `qvm-shutdown --force` and started again under it. So it never started a qube while its firewall qube was still
  booting, which is the first order T1 asks about. It didn't say which orders dom0 enforces. And "no connected qube
  can cause that failure" was never shown.
- T4, the answer to T2 (ryrona2, 15 Dec 08:30Z, comment 7728618887, no quote): "Okay, so you mean the systemd
  startup sequence ended with a failure, yet follow-up qubes were launched. I am leaning very strongly towards all
  data-forwarding should be blocked by default. That seems like the only safe behavior. People rely on the firewall
  functionality never leaking. A single leak, such as one caused by a bug or corner-case, can put an activist in
  real danger for their life or freedom."
- T5: QubesOS/qubes-issues#2248, "firewall on-failure lockdown mode", is open (adrelanos, 2016; labels `security`,
  `help wanted`, `C: core`). It asks to keep the network from coming up when a firewall service fails.
- T6 (P): QubesOS/qubes-issues#9238 (marmarek, May 2024, closed as completed): `qubes-firewall` failed to start in
  Arch-based qubes because a Python module was missing. A real start failure of the kind the test injects.
- T7 (thread re-read 2026-12-15T13:2xZ, anonymous API: open, not locked, same labels, 12 comments): andrewdavidwong
  (author_association MEMBER, Qubes team) answered ryrona2 at 12:30:36Z (comment 7734980171). He quotes their
  "People rely on the firewall functionality never leaking." and the docs: "Firewalling in Qubes is not intended to
  be a leak-prevention mechanism." (https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#the-role-of-the-firewall).
  The same page says the firewall and an empty net qube "can fully protect against" unintentional leaks by
  non-malicious software (its type 3), and neither is guaranteed against intentional leaks or sniffing (types 1
  and 2). The comment isn't addressed to us.
- T8 (thread re-read 2026-12-15T14:52Z: open, not locked, 13 comments): emanruse answered andrewdavidwong at
  13:27:50Z (comment 7736553689, body sha256 2d3ad92b...). They say the short quote gives the false impression that
  the firewall may leak, cite the type-3 sentence, argue that "the firewall should not leak (given proper rules)",
  suggest rewording the docs sentence and ask him whether an issue is open about it. Not addressed to us; about the
  docs page. It is now the last comment. T2, T4 and T7 still have their pinned sha256.

## Code (pinned: qubes-core-agent-linux v4.3.48 e1cf5585, qubes-core-admin v4.3.53 16d5a733, qubes-core-admin-client v4.3.36 57a4b6c6)

- C1 (V): dom0 starts a qube's net qube only if that net qube isn't running, and a booting net qube counts as running
  (qubesvm.py#L1453-L1460, is_running #L2501-L2526). So a qube can start while its firewall qube still boots. When
  dom0 itself starts the net qube for a qube, it waits until that start has finished (`await self.netvm.start`).
- C2 (V): dom0 refuses a plain shutdown of a net qube while connected qubes other than preloaded disposables run
  (net.py#L411-L431). With force it detaches nothing first; connected qubes are detached after the net qube halted
  (net.py#L313-L330). The check runs only when dom0 shuts the net qube down (qubesvm.py#L1660-L1663).
- C3 (V): `qvm-shutdown --all` without `--exclude` sets force (qvm_shutdown.py#L77); dom0 runs
  `qvm-shutdown -q --all --wait` at system shutdown (qubes-core.service#L13). A poweroff inside the firewall qube never
  reaches dom0's check.
- C4 (V): `qubes-firewall.service` is ordered before `qubes-network.service` (#L5) and is `Type=notify-reload` (#L8).
  The daemon reports ready only after `init()` created `table ip qubes-firewall` and `table ip6 qubes-firewall`, whose
  `forward` chain has `policy drop` (firewall.py#L350-L354, #L650-L680). `qubes-network` then sets `ip_forward`
  (network-proxy-setup.sh#L19) and, with an IPv6 gateway, IPv6 forwarding (#L21-L24).
- C5 (V): `qubes-network.service` has no `Requires=` on `qubes-firewall` (qubes-network.service#L1-L14). After a failed
  start forwarding still comes on and only the base table applies, whose `forward` chain has `policy accept`
  (qubes-ipv4.nft#L22-L28; its `input` chain drops). systemd restarts the daemon after 5 s
  (qubes-firewall.service#L10-L11). Open request: T5.
- C6 (V): at shutdown systemd stops `qubes-network` first; its stop script sets IPv4 and IPv6 forwarding to 0
  (network-proxy-stop.sh#L3-L7); only then does the daemon delete its tables (`cleanup()`, firewall.py#L682-L687).
- C7 (V): the daemon deletes its tables when its main loop ends (`cleanup()` at firewall.py#L405, #L682-L687). The
  loop ends after SIGTERM (the handler at #L696 sets `terminate_requested`, tested at #L363) or when `read_watch()`
  returns `None` (#L389-L390). The unit sets no `KillSignal`, so `systemctl stop` and `restart qubes-firewall` send
  SIGTERM and remove filtering while forwarding stays on (this issue). A crash or SIGKILL leaves the tables (no
  try/finally, #L690-L698; rows 11 and 12). Corrected on 15 Dec after round 9: the earlier "only after SIGTERM" left
  out the watch exit.
- C8 (P): on a net qube change of a running qube dom0 attaches the interface first and writes the rules after it
  (net.py#L649-L655). A firewall qube that never served the qube has no chain for it, so `policy drop` applies.
  Nothing removes a qube's chain when it leaves. For an address that already has a chain, the daemon builds the new
  rules first, resolving host names (`prepare_rules`, firewall.py#L634), and only then replaces the chain in one nft
  transaction (#L635, #L603-L617). Until then the old chain applies. The daemon handles one qube at a time
  (#L359-L402).
- C9 (P): dom0 writes a starting qube's rules into its net qube's QubesDB before the qube's interface exists
  (net.py#L767-L775).

## Main runs (bare-metal Qubes OS 4.3.2, stock packages, 77 runs, one machine)

Setup: dom0 qubes-core-dom0 4.3.53-1.fc41, `rpm -V` clean; qubes from a clone of fedora-44-xfce with
qubes-core-agent 4.3.48-1.fc44 (`rpm -V` clean apart from the proxy config), probe unit added; KSM off; no IPv6.
The client sends every 20 ms: one UDP packet its rules allow, one UDP packet to each of two blocked hosts, and a
TCP SYN to a blocked host every fifth round, each on a new socket. The firewall qube's net qube records what arrives.
Counts are blocked packets that got through: UDP .77 / UDP .78 / TCP SYN.

- R1 (V, result only; counts P): 20 start-up runs, all 0 / 0 / 0. In 16 dom0 got the qube's start request while the
  firewall qube was booting (state Transient), 0.12-20.15 s before `qubes-network` finished there: 7 app-qube
  firewall, 4 named disposable firewall, 5 with the firewall start stretched to 15 s by a `qubes-firewall.d` hook. In
  those 5 the firewall qube's interface to the client had received 833-1939 packets over 5.1-11.8 s while
  `ip_forward` was 0 and `qubes-network` inactive. In the other 4 the request came 1.14-5.13 s after
  `qubes-network` had finished. Timing limit: in the 15 runs where the request came more than 0.5 s early, no
  packet reached the upstream qube from the request until 0.5 s before `qubes-network` finished. The qubes' clocks
  differ by up to about 0.2 s, so the page gives no finer timing than that.
- R2 (V, result only; counts P): 23 stops with the client connected and sending, all 0 / 0 / 0: 8 `qvm-shutdown
  --force` (allowed traffic stopped 0.51-0.59 s after the request), 5 poweroffs inside (0.57-0.66 s), 5 `qvm-kill`
  (0.09-0.14 s), 5 with client and firewall qube forced in one call (0.51-0.60 s).
- R3 (P): plain `qvm-shutdown` of the firewall qube with the client running: refused (rc=1), both kept running.
- R4 (P): 18 restarts of the firewall qube with the client running (after the 8 + 5 + 5 single stops): 0 / 0 / 0.
- R5 (P): 7 starts of the client while the firewall qube was shutting down: 6 failed (3 libxl errors, 3 "Got empty
  response from qubesd") and sent nothing; in 1 dom0 started the firewall qube again first: 0 / 0 / 0. In 3 more
  runs of that batch the firewall qube had already halted, dom0 started it first: 0 / 0 / 0.
- R6 (V: what happened and that the failure was injected; counts P): `qubes-firewall` made to fail by an injected
  `import qubesdb` failure. In both runs the client was started while the firewall qube booted, and both `qvm-start`
  calls returned 0. Failing once: `qubes-network` finished 0.07 s after the failed start (its setup script turns
  forwarding on before it finishes; the journal times the finish, not the switch), the restarted daemon reported
  ready 5.2 s after that finish, and the client's blocked packets passed for the 2.7 s it was already sending: 133 / 133 / 27.
  Failing on every start: 1768 / 1768 / 353, every blocked packet; no `qubes-firewall` table at the end.
- R7 (P): `systemctl restart qubes-firewall` 5 times: 15 / 15 / 5 (3 / 3 / 1 per restart, each burst about 40 ms).
- R8 (P): 3 SIGKILLs of the daemon: 0 / 0 / 0, tables stayed. A malformed local rule that made the daemon crash with a
  ValueError on each start for about 30 s: 0 / 0 / 0, tables stayed. 10 reloads: 0 / 0 / 0.
- R9 (P): net qube of the running client changed to a firewall qube that never served it: 5 runs, 0 / 0 / 0.
- R10 (P): net qube changed back to a firewall qube that still held the client's old accept-all chain: 10 runs,
  0 / 0 / 0 after the change. Scope: the new rules had IP addresses only and that firewall qube was idle. Rules with
  host names and a busy daemon were not run here (see C8); that case is handled as its own report.
- R11 (P): 2 runs with the client sending odd traffic for 40 s (311,404 and 314,960 raw IP packets with protocol
  numbers other than 6 and 17, 490,400 and 496,000 UDP datagrams to random ports (stress.py counts sends, two per
  port, not distinct flows), odd TCP flags, fragments, spoofed sources, malformed DNS, raw frames) while its rules switched
  6 times: the daemon kept the same process (MainPID 1905, NRestarts 10 before and after) and logged nothing.
  (The earlier texts said 7 switches; the seventh came after the traffic had ended.) Blocked UDP .77 probe packets per
  phase (phases.txt, E1-stress-1): rules open 164, stress start with the rules still open 985, open #1 0, open #2
  148, open #3 0; in the phases that begin with a switch back to strict: strict #1 12, strict #2 0, strict #3 12,
  final 6. E1-stress-2: open 163, 984, 0, 147, 7 (and 1 at "stress finished", still open); strict 12, 0, 13, 12.
  `rules_strict()` starts with `qvm-firewall reset` (run.sh lines 17-19), which allows everything for a moment;
  the arrivals were not timed against the switches, so the page gives row 16 no count. Row 15 (D2) has the same
  phase pattern before its switch back (11 to 25 in its strict phase), and 0 after the switch (RECOUNT s. 9).
- R13 (P): `sniff.py` is adapted from the earlier proof's sniffer (c890846c, tools/sniff.py): new payload prefix
  `O352`, per-second counts of other IPv4 packets, time stamp taken when the frame arrives. The earlier version is
  the one that ran next to tcpdump in the 29 runs.
- R12 (P): the firewall qube's console showed "Stopped qubes-network.service" before "Stopping
  qubes-firewall.service" in all 46 shutdowns of these tests.

## Second check (another bare-metal Qubes OS 4.3.2 machine, own scripts, run by another model)

dom0 qubes-core-dom0 4.3.53-1.fc41, Xen 4.19.6, KSM off. Raw logs recounted in this session.

- S1 (V: the reply names Debian 13; extent P): Debian 13 firewall qube from the debian-13-xfce template,
  qubes-core-agent-networking 4.3.47-1+deb13u1, systemd 257.13-1~deb13u1; its `firewall.py` has the same sha256 as
  the Fedora 44 one (1c7f00bc...), and the unit ordering is the same. One delayed start (hook stretches
  `qubes-firewall` by 12 s): the client's start request came 25.0 s before `qubes-network` finished; the firewall
  qube's interface to the client had received 2621 packets by the last sample with `ip_forward` 0; the first packet
  reached the net qube after that sample and was allowed; 0 / 0 / 0. Over both Debian 13 checks the net qube got 201
  allowed packets: 169 before the forced shutdown request (5 + 164 in debian-13-phases.txt) and 32 after it. One `qvm-shutdown --force` with the client sending: 0 / 0 / 0,
  allowed traffic stopped 0.64 s after the request, console order as on Fedora.
- S2 (V, one clause with its limit): IPv6 state only, no IPv6 packets sent: with the `ipv6` feature set on the
  firewall qube, its net qube and the client, the started Fedora 44 firewall qube had IPv4 and IPv6 forwarding on
  and `table ip6 qubes-firewall` with a `forward` chain of `policy drop`.
- S3 (X): the same session repeated Fedora 44 cases and ran net qube switches. Left off the page: they add no case
  to this question, and one of its poweroff samples had no client traffic flowing when it ran.

## Not run or not shown

IPv6 traffic. A real `qvm-shutdown --all` or system shutdown (the 5 forced-together stops take the same forced
path). A qube exhausting its firewall qube's memory. That no connected qube can make `qubes-firewall` fail: before it
reports ready the daemon reads nothing from connected qubes, and the odd-traffic runs show only what was tried.

## Models, from the transcripts

- Tests and code analysis of the main runs: Claude Opus 5.5 (346 assistant records over two sessions; one Gemini 4
  Neon record ran a read-only listing and wrote no file).
- Second check (Debian 13, IPv6 state) and the recount of the 77 runs: Gemini 4 Neon (all records of that lane).
- Text: Claude Fable 5.2 (this lane: 30 and 20 assistant records in the two earlier attempts, and this session).
- Council critics: taken from each round's session files; listed in SUMMARY.md.
