# Facts for the body of QubesOS/qubes-core-agent-linux#704 (revision, 16 Dec 2026)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux) from the final series (commits `34ca3d37`, `2e5c5bd1`,
`e45d1016`, tree `3e2c1a38`, whose firewall.py lines this lane wrote again on 16 Dec 06:21Z, see DECISION.md), the live
logs of the run for this tree and the CI logs. The facts are those of the earlier tree `d043d638`: the behaviour, the tests
and the results didn't change: the live run was repeated for this tree on 16 Dec 06:30-06:45Z, and the decisive lines
below are verbatim from it (`logs/live/`); the one changed count is the Debian patched arm's 5000 (was 4900) bytes on 30000. Places: V visible, T the bold "Testing and verification" fold,
F a plain trace fold, X drop. PROOF_URL is the new proof page once published
(`proofs/QubesOS__qubes-core-agent-linux__704-conntrack/README.md`).

Title: `firewall: fix port-range check and portless conntrack drop [sec:mid]` (unchanged; the subject of the fix commit).

## Security grounds (V, first lines)

- Attacker: a compromised qube. It controls its own network traffic and keeps the connections it opened.
- Boundary: its net qube (the firewall qube) enforces the qube's firewall rules outside the qube; when the user tightens
  them, connections the new rules block should stop.
- Precondition: the user tightens the rules of a running qube (`qvm-firewall` or the GUI) while the qube has such
  connections open: to a port inside a blocked range, or without a port (ICMP, GRE, ESP).
- Shown: on bare-metal Qubes OS 4.3.2 with qubes-core-agent 4.3.48, after `drop proto=tcp dstports=2000-20000` the server still
  got 5000 bytes in 10 seconds on an old connection to port 18080, and a running ping kept its replies after
  `drop proto=icmp`; with this change both stopped, on Fedora 44 and Debian 13 firewall qubes.

## What goes wrong and the change (V)

- The forward chain accepts established traffic before any per-qube rule, so qubes-firewall deletes the conntrack entries of
  connections that the new rules block. It compares the bounds of a port range as strings, so a connection to port 18080 does
  not match 2000-20000. And it skips entries without a destination port, so ICMP, GRE and ESP flows keep going.
- The change: compare the bounds as numbers; keep entries without a port and handle them the way the nft rules do: port and
  DNS rules never match them, an `icmp` rule also covers ICMPv6, and a rule's ICMP type must match the entry's; take the
  destination from the original direction; delete ICMP entries by type and protocols that conntrack lists as "unknown" by
  number.
- Why the ICMP type (one clause, a maintainer would ask): otherwise `drop proto=icmp icmptype=13` would also cut a running
  ping, and `drop proto=icmp icmptype=8` would not.
- Commits: the first only carries the ICMP type next to the port and reads the fields of the original direction (no
  behaviour change), the second is the fix, the third has the tests; each passes the repository's tests on its own.
- Last line: `Fixes QubesOS/qubes-issues#11321`.

## Testing and verification (T, three to five sentences)

- Where: bare-metal Qubes OS 4.3.2, a client behind a new firewall qube for each arm, with a TCP connection to port 18080,
  one to port 30000 and a ping running while dom0 changes the client's rules. Fedora 44 firewall qubes ran the stock
  4.3.48 package, an RPM built from v4.3.48 plus this series, and the same build with the fix commit reverted; Debian 13
  ran the stock file, this series' `firewall.py` and the reverted one copied over the packaged file (no .deb built).
- Before and after: with the stock and the reverted file the old 18080 connection and the ping kept going after every
  change; with this series the 18080 connection stopped under the range rule, the ping kept going under
  `drop proto=icmp icmptype=13` and stopped under `icmptype=8` and under `drop proto=icmp`.
- Normal use: the allowed connection to port 30000 kept going in every arm, and after `qvm-firewall reset` a new
  connection and a new ping worked; qubes-firewall logged no error.
- Unit tests: three new tests in the existing `TestNftablesWorker` fail by assertion on main and with the fix reverted, and
  pass with it (38 tests); DNS rules, GRE, ESP, "unknown" protocols and IPv6 are covered by these unit tests only.
- Proof page: PROOF_URL

## Decisive lines (F, two short folds; verbatim from `logs/live/run-fedora-stock.log` and `run-fedora-patched.log`)

Stock 4.3.48:
```
### step 1: drop tcp 2000-20000 and drop icmp type 13 (ping uses type 8)
server bytes on the old connection to port 18080: 5000
server bytes on the old connection to port 30000: 5000
ping replies (ping1): 48
### step 2: drop icmp type 8 instead of type 13
ping replies (ping1): 48
### step 3: reset, a new ping, then drop all icmp
ping replies (ping2): 48
```

With this series:
```
### step 1: drop tcp 2000-20000 and drop icmp type 13 (ping uses type 8)
server bytes on the old connection to port 18080: 0
server bytes on the old connection to port 30000: 5000
ping replies (ping1): 48
### step 2: drop icmp type 8 instead of type 13
ping replies (ping1): 0
### step 3: reset, a new ping, then drop all icmp
ping replies (ping2): 0
```

Each count covers 4 to 14 seconds after the change. The client sends 100 bytes every 0.2 s on each connection and pings
every 0.2 s.

## Drop (X)

The posted head's DNS-matching changes and validation helpers (gone), the first faulty run, KSM (the host had it off; the
proof page says so), lab qube names, the council rounds, the earlier lane.

## Model record (for the proof page and the disclosure; added by the lane, not by the writer)

| Step | Model | Source |
|---|---|---|
| finding | Gemini 4 Carbon | RESUBMIT-ATTRIB/attribution.json |
| first patch (replaced) | Gemini 4 Carbon | attribution.json |
| this patch (every firewall.py line) | Claude Opus 5.5, lane RESUBMIT-V3-core-agent-linux, 16 Dec 06:21-06:23Z | this lane's transcript (out.jsonl of the session started 06:16:55Z) |
| tests and commit messages | Claude Opus 5.5, this lane, 16 Dec 01:16Z (messages of commits 1 and 2 adjusted 06:21Z) | this lane |
| builds, live runs, CI | Claude Opus 5.5 | this lane |
| review | GPT 6.3 Astra (RV3CAL-704-OWN round 1, shape on this tree; RV3CAL-704 rounds 1-3 and RCAL-704 rounds 1-2 on the earlier tree with the same behaviour and tests) | council records |
| text | Claude Opus 5.5 (prose_writer), cut rounds by GPT 6.3 Astra | RV3CAL-704-PROSE |
