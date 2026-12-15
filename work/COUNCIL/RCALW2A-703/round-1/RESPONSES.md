# RCALW2A-703 round 1 (plan): responses

Author: Claude Opus 5.5. Valid critic: GPT 6.3 Astra; Gemini 4 Neon and Gemini 4 Carbon timed out (round
incomplete; the patch round runs with both families). Outcome codes as in the skill.

`git diff --shortstat origin/main` before (posted head 47c7d183, written by GPT 6.2 Astra): 17 files changed,
2924 insertions(+), 6 deletions(-). After (w2a-703, a91c5d30): 9 files changed, 493 insertions(+), 2 deletions(-),
of which qubesagent/connect_udp.py 246 lines, qubesagent/test_connect_udp.py 169, the man page 63, the rest
packaging (14) and README (3).

## Blocking

1. Sender lifetime and eviction changed without reason. Fixed partly. Kept: a sender gives its place up only after
   a second without a datagram; until then a new sender's datagram is dropped (Listener.forward). This stops a burst
   of new senders from replacing ones whose replies are still on the way. Dropped, with this reason: the 60-second
   idle expiry. Places are replaced oldest first, so an idle place is the first one a new sender gets; expiry frees
   nothing a new sender needs, and keeping the place keeps the source port in the target stable for a quiet peer.
   Sockets in the target stay bounded by --max-senders. Replies for an id the listener no longer has are dropped
   (Listener.replies looks the id up in the call's own table). Tests: test_11 (drop while the place is fresh,
   replacement after a second, and back), test_10 (routing).
2. 4096 associations and the descriptor limit. Fixed: service_main raises the soft RLIMIT_NOFILE to at least 4112,
   within the hard limit (systemd's default soft limit for services is 1024); a socket that cannot be opened is
   reported on stderr and its datagram dropped, instead of ending the call. Checked outside the patch: a scratch run
   with 4097 associations (4096 sockets, the next datagram dropped) and one with `ulimit -n 64` (error printed,
   service keeps running), recorded in the proof.
3. Call termination and ownership. Fixed: the Listener owns the call, its stream and its two tables; a new call gets
   new ones and closes the old stream. The reply thread reads until the stream ends (a connection reset, which
   qrexec-client-vm causes when it exits with unread input, counts as the end), reaps the call, and ends the program
   when the policy refused it (status 126 and no reply). After any other end, the next datagram starts a new call,
   at most one a second. Tests: test_12 (call ended; no new call within a second; a new call after it), test_13
   (refusal after one datagram: exit status 1 and the message). The reset case was found by test_13 failing once in
   three runs; ten runs in a row pass after the fix.
4. Wire contract. Fixed: one frame writer and one reader shared by both sides (frame(), read_frames()); network
   byte order; exact reads; zero-length datagrams; the 4-byte close payload; a length over 65507 ends the stream.
   Tests: test_02 (zero length, truncated, too long), test_01 (service argument), test_00 (two associations, two
   sockets, replies by id).
5. Performance evidence. Fixed in the verification plan: a WireGuard tunnel through qvm-connect-udp between two
   qubes with default qrexec buffers, a TCP bulk transfer inside it, throughput and TCP retransmissions, the posted
   Rust build as the comparison where its earlier RPMs are still on the lab hosts. Nothing is attributed to pacing
   alone.
6. Body and threads. Fixed: FACTS.md for the prose step (body written again from the final diff); one short reply
   to valpackett's review with the new measurement, which also answers the pacing question; the inline threads on
   the Rust files become outdated with the files.

## Non-blocking

- Command line, empty-qube default, loopback default, --bind, 32-bit ids, --max-senders, one call per listener, no
  source-address preservation: all kept.
- Module, console entry point and service stub: done; the stub is a three-line Python script, because a shell stub
  would need a second program in /usr/bin. One reply thread per call, independent of the sender count. No Rust
  build, CI, lockfile or test-runner change remains.
- Packaging: built as RPM and .deb (BUILD-OK for both); contents listed in the proof; the man page is covered by the
  existing wildcards (RPM `%{_mandir}/man1/qvm-*.1*`, Debian `usr/share/man/man1/qvm-*`); README lists the tool and
  the page.
- Manual: kept and reordered: description, options, policy rule, example, wire format last; no pacing, batching or
  buffer text.
- Tests and three arms, current main as well as the release build: the unit tests run on main and on the branch;
  the live run uses the 4.3.48 backport, whose changed lines are the same set (README.md left out, which v4.3.48
  lacks).
- "Preferred by the maintainers": fixed to "I favor Python because it answers the reviewer's concerns about size and
  pacing without new build dependencies"; nobody asked for Python.
- "Fastest ... 395 runs": fixed to "no receiving socket dropped a datagram in 395 runs of the Rust builds; the
  listener dropped some at high packet rates".
- "Far below that" and "eviction keeps that working": fixed to "the issue gives no traffic rates" and "a new source
  port takes another place".
- Plan sentence structure and the author line: internal.

## Decision

Option 2: the stdlib-only Python module with the man page, the one-second protection kept, the idle expiry dropped,
refusal ends the listener at once.
