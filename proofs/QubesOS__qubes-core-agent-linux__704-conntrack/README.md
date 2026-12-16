# Blocked connections stay open after a firewall change (QubesOS/qubes-core-agent-linux#704)

A compromised qube controls its own network traffic and can keep using connections it opened before the user tightened
its firewall rules: connections to ports in a blocked range, and connections without a port such as ICMP. Its net qube
enforces the rules and should cut such a connection when a rule blocks it. The runs below showed both cases on bare-metal
Qubes OS 4.3.2 with qubes-core-agent 4.3.48, and showed that the revised PR stops them while allowed connections stay.

The forward chain accepts established traffic before any per-qube rule, so qubes-firewall deletes the conntrack entries of
connections that the new rules block. It compares the bounds of a port range as strings, so a connection to port 18080
doesn't match 2000-20000, and it skips every entry without a destination port. The PR compares the bounds as numbers,
keeps entries without a port, matches a rule's ICMP type, and deletes such entries by type or protocol number.

## Result

Each arm starts a client behind a new firewall qube. The client keeps a TCP connection to port 18080, one to port 30000 and
a ping (ICMP echo, type 8) open to a server qube, while dom0 changes the client's rules with `qvm-firewall`. Each count covers
the 10 seconds from 4 to 14 seconds after a change.

| Firewall qube | 1: `drop proto=tcp dstports=2000-20000` and `drop proto=icmp icmptype=13`: bytes on the 18080 / 30000 connections, ping replies | 2: `drop proto=icmp icmptype=8` instead: ping replies | 3: reset, a new ping, then `drop proto=icmp`: ping replies |
|---|---|---|---|
| Fedora 44, qubes-core-agent 4.3.48 (stock) | 5000 / 5000, 48 | 48 | 48 |
| Fedora 44, v4.3.48 plus the PR | 0 / 5000, 48 | 0 | 0 |
| Fedora 44, the same build with the fix commit reverted | 5000 / 5000, 48 | 48 | 48 |
| Debian 13, as installed (stock) | 5000 / 5000, 48 | 48 | 48 |
| Debian 13, the PR's `firewall.py` | 0 / 5000, 49 | 0 | 0 |
| Debian 13, the reverted `firewall.py` | 5000 / 5000, 48 | 48 | 48 |

In every arm, after `qvm-firewall reset` a new connection to port 18080 opened and a new ping got 3 of 3 replies, and the
qubes-firewall service stayed active with no error in its journal. With the PR, the conntrack listing in the firewall qube
after step 1 still has the 30000 connection and the echo flow but not the 18080 connection, and after step 2 the echo flow
is gone too (`logs/live/run-fedora-patched.log`).

Two things in the logs are effects of the test, not of the PR. With the PR, a ping doesn't come back once the firewall
rejects it (steps 2 and 3), probably because `ping -w` exits on an error from the network (ping(8)). So the second ping
counts 0 after the last reset. And the old 18080 connection resumes after the reset, probably because the client keeps
retransmitting and nothing blocks it any more.

## How it ran

- Bare-metal Qubes OS 4.3.2, `qubes-core-dom0-4.3.53-1.fc41`, `xen-runtime-4.19.6-7.fc41`, kernel samepage merging off. The
  dom0 boot_id of the runs is in `logs/live/host-notes.txt`.
- Fedora: RPMs built with the repository's spec from v4.3.48 plus the PR's three commits (`qubes-core-agent*-4.3.48-1.rv3cal704own`),
  and from the same tree with the fix commit reverted (`...rv3cal704ownctl`), installed with `dnf upgrade` into clones of
  `fedora-44-xfce` (`logs/build/`, `logs/live/tpl-t704*.log`). `qubesagent/firewall.py` is the same on v4.3.48 and main.
- Debian: clones of `debian-13-xfce` with the PR's `firewall.py`, or the reverted one, copied over the packaged file; no .deb
  was built (`logs/live/tpl-d704*.log`). The packaged file is the same as Fedora's stock file (sha256 `1c7f00bc`).
- Each arm prints the sha256 of the firewall qube's `firewall.py` and stops if it isn't the expected one: `1c7f00bc` stock,
  `68fe42af` the PR, `09b1294f` with the fix reverted. The conntrack-tools versions are 1.4.9 (Fedora) and 1.4.8 (Debian).
- The server qube is a net qube without uplink; the firewall qube under test uses it as its net qube and runs
  qubes-firewall. Scripts: `scripts/rv3-704.sh` (one arm), `scripts/mktpl.sh` (one template), `scripts/run-all.sh`.
- This page names the qubes by role (client, firewall qube, server); the logs use the lab's own names for them.
- The runs in `logs/live/` are for the PR's current commits. Two earlier runs are kept in `logs/earlier/` and are not
  part of the result: the first had a fault in the script (it couldn't remove the first firewall qube, because the client
  still used it as its net qube, so every arm ran on the stock one); the second ran an earlier version of the same change
  (`logs/earlier/d043d638/`), with the same outcome in every arm.

## Repository checks

In a Fedora 44 image with CI's test job (`./run-tests`, then CI's shellcheck line): main 35 tests OK; the first commit 35 OK;
the fix commit 35 OK; the tests commit 38 OK. With only the new tests on main, and with the fix commit reverted on the final
branch, `test_011`, `test_012` and `test_013` fail by assertion. Shellcheck is clean on all of them (`logs/ci/`).

## Not covered

- DNS rules, GRE and ESP entries, protocols that conntrack lists as "unknown", and IPv6: unit tests only.
- A Debian package build: the Debian arms copy the file over the packaged one.

## Files

- `patch/`: the three commits.
- `logs/live/`: the six arms and the template logs; `logs/build/`: the RPM builds; `logs/ci/`: the repository checks;
  `logs/earlier/`: the two earlier runs.
- `scripts/`: what ran in dom0.

Models used: finding by Gemini 4 Carbon, first patch (replaced) by Gemini 4 Carbon, this patch, its tests and its commit messages by Claude Opus 5.5 (the patch written again on 16 Dec in a session with a kept transcript), package builds, live runs and repository checks by Claude Opus 5.5, review by GPT 6.3 Astra, text of this page and of the PR by Claude Opus 5.5.

Written with AI assistance: AI models did every step on this page, from the patch to the tests and the text, and no step was done by hand.

<!-- models: QubesOS/qubes-core-agent-linux#704 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#704

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json) |
| first patch replaced | Gemini 4 Carbon |
| patch | Claude Opus 5.5, lane RESUBMIT-V3-core-agent-linux: every firewall.py line written again in this lane's session of 16 Dec 2026 (started 06:16:55Z, commits 06:21-06:23Z; transcript out.jsonl on aws2), after the hold of the earlier tree d043d638 |
| tests and messages | Claude Opus 5.5, lane RESUBMIT-V3-core-agent-linux (tests 16 Dec 01:16Z, unchanged; messages of commits 1 and 2 adjusted 06:21Z) |
| verification | Claude Opus 5.5, lane RESUBMIT-V3-core-agent-linux (CI on every commit and both control arms 06:23-06:24Z; RPM builds 06:27Z; six live arms on bare-metal Qubes OS 4.3.2, perf2bm, 06:30-06:45Z) |
| review | GPT 6.3 Astra (RV3CAL-704-OWN round 1, shape on the shipped tree; RV3CAL-704 rounds 1-3 and RCAL-704 rounds 1-2 on the earlier tree with the same behaviour and tests) |
| text | Claude Opus 5.5 (prose_writer and this lane); cut and reader rounds by GPT 6.3 Astra; body unchanged by the hold fix except PROOF_URL |
<!-- /models: QubesOS/qubes-core-agent-linux#704 -->
