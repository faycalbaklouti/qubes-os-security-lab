# Round-2 verification of lane e5: forum DNS and VPN guides, the re-recorded Trace 45, and the two fail-closed reference files

| | |
|---|---|
| **Reviewer** | `anthropic/claude-fable-5-2`, working as a skeptical verifier whose job is to refute or downgrade. |
| **What this document is** | The Fable half of the Round-2 verification. It checks `lane-e5-round2` against the eight findings (`F1` to `F8`), the severity ratings and the two side effects named in my Round-1 review (`verify-fable-e5/review.md`). It does not stand in for the `google/gemini-4-carbon` Round-2 verification, which I did not read and do not rely on. |
| **Date** | 2026-12-09 |
| **Reviewed** | `runs/expansion-20261209/lane-e5-round2/`: `reference/`, Trace 45 (`.txt` and `.cast`), `report.md`, `SUMMARY.md`, `advisories/`, `run_live_trace_forum_dns_vpn.sh`, `live/`, `logs/`, `tests/`. Read-only. |
| **Did the lane change during the review?** | No. All 4,399 files were hashed at 08:56 UTC and again at the end; the two lists are identical (`evidence/19`). |
| **Verdict** | **NEEDS-CHANGE, wording only.** The two reference files and Trace 45 pass. Before publishing, 21 exact text replacements in four documents are needed. No byte of a reference file has to change and no new live run is required. |

## 1. Verdict

**The two reference files do what Round 1 asked for.** I tried to break the new "forget only forwarded connections" logic in my own tests and could not.

**Trace 45 is intact.** The `.cast` is valid and carries the same text as the `.txt`, all 24 phase counts agree everywhere they are cited, and the lab help that was hidden in Round 1 is now shown in the trace.

**What still has to change is wording.** The live trace proves less than three sentences say, two "live checks" inside the trace could not work as tests, and one property of the VPN file is slower than "0 leaked packets" suggests. The exact old and new wording of every change is in Appendix A, and four diff files apply cleanly to the lane's current documents.

### The Round-1 items, one by one

| Round-1 item | Round-2 result | What supports it now |
|---|---|---|
| **F1.** Loaded into a running qube, existing connections kept leaving. | **Fixed.** | `sys-dns` file: live for one open UDP socket (`C0`, after-state only) and model before and after. VPN file: model before and after only. |
| **Side effect (a).** `conntrack -F` also forgot the VPN client's own connection. \| **Gone.** The qube's own connections are kept. \| Model only (the lane's `s23`; my `r23`, `r42`). The live check in the trace could not work (finding N2). |
| **Side effect (b).** What happens to an open TCP port-53 connection to the local resolver. | **No harm.** Such connections are kept. | Model only (the lane's `s16`; my `r40`). The live check in the trace could not work (finding N2). |
| **F2.** An invalid `VPN_IF` loaded nothing at all. \| **Fixed.** \| Model before and after, at qube start and at runtime. Live `D8`: the guard stays loaded and nothing leaks, but an earlier valid table was loaded too (finding N1). |
| **F3.** Instructions incomplete. | **Done.** All six points are in `report.md` section 4 and in the workarounds companion. | Text. One parenthesis is inaccurate (finding N6). |
| **F4.** Lab help not disclosed; lab not at "latest + security-testing". | **Done.** | Trace and script. Exceptions: one read-only command is not echoed (N4); "stock defaults" is not shown (N5). |
| **F5.** Sentences that said more than was shown. | **Done.** All nine points. | Text against the archived forum posts. One small wording point (N9). |
| **F6.** Two gaps to be named. | **Done.** Post #21 and the `rc.local` start-up window are in the report. | Text. The cited model runs are mine from Round 1 and should be named as such (N8). |
| **F7.** Small corrections. | **Done.** | Text. |
| **F8.** Tracker header lines. | **Done** in `advisories/02-HIGH-…`: 18 guides, 243,101 views, rating line, "how proven" line. | I recomputed both view totals. |
| **Severity.** | **As required:** #13749 MEDIUM (not HIGH), #3354 MEDIUM, #21172 on Debian not rated, #23804 MEDIUM to LOW. | Text. |

### New in Round 2 (details in section 3)

| ID | Finding | Kind | Before publishing? |
|---|---|---|---|
| **N1** | `D8` does not show that the stage-1 guard is what blocks: the earlier `inet vpn-failclosed` table was still loaded. In my model the Round-1 file gives 0 packets in the same sequence too. | Evidence tier | Yes: wording |
| **N2** | Two live checks in the trace (after `C2`, before `D6`) could not work as tests. The report says so, but gives a wrong reason for the first one, and the summary and the advisories do not mention it. | Evidence tier | Yes: wording |
| **N3** | The VPN file forgets connections one source/destination pair at a time. With many open connections this takes seconds (5.0 s for 1,000), and those connections keep sending meanwhile. | Behaviour, low | Yes: one sentence. Optional file change, tested in the model. |
| **N4** | "Every single command is echoed verbatim": one read-only `dom0` command is not echoed, and file pushes are shown in a short form. | Wording | Yes |
| **N5** | "Restored to stock": the values are the ones recorded before the run. That they are the boot defaults was not shown. | Wording | Yes |
| **N6** | `report.md` section 4: with a bad `VPN_DNS` the guard table is not what the user sees. | Wording | Yes |
| **N7** | The two advisory files say "verified live" and then list properties that were only shown in the model. | Evidence tier | Yes: wording |
| **N8** | The "Round-2 independent harness" is a copy of my Round-1 test set-up, and the `s61`/`s62` results are my Round-1 runs. | Attribution | Yes: wording |
| **N9** | Two small text points (#21172 post #7; "3/3" for a model run). | Wording | With the rest |
| **N10** | The files pass a list with line breaks to `awk -v`. `gawk` in POSIX mode refuses that. Not the case in a default qube. | Robustness note | No |

### Words used in this document

- **Guide qube:** the qube that was set up after a forum guide, `sys-dns` or the VPN qube.
- **Forget a connection:** delete the kernel's record of it (its conntrack entry). The next packet of that connection is then judged by the rules that are loaded now.
- **Fast path:** Qubes's `qubes-accel` flowtable. Packets of connections on it skip the forward rules, which is why a `drop` rule that is added later does not stop them (Round-1 finding `F1`).
- **Guard:** the table `inet vpn-failclosed-guard`. Stage 1 of the VPN file loads it; it blocks all forwarding and is removed only if the real rules load.
- **Round-1 file, Round-2 file:** the lane's reference files before and after the changes. "My Round-1 proposal" is the diff I proposed in Round 1 (`conntrack -F`, and a blanket delete of port-53 entries).
- **`r40`, `s16` and similar:** names of scenario scripts. `r…` are mine (`tests/`, results in `runs/`); `s…` are the lane's.

## 2. What kind of evidence this review adds

The kinds of evidence are kept apart, as the workspace rules require.

| What I did | What kind of evidence it is | Where |
|---|---|---|
| Recounted the re-recorded Trace 45 from the lane's files | Re-reading of a recorded live trace. **No new live run.** | `evidence/01`, `02`, `05`, `08`, `11` |
| Read `run_live_trace_forum_dns_vpn.sh` line by line for commands that do not reach the trace \| Source reading \| `evidence/11` |
| Recounted the lane's 270 model phases from its per-run files | Recount of the lane's model | `evidence/04` |
| Ran both reference files in my own test set-up, with new scenarios written for this round | **Network-namespace model on the lab host. Not Qubes. Not live.** | `evidence/09` to `17`, `runs/` |
| Replayed the two failed live checks of the trace without Qubes | Model replay of a recorded command sequence | `evidence/16` |
| Ran the files' two `awk` programs in Debian 13, Debian 12, Fedora 44 and Fedora 41 images \| Unit check of text processing (no network, no rules) \| `evidence/17` |
| Compared the report with the archived forum posts | Source reading | `evidence/07` |
| Checked that each wording diff applies | `patch --dry-run`, then a byte comparison of the result. This says nothing about behaviour. | Appendix A |

**I did not log in to dom0 and did not start, stop or change any qube.** Nothing in this review is a new live test.

**About the models.** The lane's Round-2 model (`tests/fable-harness/`) is a copy of my own Round-1 test set-up with two scenarios added (`s16`, `s23`). So the lane's 270 phases and my Round-1 phases are one code base, not two independent confirmations (finding N8). For this round I used my own library again: nine scenarios written now (`r23`, `r30`, `r31`, `r40`, `r41`, `r42`, `r50`, `r60`, `r61`), two unit checks written now (`r43`, `r44`), and five Round-1 scenarios run again with the Round-2 files and stricter expectations (`r10`, `r14`, `r20`, `r21`, `r22`). Three of the checks do not use the library at all (`r43`, `r44`, `r60`).

- The set-up is the one described in Round 1: four network namespaces (client, guide qube, `sys-net`, internet side), unmodified files of tag `v4.3.48` in their real paths, the real `firewall.py` running the files in `/rw/config/qubes-firewall.d/`. New in this round: a second client on a second downstream interface, a second local interface with its own address, the guide qube's own outgoing connections, a server that pushes packets to the guide qube, and a choice of `awk` (`gawk`, `mawk`, `busybox`) and `/bin/sh` (`dash`, `bash`) inside the guide qube. The default in my runs is `gawk` with `dash`; Fedora has `gawk` with `bash`, Debian has `mawk` with `dash`, and both pairs were run.
- 71 scenario runs with 317 measured phases. 249 phases carry an expectation in the script (`leak` or `noleak`); all 249 were met. With the Round-2 files: 50 runs, and **all 168 `noleak` phases show 0 packets on both uplinks**. With the Round-1 files: 10 runs, and all 20 `leak` phases leak (the state before the fix). 13 more runs measure something else (timing, text checks, replays). 84 run directories in all (`evidence/09-netns-results.summary.txt`).
- Limits, as in Round 1: lab-host kernel `7.0.0-1018-aws`, `nft` 1.0.9, `conntrack` 1.4.8, `veth` interfaces. In Trace 45 dom0 runs kernel 6.18.64 (qubes use the dom0-provided kernel by default; the trace does not print the kernel inside a qube), and the test qubes have `nft` 1.1.6 and `conntrack-tools` 1.4.8. The `nft` rule text of both files is unchanged since my Round-1 proposal, which was load-tested with `nft` 1.1.1 and 1.1.3 (`evidence/18`).

## 3. New findings

### N1. `D8` does not show that the stage-1 guard is what blocks

**What the trace shows.** Before `D8` the script changes `VPN_IF` to `invalid_iface_name_too_long`, restarts `qubes-firewall` and lists the tables (trace lines 1461 to 1469). The list contains **both** `inet vpn-failclosed` (line 1465) and `inet vpn-failclosed-guard` (line 1469). The first one is the table from the earlier valid load (`VPN_IF=tun0`): the qube had started with the valid file before `D4` and was not restarted since. With `tun0` absent, that table drops all forwarding by itself. The guard's counters are printed before the probes (0 packets) and not after.

**What that means.** `D8` shows live that the guard table is still loaded after the restart (so stage 2 was rejected) and that 0 packets leave. It does not show that the guard is needed. The situation the guard exists for is a qube that **starts** with an invalid `VPN_IF`: then there is no earlier table.

**Evidence (model).** I replayed the `D8` sequence with both versions of the file (`r50`):

| Step | Round-1 file (no guard) | Round-2 file |
|---|---|---|
| Qube started with `VPN_IF=tun0`, tunnel down (like `D4`) | 0 | 0 |
| `VPN_IF` changed to the invalid name, `qubes-firewall` restarted (the `D8` sequence) | **0** (the earlier table stays) | 0 (earlier table and guard) |
| The earlier table removed, which is the state of a fresh start | **27 leaked packets** | 0 (the guard's counter stands at 26 dropped packets after the two steps) |

So the sequence of `D8` cannot tell the two files apart. The fresh-start case can, and it is covered in the model: the lane's `s30` (Round-1 file 26 and 40 packets, Round-2 file 0) and my `r30` (27 against 0, section 4.3).

**Change.** In `report.md` section 2, the note in item 3 says `F2` is "proven both live … and in the model", and item 4 cites `D8` as the live result. Replace as in Appendix A (B7, B8), and change the `D8` verdict cell in both tables (B9, B16). To make it live, see Appendix B, step 1.

### N2. Two live checks inside the trace could not work as tests

Both checks were meant to show the side effects live. Both print nothing useful, for reasons that have nothing to do with the files.

**The TCP check after `C2`** (trace lines 867 to 892; "open client TCP/53 connection … stays alive across `systemctl restart qubes-firewall`"). The trace shows the `PRE` line twice and never the `POST` line. `report.md` explains: "the backgrounded `e5_tcp53` child exited when its `qvm-run` session closed". That is not the cause. The same way of starting a background process works in `C0` of the same trace. The cause is the lab's stand-in resolver: `e5dnssrv.py` answers one query per TCP connection and then closes it (`finally: c.close()`), so a second query on the same connection can never be answered.

- Replay (`r60`): one private network namespace, the lab's `e5dnssrv.py` byte for byte, the client code copied from trace lines 869 to 884, **no firewall at all and no `qvm-run`**. Result: `PRE` line only; the client ends with `struct.error: unpack requires a buffer of 2 bytes`. The same client against a resolver that keeps connections open prints `POST` and `DONE`.

**The conntrack check before `D6`** (trace lines 1365 to 1386; "ProxyVM's own … session … is preserved"). The trace shows a time-out, and after "(must still exist):" an empty list. The report's note is right that this is not a live proof, but the list would have been empty in any case: the packet was routed into the dummy `tun0`, and the kernel removes such an entry when `tun0` is deleted.

- Replay (`r61`): the trace's one-liner with `tun0` holding `0.0.0.0/1`. The entry exists right after the send and is gone after `ip link del tun0` alone, **in a qube with no reference file and without a firewall restart**. As a control, the same one-liner aimed at a server that answers keeps its entry (same id) across a `qubes-firewall` restart with the Round-2 file.

**Why this matters.** The comment lines in the published trace state the expected result as a fact, and the output below them does not show it. A reader of the trace can take the empty list for "the file deleted the VPN client's own connection". `report.md` section 2 has notes; `SUMMARY.md` and the two advisory files do not.

**Change.** Appendix A: B6, B7 (correct reasons), B14 (summary), B17 (advisory). The side effects themselves are fine in the model (section 4.2). To make them live, see Appendix B, steps 3 and 4.

### N3. The VPN file forgets connections one pair at a time; with many connections that takes seconds

`50-vpn-fail-closed` starts one `conntrack -D` for every different pair of source and destination address. Each call costs about 5 ms on the lab host. Until a pair's turn comes, its connections stay on Qubes's fast path and keep sending.

**Evidence (model, `r41`; one client, N UDP connections to N different hosts, two packets per second each, tunnel down, file started by hand; one run each).**

| N | Round-2 file: running time | Packets of these connections on the uplink while the file runs | After it returned | With `conntrack -F` (my Round-1 proposal) |
|---:|---:|---:|---:|---|
| 50 | 0.36 s | 36 | 0 | |
| 200 | 1.00 s | 240 | 0 | |
| 1,000 | 4.96 s | 5,441 | 0 | 0.04 s, 0 packets |
| 3,000 | 14.92 s | 49,943 | 0 | |

**How much this matters.** Little, but it should be written down.

- It only concerns a file that is loaded into a running qube whose traffic already leaves through the uplink: the first installation without a restart. Those connections were leaving before; they leave a few seconds longer. After the file has returned, 0 packets.
- At qube start nothing exists yet. With the tunnel up, the connections are inside the tunnel and are simply set up again.
- "0 leaked packets" in the documents is true for the time after the file has finished, which is what every phase of the lane and of my own `r21` measures.
- The `sys-dns` file is not affected in practice: its pairs are (client, resolver), a handful.
- Source reading, not measured: `firewall.py` runs the files before it applies the per-qube rules, and its forward chain starts with policy `drop`. So a `qubes-firewall` restart on a VPN qube with many open connections takes that much longer, and new client connections wait meanwhile. That is the closed direction.

**Change.** One sentence in `report.md` and in each advisory file (Appendix A: B5, B18, B21).

**Optional change to the file (tested in the model only).** One delete per source address, and pair by pair only for a source that also has connections to the qube itself. The selection stays the same. Diff: `evidence/optional-50-vpn-fail-closed-one-delete-per-source.diff` (applies to `reference/50-vpn-fail-closed`; result sha256 `1e80bdde…`). Tested in 11 runs: 200, 1,000 and 3,000 connections take 0.05 to 0.06 s with 0 packets meanwhile; `r21` (0 leaked after load, also with the invalid `VPN_IF`), `r23` (all five own connections kept), `r42` (18 of 18 flows as expected, also with `mawk` and `dash`), `r22` (connections inside the tunnel survive), `r20` (10 of 10 phases at qube start). If this change is taken, sections C and D of Trace 45 no longer describe the published bytes.

### N4. "Every single command is echoed verbatim" is not exact

- Line 205 of `run_live_trace_forum_dns_vpn.sh` calls the dom0 transport directly and discards the output: `qvm-ls --raw-list | grep -q '^t45-'`. It is a read-only check whether test qubes already exist. It is the only dom0 call that does not go through the echoing functions.
- File pushes are shown as a `# push <file> -> <qube>:<path> (chmod 755, sha256=…)` line, not as the command. All 7 announced hashes agree with the files in `live/payload-*/` and with the hash computed inside the qube (`evidence/11`).
- Not hidden, but worth one sentence: after every restart or uplink re-attach of the guide qube the script detaches and re-attaches the client's `netvm`, even when the client's interface was present (its test matches the script's own echoed command line). The trace shows this 12 times. Qubes then forgets the client's connections in the guide qube (`vif-route-qubes` runs `conntrack -D` for the client's address). That is real Qubes behaviour and it is in the trace. The standard probes open new sockets anyway. `C0` is the only phase that carries a connection across an event, and `C0` has no re-attach between its first queries and the restart.

**Change.** Appendix A: B1, B14, B15.

### N5. "Restored to stock defaults" is the script's label

The script reads four `ethtool -k` lines of `sys-net` `eth0` before the run and sets them again at cleanup; both listings are in the trace and they are equal (`tx-checksumming: on`, the other three `off`). The first `ethtool -K` call switched `tx-checksum-ipv6` off and the last one switched it on again. That is a real restore to the state before the run.

Whether that state is the boot default of `sys-net` is not shown. It is plausible: Xen was restarted between the two runs (domain IDs only count up; the Round-1 trace has a `vif37.0`, and in Round 2 the first test qube gets ID 11), and the first `ethtool -K` call of this run reports a change for `tx-checksum-ipv6` only. Say "the values recorded before the run".

**Change.** Appendix A: B3, B14.

### N6. One parenthesis in `report.md` section 4

"if `inet vpn-failclosed-guard` is present instead, `VPN_IF` / `VPN_DNS` had a syntax error and Stage 1 failed closed". For `VPN_IF` that is right. For `VPN_DNS` it is not: stage 2 loads, the guard is removed, and only the DNS rule fails. In my model (`r31`, `VPN_DNS=not-an-ip`): no guard table, `tunnel_only` with both `drop` rules, an empty `dns_to_vpn` chain, an error line in the log, 0 leaked packets. (`nft` also tries to look such a value up as a host name, so `VPN_DNS` should be an IP address.)

**Change.** Appendix A: B10.

### N7. The advisory files do not keep the evidence kinds apart for the files' runtime behaviour

`advisories/WORKAROUNDS-sys-dns-and-vpn-dropins.md` opens with "Verified live on Qubes OS 4.3.2 … and across 250+ … phases" and then says that `50-vpn-fail-closed` "evicts pre-existing forwarded client flows … while preserving the VPN ProxyVM's own local OUTPUT connection". `advisories/02-HIGH-…` says the same in its last section. What is live and what is model:

| Property of the reference files | Live in Trace 45 | Model |
|---|---|---|
| Both files loaded at qube start; then uplink re-attach, resolver stop, `qubes-firewall` restart \| yes (`C1` to `C6`, `D4` to `D7`, `D9`) | yes |
| `sys-dns` file loaded into a running qube, one open UDP socket \| yes (`C0`; with the Round-2 file only) | yes, before and after |
| VPN file loaded into a running qube with open connections | no | yes, before and after |
| The qube's own connections are kept (side effect a) | no | yes |
| Locally answered TCP port-53 connections are kept (side effect b) | no | yes |
| Invalid `VPN_IF` at qube start \| no (`D8` is a runtime change with an earlier table, N1) | yes, before and after |

**Change.** Appendix A: B4, B5, B17 to B21.

### N8. Whose model, and whose runs

- `report.md` calls the test set-up in `tests/fable-harness/` the "Round-2 independent 4-namespace overlay harness". It is my Round-1 set-up, copied. Of the 47 files of `verify-fable-e5/tests/`, 27 are identical in the lane's copy, 18 differ only in paths, the namespace prefix or the name used as the invalid interface, and the 2 files in `dropins-proposed/` now hold the Round-2 files. The lane added two scenarios, `s16` and `s23`.
- Row 13 of the results table cites `s62` (start-up window of the `rc.local` variants) and `s61` (post #21). The lane's aggregate `logs/netns-all-phases.tsv` has no `s60`, `s61` or `s62` rows and `tests/netns-runs/` has no such directories. Those numbers are from my Round-1 runs (`verify-fable-e5/evidence/13-guide-13749-variants-model.txt`). They are quoted correctly.

**Change.** Appendix A: B2, B12, B13.

### N9. Two small text points

- #21172: "post #7 in the thread quotes a release-note remark about Debian 12 lacking `iptables`". Post #7 quotes a remark from another forum thread ("iptables doesn't seem to be included in the debian 12 template"). The release notes do not say that.
- Post #21: "all `3/3` default-DNS queries leak … (`s61`)". "3/3" is the count of the live probe set. The model run uses its own probe set (four default-DNS probes with new sockets, plus connections that stay open).

**Change.** Appendix A: B11, B13.

### N10. A robustness note on the `awk` call

Both files build the list of local addresses with line breaks in it and hand it to `awk -v locs=…`. `gawk`, `mawk` 1.3.4 and `busybox awk` accept that. `gawk --posix`, or `gawk` with `POSIXLY_CORRECT` set, stops with "POSIX does not allow physical newlines in string values"; nothing would then be forgotten, and the only sign is a line in the journal (`evidence/17`). A `qubes-firewall` service does not run with `POSIXLY_CORRECT`, so this is no finding. Joining the addresses with spaces in the first `awk` would remove the dependency.

### Looked at and not a finding

- `VPN_IF='*'`: `nft` refuses it ("All-wildcard strings are not supported"), the guard stays, 0 packets.
- `VPN_IF` empty, 16 characters, or with a quote in it: refused, guard stays, 0 packets. `VPN_IF='my vpn'`: accepted as a name that matches nothing, everything blocked, 0 packets.
- `VPN_IF=eth0`: accepted, and everything is forwarded through the uplink (27 packets). The user has told the file that the uplink is the tunnel. Nothing can catch that; the header comment is clear about what to enter.
- An upstream address that becomes a local address after a connection to it exists (`r40`, variant `addrlater`): the file then keeps the entry, but the address change itself takes the connection off the uplink. 0 packets before and after the load.

## 4. The two reference files: my own tests

**Everything in this section is a network-namespace model on the lab host (section 2). It is not a live Qubes test.** Per-phase results: `evidence/09-netns-results.tsv`. Every installed copy of a file was compared with the file under test: 37 copies of the Round-2 files are byte-identical to `reference/`, and 17 differ in the `VPN_IF` or `VPN_DNS` line only (`evidence/10`). `sh -n`, `dash -n`, `bash -n` and `shellcheck -s sh` pass for both files.

### 4.1 F1: existing connections when a file is loaded into a running qube

Leaked packets in the first measuring window after the load, and in a second window 8 seconds later. Counted on the uplink of the guide qube; the count on the uplink of `sys-net` is the same or a few packets higher.

| Scenario | Round-1 file | Round-2 file |
|---|---|---|
| `sys-dns` runs the guide's first post (so `route_localnet` is already 1), 4 to 6 connections stay open; file loaded by a `qubes-firewall` restart (`r14`) | IPv6 off: **108**, then **222**. IPv6 on: **171**, then **333**. | **0** and **0**, in all three IPv6 states |
| Same, file started by hand, IPv6 on | **171**, then **333** | **0** and **0** |
| Same with `mawk` and `dash` (as on Debian), and with `gawk` and `bash` (as on Fedora), IPv6 on | not run | **0** and **0** |
| VPN qube without kill switch, tunnel down, 6 to 8 connections stay open; file loaded by a `qubes-firewall` restart (`r21`) | IPv6 off: **666**, then **837**. IPv6 on: **900**, then **1,128**. | **0** and **0**, in all three IPv6 states |
| Same, file started by hand, IPv6 on | not run | **0** and **0** |
| Same with `mawk` and `dash`, with `gawk` and `bash`, and with `busybox awk`, IPv6 on | not run | **0** and **0** |

After the load with the Round-2 `sys-dns` file, the UDP connections are answered by the local resolver and the TCP connections are reset; the IPv6 connections get no answer. That is the intended result.

### 4.2 The two side effects

**(a) The VPN qube's own connections (`r23`).** The qube holds silent connections to a server on the internet side: UDP and TCP over IPv4 from its uplink address, UDP from an address on a second local interface, UDP and TCP over IPv6. After each load of the file the server pushes one packet on each connection. A push only arrives if the qube still has the connection's conntrack entry, because Qubes's input chain accepts only established connections.

| File | Conntrack entries of the 5 own connections | Pushes received after a `qubes-firewall` restart / after a second start by hand | Client packets leaked after the load |
|---|---|---|---|
| Round-2 file, IPv6 on | all 5 kept (same entry id) | 5 of 5 / 5 of 5 | 0 |
| Round-2 file, IPv6 off (3 connections) | all 3 kept | 3 of 3 / 3 of 3 | 0 |
| Round-2 file, `mawk` and `dash`; and `gawk` and `bash` | all 5 kept | 5 of 5 / 5 of 5 | 0 |
| My Round-1 proposal (`conntrack -F`) | all 5 gone | **0 of 5 / 0 of 5** | 0 |

The lane's criticism of my Round-1 proposal is correct, and its fix works.

**(b) Port-53 connections that the qube itself answers (`r40`).** A running `sys-dns` with 26 connections of 13 kinds, each on one socket, UDP and TCP. Then the file is started by hand, loaded again by a `qubes-firewall` restart, and started by hand once more.

| Connection (each as UDP and as TCP) | Expected | Round-2 file |
|---|---|---|
| Client to an address that an older rule redirects to `127.0.0.1` | keep | entry kept (same id) in all three steps, same listener answers throughout |
| … redirected to `127.0.0.2` | keep | kept |
| … redirected to an address on a second local interface | keep | kept |
| Client straight to the qube's own IPv4 address | keep | kept |
| Client straight to the qube's own IPv6 address | keep | kept |
| The qube's own queries to an upstream resolver, IPv4 and IPv6 | keep | kept; still answered by the upstream resolver |
| Client to the Qubes DNS address (forwarded upstream) | forget | entry gone; UDP is then answered locally, TCP is reset; 0 queries on the uplink |
| Client to `8.8.8.8` | forget | same |
| Client to an IPv6 resolver | forget | entry gone, no answer, 0 queries on the uplink |
| Client to an address that an older rule redirects to an upstream resolver (two such rules) | forget | entry gone, 0 queries on the uplink |
| A second client on a second downstream interface (UDP to the Qubes DNS address, TCP to `8.8.8.8`) | forget | same as for the first client |

All rows as expected in six variants: IPv6 on (26 connections), IPv6 off (20), `mawk` with `dash` (26), `gawk` with `bash` (26), `busybox awk` with `bash` (26), and the "address added later" case of section 3 (26; there the two connections to that address keep their entries and leak nothing). With my Round-1 proposal (delete every port-53 entry) the TCP connection that goes straight to the qube's own address is reset. That is the lane's side effect (b), and I can reproduce it.

### 4.3 F2: a `VPN_IF` that `nft` does not accept

| Scenario | Round-1 file | Round-2 file |
|---|---|---|
| Qube **starts** with `VPN_IF='invalid_iface_name_too_long'`, tunnel down (`r30`) \| nothing loaded, **27 leaked packets** \| guard loaded, **0**; IPv6 on: **0**; with `bash`: **0** |
| Starts with a 16-character name, an empty value, `*`, or a name with a quote in it | quote: **27** | **0** in all four |
| Then the user corrects `VPN_IF` and restarts `qubes-firewall`; tunnel up, then down | | guard gone, traffic flows inside the tunnel only, **0** and **0** |
| File with the invalid name loaded into a **running**, leaking qube by a `qubes-firewall` restart, IPv6 on (`r21`) \| **148**, then **364**; still **148** after `conntrack -F` | **0**, **0**, **0** |
| Same, started by hand, IPv6 off | not run | **0**, **0**, **0** |
| The `D8` sequence (finding N1, `r50`) | 0, and 27 once the earlier table is gone | 0 and 0 |

In every case where `nft` rejects the name, the log has the line `50-vpn-fail-closed: rules for VPN_IF='…' VPN_DNS='' did not load completely (exit 1); check both values`.

### 4.4 More attempts to break the VPN file's selection (`r42`)

A running VPN qube without kill switch, tunnel down, 18 connections of 9 kinds; the file is loaded by a `qubes-firewall` restart and started once more by hand.

| Connection (each as UDP and as TCP) | Expected | Round-2 file |
|---|---|---|
| Client to the Qubes DNS address; client to an IPv6 resolver; second client to `8.8.8.8` | forget | entries gone, 0 packets on the uplink, no answers |
| Client to an address that an older rule redirects to `8.8.8.8` | forget | same |
| From the `sys-net` side to a port that an older rule forwards to the client (an inbound port forward) | forget | entry gone; the client's replies no longer leave (18 packets before, 0 after) |
| From the `sys-net` side to a service of the VPN qube itself | keep | kept, still answered |
| Client to a service of the VPN qube itself | keep | kept, still answered |
| The VPN qube's own queries to an upstream resolver, IPv4 and IPv6 | keep | kept, still answered |

All 18 rows as expected with IPv6 on, with `mawk` and `dash`, with `gawk` and `bash`, and (14 rows) with IPv6 off. With the Round-1 file the five forwarded kinds keep their entries and keep leaving.

Connections that are in use **inside** the tunnel survive the file being run again and a `qubes-firewall` restart: all six IPv4 connections kept answering in every phase (33, 33 and 32 answers with IPv6 off; 32, 32 and 31 with IPv6 on; one quarter-second tick is missed at the restart), and they stop without a leak when the tunnel goes down (`r22`).

### 4.5 Address text, `awk` and `sh`

- **`ip -o addr show` against `conntrack -L` (`r43`).** The files compare the two as plain text. For nine unusual IPv6 addresses (two zero runs, one zero group, upper-case input, an embedded IPv4 tail, no zero group, `fd00::`, …) and three IPv4 addresses, both tools print the same text. The files' own selection program, cut out of the published bytes, would delete 0 of the 12 own connections, with `gawk`, `mawk` and `busybox awk`.
- **Real distribution versions (`r44`).** The two `awk` programs, cut out of the published bytes, select the same 8 of 34 connections from a recorded table in Debian 13 (`mawk 1.3.4 20250131`, `dash`), Debian 12 (`mawk 1.3.4 20200120`), Fedora 44 (`gawk 5.3.2`, `bash`) and Fedora 41 (`gawk 5.3.0`).
- `conntrack -D -s <IPv6> -r <IPv6>` without a family option deletes IPv6 entries (the IPv6 rows above).

### 4.6 Installed as documented (file in place, then the qube starts)

No regression: `50-sys-dns-fail-closed` 27 of 27 phases with 0 leaked packets in the three IPv6 states (`r10`); `50-vpn-fail-closed` 50 of 50 phases in five runs, with and without `VPN_DNS` (`r20`). Each run includes 800 new queries while the file is run 40 times in a row.

### 4.7 Not changed since Round 1, so not run again

The `nft` rule text of both files is identical to my Round-1 proposal (`evidence/18`). The Round-1 results that depend only on the rules still apply: nothing beyond port 53 on `127.0.0.1` becomes reachable through `route_localnet=1`, the per-qube firewall note for a qube attached directly to `sys-dns`, the load tests with `nft` 1.1.1 and 1.1.3, and the two ways a file is silently skipped (not executable; `custom-persist`).

## 5. Trace 45, re-recorded (`.txt` and `.cast`)

Scripts: `work/check_cast_r2.py`, `work/check_phases_r2.py`, `work/check_excerpts_r2.py`, `work/secret_scan_r2.py`, `work/cast_times.py`. Output: `evidence/01`, `02`, `05`, `06`, `08`, `11`.

| Check | Result |
|---|---|
| `.cast` is valid asciinema v2 \| PASS. Header `version: 2`, 140x44, start time 2026-12-09 08:05:04 UTC. 1,606 events, all well-formed `[time, "o", text]`, times never go backwards, last event at 1,437.50 s. |
| `.cast` and `.txt` are the same stream \| PASS. Joining all event texts and turning CRLF into LF gives the `.txt` byte for byte (plus the one empty first line the recorder adds). 117,278 and 157,018 bytes, as the report says. The three copies of the `.txt` (top level, `live/`, `logs/record_trace_45.stdout.log`) are identical. |
| What a player shows | PASS. The stream contains no control characters other than CR and LF, so the lines a player prints are the lines of the `.txt` (1,606 lines; checked with my own small terminal model, `asciinema` itself is not installed on the lab host). Some lines are up to 987 characters long and wrap in a 140-column player. |
| Timing is plausible | PASS. All 33 `tcpdump` packet lines carry a `sys-net` clock time that is 0 to 17 s before the moment the recorder printed them. The run ID in the trace equals the header's start time. |
| 24 phases `A0` to `D9`, packet counts \| PASS, 230 of 230 checks. For each phase I recounted the printed packet lines and compared them with `leaked_marked_probes`, with the summary block at the end of the trace, with `live/*.summary.tsv`, with the table in `report.md` section 3.1 and with the table in `SUMMARY.md` section 2. Marked probes / outbound packets: `A0` 4/9, `A1` 4/9, `A2` 4/9, `A3` 4/9, `A4` 0/0, `A5` 4/9, `B1` 1/1, `B2` 4/9, `C0` to `C6` 0/0, `D1` 0/4, `D2` 4/9, `D3` to `D9` 0/0. Every printed packet is outbound from the `sys-net` uplink address and carries the marker of its own phase. |
| `D1` "4 (bg)" \| PASS. The four packets are now printed in the trace: two queries for `yum.qubes-os.org` and two for a mirror name, none with a probe marker. |
| Summary labels | PASS. Each summary row now has the expected label that the script passes in **and** an observed label computed from the counts; 24 of 24 agree. |
| Numbers quoted in the text | PASS. "3/3 probes, 8 packets" (`A1` to `A3`, `B2`): 9 outbound packets, of which exactly one goes to `8.8.8.8`. `D2`: 3 DNS queries (8 packets) and 1 ping. `B1`: 1 packet, to `8.8.8.8`. The 8 is arithmetic from the trace; the capture files were deleted at cleanup. |
| Excerpts in `report.md` section 3.2 | PASS. All 152 lines in the five blocks are lines of the trace, in the same order. |
| Hash chain | PASS. The 7 `sha256=` values of the `# push` lines equal the files in `live/payload-20261209T080504Z/` and the hash computed inside the qube. Both pushed reference files are byte-identical to `reference/`. The guide scripts and the resolver stand-in are the Round-1 files, unchanged. |
| Lab help is shown in the trace | PASS with the exceptions of finding N4. 37 `ethtool -K` command lines and 12 client `netvm` re-attach lines are in the trace. `vm_quiet`: 0. `conntrack -F`: only in sentences that say it is not used. Lab directory paths: 0. The `[lab-stand-in]` and `[lab-removed]` lines of the pushed guide scripts are printed (7 lines). |
| `sys-net` restored \| PASS for "the values recorded before the run" (finding N5). The four `ethtool -k` lines printed before the run equal the four printed after cleanup. `sys-firewall`'s interface is never touched. |
| Loading at a real qube start | PASS. `qvm-shutdown --wait --force --timeout 120 t45-sys-dns; qvm-start t45-sys-dns` at trace line 724, then `inet sysdns-failclosed` and the `custom-input` rule are listed before `C1`. The same for `t45-sys-vpn` at line 1272: `inet vpn-failclosed` is listed before `D4`. Between the start and the listing there is no command that could load a file. |
| `C0`, the live `F1` phase | PASS as an after-state, see below. |
| `D8`, the live `F2` phase | The counts are right. What it proves is less than stated: finding N1. |
| The two side-effect checks | Did not work as tests: finding N2. |
| `dom0` package versions \| PASS. All 25 version strings quoted in the four documents are in the trace. The trace shows `xen-hypervisor-4.19.6-6` and `qubes-gui-daemon-4.3.18`; the documents say that the QSB-126/127/128 packages (Xen `4.19.6-7`, GUI `4.3.20`) are not installed, that no repository query was recorded, and that the trace must not be called "latest + security-testing". No document claims the opposite. |
| Cleanup | PASS. `remaining_t45=0`; the list of 20 qubes printed after cleanup equals the list printed at the start; `sys-firewall` `netvm` is `sys-net` before and after. |
| Secrets and lab identifiers | PASS, 0 hits in all 4,399 files of the lane. I ran the tracker's `secret_scan.py` patterns (imported, not copied) and searched for this host's public and private address, instance ID, image ID, MAC, network IDs, owner ID, host names and machine ID, read at run time so that they appear in no file of mine. In the files that would be published there is no UUID, no MAC address, no EC2 identifier, no home path and no e-mail address. |

**`C0` in detail.** What the trace shows, with the recorder's clock:

1. 08:16:17. The client sends two queries from one UDP socket (source port 41053) to `10.139.1.1`. Both are answered by the upstream resolver.
2. 08:16:20. `conntrack -L` in `t45-sys-dns` shows this connection with the flag `[OFFLOAD]`: it is on the fast path.
3. The file is pushed (hash equals `reference/50-sys-dns-fail-closed`) and `qubes-firewall` is restarted (08:16:23 to 08:16:26). No qube restart and no client re-attach in between, and no `conntrack` command by the script other than the listing of step 2.
4. 08:16:32. The same socket sends three more queries. All three are answered by the local stand-in (`192.0.2.127`). The capture on `sys-net` `eth0` shows 0 packets.

`route_localnet` was already 1 at that point (the script of post #119 had set it), so the accident described in Round 1, where changing that setting takes IPv4 connections off the fast path once, does not explain the result. The file's own eviction does.

Limits of `C0`: one UDP socket and three queries; no TCP connection, no IPv6, no connection to `8.8.8.8`. The Round-1 file was not run in this state, so the trace has an "after" for `F1` and no "before". The "before" is a model result (section 4.1). The VPN file has no such live phase at all.

## 6. Text, severity and disclosure (`F3` to `F8`)

How I checked: the four documents against the trace, against the archived forum JSON of Round 1 (`evidence/07`), and against my Round-1 list of 50 wording changes. I read every one of those 50 points again; all are taken up, most of them word for word.

| Point | Where | Result |
|---|---|---|
| #13749 is MEDIUM, not HIGH | `report.md` row 1; `SUMMARY.md`; advisory header, table and "highest rating" line | PASS. The only remaining "HIGH" next to #13749 is the sentence that it was HIGH in the first pass. |
| #3354 is MEDIUM | `report.md` row 3; `SUMMARY.md`; advisory | PASS |
| "3/3 probes, 8 packets" | `report.md` rows 1 and 2; `SUMMARY.md`; advisory (three places) \| PASS. The fourth probe (straight to `8.8.8.8`) is described as never covered by the first post. |
| The thread has known since December 2023 | same places | PASS. Archive: posts #44 to #52 are all from 18 December 2023, #65 is from 20 December, #75 from 21 December; the first post is a wiki post last changed on 2023-09-07. |
| Post #119: reach and the `sys-net` restart \| `report.md` row 2 \| PASS. `reads: 34` is in the archive; the `sys-net` restart is marked as model only. |
| #21172 on Debian: "not rated" | `report.md` row 5; `SUMMARY.md`; advisory | PASS. One wording point (N9). |
| #23804: MEDIUM to LOW, written as a downgrade | `report.md` row 7; `SUMMARY.md`; advisory row \| PASS, with the reason (the `rc.local` patch is about DNS handover and was not run). |
| Post #21 and the `rc.local` start-up window \| `report.md` row 13; `SUMMARY.md`; advisory | PASS. The numbers are from my Round-1 runs (N8). |
| Post #17 wording; #3354 quotes; #4244 post #5; #25107 without "uplink re-attach" | `report.md` rows 3, 4, 6, 8 | PASS, checked against the archive. |
| `qvm-shutdown --wait` before `qvm-firewall … reset`; restart steps \| `report.md` section 4; workarounds companion A.2 and B.1 | PASS |
| `nft list table` check commands \| `report.md` section 4; workarounds companion A.3 and B.3 | PASS. One parenthesis is inaccurate (N6). |
| `VPN_IF` is the name `ip link` shows, at most 15 characters | both | PASS |
| A firewall qube between `sys-dns` and the app qubes | both | PASS |
| How the two kill switches relate; test with section 8, step 1 | workarounds companion, header and B.3 | PASS |
| Tracker header: 18 guides, views, rating line, "how proven" | `advisories/02-HIGH-…` \| PASS. I added the 18 view counts again: 243,101. With the five source-only topics: 285,557. Six counts read again from the forum at 10:06 UTC differ by 0 to 4 views from the lane's list (`evidence/21`). |
| `sha256sum -c SHA256SUMS.txt` | lane root | PASS, 28 of 28 OK. The list has to be made again after the wording changes. |
| No secrets, no lab addresses, no VM UUIDs | all 4,399 files | PASS (section 5) |
| The lane's model numbers | `logs/netns-all-phases.tsv` \| PASS. 270 rows in 52 runs; every row equals the per-run file; 127 of 127 `noleak` phases with the Round-2 files show 0 packets; the 2 FAIL rows are the Round-1 VPN file with the invalid `VPN_IF`. |

The severity ratings need no change. Both findings stay community-guide issues in folder 03; neither is a Qubes bug. `MEDIUM` for #13749 and `MEDIUM` for #3354 are what the live phases `A1` to `A3`, `B2` and `D2` support, for the reasons given in Round 1.

## 7. What this review did not verify

- **No live test.** I did not contact dom0. Everything I say about the Round-2 files beyond what Trace 45 shows is a network-namespace model result.
- **What is still not live for the Round-2 files:** the VPN file loaded into a running qube with open connections; both side effects; an invalid `VPN_IF` at qube start; an existing TCP or IPv6 connection (`C0` is one UDP socket); any run on a Debian template. For Debian I checked only the `awk` programs, in a Debian 13 image.
- **The order at qube start.** That the files run before forwarding is switched on is source reading (the order of the systemd units) and a model result. The trace shows that the tables are loaded a few seconds after a qube start, not the order.
- **The kernel.** Deleting a conntrack entry that is on the fast path works live for one UDP connection (`C0`). For TCP and for many connections it is shown on the lab host's kernel only.
- **Real programs.** Nobody ran `dnscrypt-proxy`, a VPN client or NetworkManager, live or in a model.
- **The state of the lab's packages.** As printed in the trace. dom0 is not at the current `security-testing` level, and the documents say so. I did not check dom0.
- **The lane's model scripts.** I did not run them again. I recounted the aggregate against the per-run files and ran my own scenarios.
- **Round-1 results that depend only on the `nft` rules** (section 4.7) were not run again; the rule text is unchanged.
- **Timing numbers of finding N3.** One run for each size, on the lab host. They show the order of magnitude, not a figure for a real qube.
- **The optional file change of finding N3.** Model only, 11 runs.
- **The `google/gemini-4-carbon` Round-2 verification.** Not read, not relied on. This document does not replace it.

## 8. What I touched, and where the files are

Everything I wrote is inside `runs/expansion-20261209/verify-fable-e5-r2/`. I did not change `repos/`, `tracker/`, dom0, the Round-1 directories or the lane directory. On the lab host my tests created network namespaces with the prefix `vr2` and removed them again (0 left), and started short-lived containers without network from four images that were already there, for the `awk` check. I read six view counts from the public forum (read-only requests). Nothing was installed.

One slip of my own, corrected: the first version of my replay script `r60` did not stop the two stand-in resolvers it starts in a private network namespace. Six such processes of mine (their command lines name this workspace) kept running for about 45 minutes. They listened only inside their own namespaces and touched nothing else. I stopped exactly those six, changed the script so that it stops them itself, and ran it again with the same result. At the end no process names this workspace and no namespace or temporary file of mine is left.

| Path (under `verify-fable-e5-r2/`) | Content |
|---|---|
| `review.md` | this document |
| `evidence/01`, `02`, `05`, `08`, `11` | Trace 45: cast, phase recount, excerpts, package versions, hash chain and the live script's dom0 calls |
| `evidence/03`, `04`, `06`, `07`, `21` \| the lane's own files: `SHA256SUMS.txt`, model recount, secret scan, forum archive facts, six view counts read again |
| `evidence/09-netns-results.tsv`, `09-netns-results.summary.txt`, `10-tested-bytes.txt` | every measured phase of my 71 scenario runs; installed copies against the files under test |
| `evidence/12` to `15` \| per-connection tables (`r40`, `r42`), the qube's own connections (`r23`), eviction time (`r41`), invalid `VPN_IF` and `VPN_DNS` (`r30`, `r31`, `r50`) |
| `evidence/16`, `17`, `18` \| replays of the two live checks (`r60`, `r61`); address text and `awk` (`r43`, `r44`); rule text unchanged since Round 1 |
| `evidence/19`, `20`, `22` | the hash check of the lane at the end; a scan of my own output for secrets and host identifiers; the check that the wording diffs apply |
| `evidence/proposed-*.diff` | the four wording diffs (Appendix A) |
| `evidence/optional-50-vpn-fail-closed-one-delete-per-source.diff` | the optional file change of finding N3 |
| `tests/` \| my test set-up: `lib.sh`, scenarios `r*.sh`, helpers; `dropins-r1orig/` (the lane's Round-1 files), `dropins-fable/` (my Round-1 proposal), `dropins-r2/` (the files under review), `dropins-r2opt/` (with the optional change) |
| `runs/` | captures, rule dumps and logs of every run |
| `upstream-v4.3.48/` \| the upstream files used, with hashes (`SOURCE.txt`) |
| `snapshot/`, `lane-sha256-at-start.txt` | the copy of the lane that was reviewed, and its hashes |
| `work/` | checker scripts and the generator of the wording diffs |

## Appendix A. Exact wording of every text change

These are the 21 replacements that make up the four diff files in `evidence/`: `proposed-report.md.diff` (13), `proposed-SUMMARY.md.diff` (3), `proposed-advisories__02-HIGH-popular-forum-netvm-guides-ranked-by-views.md.diff` (2) and `proposed-advisories__WORKAROUNDS-sys-dns-and-vpn-dropins.md.diff` (3). Each old text occurs exactly once in the lane's current file. Each diff was checked with `patch -p1 --dry-run` against a scratch copy of the lane's files, then applied to the scratch copy and compared byte for byte with the intended result. That shows the wording applies; it says nothing about behaviour. Apply from the lane directory with `patch -p1 < <diff file>`, then make `SHA256SUMS.txt` again. `report.md` and `SUMMARY.md` are written by `tools/build_reports.py`, which holds the same sentences: change them there as well, or the next build undoes the edit. With the changes applied to a scratch copy, my phase recount and my excerpt check still pass.

Line numbers refer to the lane's current files. The finding each change belongs to is given in brackets.

**B1** (N4). `report.md`, line 8

Old:

~~~~text
Every single `dom0` and VM command is echoed verbatim inside the trace (**zero hidden `vm_quiet` helpers and zero artificial `conntrack -F` commands**).
~~~~

New:

~~~~text
Every `dom0` and VM command that changes or measures something is echoed inside the trace (**no `vm_quiet` helper and no `conntrack -F` by the harness**). Two things are not shown as the literal command: one read-only check at the start (`qvm-ls --raw-list | grep -q '^t45-'`, line 205 of the script) is not echoed, and file pushes appear as a `# push` line with the file's SHA-256, followed by the hash computed inside the qube. After every restart or uplink re-attach of the guide qube the script also detaches and re-attaches the client's `netvm` (shown in the trace each time; Qubes's `vif-route-qubes` then forgets the client's connections in the guide qube), and the standard probes open new sockets in every phase. `C0` is the only phase that carries a connection across an event.
~~~~

**B2** (N8). `report.md`, line 11

Old:

~~~~text
     - Round-2 independent 4-namespace overlay harness (`270` phases in `logs/netns-all-phases.tsv`, running
~~~~

New:

~~~~text
     - The Round-1 reviewer's 4-namespace overlay harness (`verify-fable-e5/tests/`, copied to `tests/fable-harness/`, with two scenarios added by this lane, `s16` and `s23`; it is the reviewer's model, not a second model of this lane; `270` phases in `logs/netns-all-phases.tsv`, running
~~~~

**B3** (N5). `report.md`, line 22

Old:

~~~~text
and `sys-net` `eth0` was restored to `tx-checksumming: on` and verified verbatim at cleanup.
~~~~

New:

~~~~text
and `sys-net` `eth0` was set back to the four values recorded before the run (`tx-checksumming: on`; TSO, GSO and GRO were already `off`) and listed again at cleanup. "Stock defaults" in the trace is the script's own label: that these are the boot defaults of `sys-net` was not checked.
~~~~

**B4** (N7). `report.md`, line 55

Old:

~~~~text
left pre-existing sockets leaking (`114`–`333` packets in `s14`, `675`–`1,116` packets in `s21`).
~~~~

New:

~~~~text
left pre-existing sockets leaking in the network-namespace model (`114`–`333` packets in `s14`, `675`–`1,116` packets in `s21`; the Round-1 files were not run live in that state).
~~~~

**B5** (N3, N7). `report.md`, line 56

Old:

~~~~text
and **`0` leaked packets** live in `Trace 45` `C0`!
~~~~

New:

~~~~text
and **`0` leaked packets** live in `Trace 45` `C0` (the `sys-dns` file and one open UDP socket whose conntrack entry was marked `[OFFLOAD]` before the load; the VPN file's eviction has no live phase).
   - The eviction is not instant when many connections are open. `50-vpn-fail-closed` runs one `conntrack -D` per source/destination pair. In the Round-2 reviewer's model it ran `1.0 s` for one client with 200 connections to 200 hosts, `5.0 s` for 1,000 and `14.9 s` for 3,000, and connections not yet deleted kept sending on the uplink during that time (`240`, `5,441` and `49,943` packets at two packets per second each); `0` packets after the file had returned. A qube restart has no such window.
~~~~

**B6** (N2). `report.md`, line 59

Old:

~~~~text
(Note: in live `Trace 45` before `D6`, the auxiliary `51820 -> 10.0.2.3:53` send ran while dummy `tun0` still held `0.0.0.0/1` and timed out before `ip link del tun0`, so Side Effect `(a)` is an `unshare -n` model proof, not a live proof.)
~~~~

New:

~~~~text
(Note: the live check before `D6` in `Trace 45` could not work as a test. Its packet (`51820 -> 10.0.2.3:53`) was routed into the dummy `tun0`, which still held `0.0.0.0/1`, so it timed out; and the kernel removes such a conntrack entry when `tun0` is deleted, whichever file is loaded (reproduced in the model with no reference file at all). The empty output after "(must still exist)" in the trace therefore says nothing about the file. Side Effect `(a)` is shown in the `unshare -n` model only.)
~~~~

**B7** (N1, N2). `report.md`, line 62

Old:

~~~~text
(Note: in live `Trace 45` after `C2`, the backgrounded `e5_tcp53` child exited when its `qvm-run` session closed, so Side Effect `(b)` is an `unshare -n` model proof, whereas `F1` UDP runtime migration `C0`, boot-loading `C1`/`D4`, and `F2` invalid `VPN_IF` `D8` are proven both live in `Trace 45` and in the `unshare -n` model.)
~~~~

New:

~~~~text
(Note: the live check after `C2` in `Trace 45` could not work as a test. The lab's stand-in resolver `e5dnssrv.py` closes every TCP connection after one answer, so a second query on the same connection is never answered, with or without a `qubes-firewall` restart (reproduced with the trace's own client code, with no firewall and no `qvm-run`). The missing `POST` line in the trace therefore says nothing about the file. Side Effect `(b)` is shown in the `unshare -n` model only. Live in `Trace 45` are: the runtime load of the `sys-dns` file with one open UDP socket (`C0`), loading at qube start (`C1`, `D4`), and `D8` with the limit stated under item 4.)
~~~~

**B8** (N1). `report.md`, line 64

Old:

~~~~text
and **`0` packets leak** both in the `unshare -n` model (`s21`/`s30`, IPv6 off & on) and live in `Trace 45` `D8`!
~~~~

New:

~~~~text
and **`0` packets leak** both in the `unshare -n` model (`s21`/`s30`, IPv6 off & on) and live in `Trace 45` `D8`.
   - Limit of `D8`: the qube had started with a valid file, so the earlier `inet vpn-failclosed` table (`VPN_IF=tun0`) was still loaded next to the guard (it is in the `nft list tables` output printed before `D8`), and with `tun0` absent that table blocks all forwarding by itself. `D8` shows live (with `nft` 1.1.6) that the guard table is still loaded after the restart, which means stage 2 was rejected, and that nothing leaks. It does not show that the guard is what blocks: in the model the Round-1 file gives `0` packets in the same sequence too. The case the guard exists for, a qube that starts with an invalid `VPN_IF` and has no earlier table, is shown in the model only (`s30`: Round-1 file `26` and `40` leaked packets, Round-2 file `0`).
~~~~

**B9** (N1). `report.md`, line 102

Old:

~~~~text
| **0** | **0** | **FAIL-CLOSED (`F2` live)** |
~~~~

New:

~~~~text
| **0** | **0** | **FAIL-CLOSED** (guard loaded; an earlier `vpn-failclosed` table was loaded as well, see section 2 item 4) |
~~~~

**B10** (N6). `report.md`, line 313

Old:

~~~~text
(if `inet vpn-failclosed-guard` is present instead, `VPN_IF` / `VPN_DNS` had a syntax error and Stage 1 failed closed)
~~~~

New:

~~~~text
(if only `inet vpn-failclosed-guard` is present, `nft` rejected `VPN_IF` and stage 1 is blocking everything; a `VPN_DNS` value that is not an IP address leaves `tunnel_only` loaded and `dns_to_vpn` empty, with an error line in `journalctl -u qubes-firewall`)
~~~~

**B11** (N9). `report.md`, line 35

Old:

~~~~text
post #7 in the thread quotes a release-note remark about Debian 12 lacking `iptables`
~~~~

New:

~~~~text
post #7 in the thread quotes a remark from another forum thread that `iptables` does not seem to be included in the Debian 12 template
~~~~

**B12** (N8). `report.md`, line 43

Old:

~~~~text
continued leaking in the boot-window model (`s62`) for #92 (and #119) while stopping for #57.
~~~~

New:

~~~~text
continued leaking in the boot-window model for #92 (and #119) while stopping for #57 (scenario `s62` of the Round-1 reviewer, `verify-fable-e5/evidence/13-guide-13749-variants-model.txt`; not run again in Round 2).
~~~~

**B13** (N8, N9). `report.md`, line 43

Old:

~~~~text
and all `3/3` default-DNS queries leak in cleartext (`s61`).
~~~~

New:

~~~~text
and all default-DNS queries leak in cleartext (scenario `s61` of the Round-1 reviewer, same evidence file; the model uses its own probe set; not run again in Round 2).
~~~~

**B14** (N4, N5, N1, N2). `SUMMARY.md`, line 8

Old:

~~~~text
is echoed verbatim inside `.txt` and `.cast`, and `sys-net` `eth0` was restored to stock `tx-checksumming: on` and verified verbatim at cleanup (`remaining_t45=0`, `sys-firewall` `netvm` unchanged at `sys-net`).
~~~~

New:

~~~~text
is echoed inside `.txt` and `.cast` (one read-only check at the start is not echoed; file pushes appear as a `# push` line with the SHA-256), and `sys-net` `eth0` was set back to the values recorded before the run (`tx-checksumming: on`; TSO, GSO and GRO were already `off`) and listed again at cleanup (`remaining_t45=0`, `sys-firewall` `netvm` unchanged at `sys-net`).
   - **Three limits of the live phases:** the TCP check after `C2` and the conntrack check before `D6` did not work as tests and show nothing about the files (the stand-in resolver closes every TCP connection after one answer; the other check's packet went into the dummy `tun0`), so Side Effects `(a)` and `(b)` are model results. `D8` ran with the earlier `inet vpn-failclosed` table still loaded, so its `0` is not the guard's work alone; an invalid `VPN_IF` at qube start is a model result. `C0` covers the `sys-dns` file and one UDP socket; the VPN file loaded into a running qube is a model result. See `report.md` section 2.
~~~~

**B15** (N4). `SUMMARY.md`, line 8

Old:

~~~~text
   - **Zero hidden lab assistance:** `vm_quiet` and artificial harness `conntrack -F` calls were completely removed. Every `dom0` and VM command (including
~~~~

New:

~~~~text
   - **Lab assistance is shown in the trace:** `vm_quiet` and the harness's `conntrack -F` calls were removed. Every `dom0` and VM command that changes or measures something (including
~~~~

**B16** (N1). `SUMMARY.md`, line 42

Old:

~~~~text
| **0** | **0** | **FAIL-CLOSED (`F2` live)** |
~~~~

New:

~~~~text
| **0** | **0** | **FAIL-CLOSED** (guard loaded; an earlier `vpn-failclosed` table was loaded as well) |
~~~~

**B17** (N7). `advisories/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md`, line 18

Old:

~~~~text
and stand-ins replaced `dnscrypt-proxy` and OpenVPN). **Linux network-namespace model
~~~~

New:

~~~~text
and stand-ins replaced `dnscrypt-proxy` and OpenVPN). Of the two reference files, live are: both loaded at qube start, the `sys-dns` file loaded into a running qube with one open UDP DNS socket, and `0` packets with an invalid `VPN_IF` while an earlier valid table was still loaded. Model only: the VPN file loaded into a running qube with open connections, both files keeping the qube's own and locally answered connections, and an invalid `VPN_IF` at qube start. Two auxiliary checks inside Trace 45 (after `C2`, before `D6`) did not work as tests and show nothing. **Linux network-namespace model
~~~~

**B18** (N7, N3). `advisories/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md`, line 69

Old:

~~~~text
and evicts pre-existing forwarded client flows off Qubes's `qubes-accel` flowtable fast path while preserving the VPN ProxyVM's own local `OUTPUT` connection to its VPN server). Always restart the VPN qube after installing
~~~~

New:

~~~~text
and, when loaded into a running qube, forgets existing forwarded connections so that they cannot keep using Qubes's `qubes-accel` fast path, while keeping the VPN client's own connection to its server; both points are network-namespace model results, and with many open connections the forgetting takes seconds, during which they can still send). Always restart the VPN qube after installing
~~~~

**B19** (N7). `advisories/WORKAROUNDS-sys-dns-and-vpn-dropins.md`, line 3

Old:

~~~~text
> Verified live on Qubes OS 4.3.2 (`Trace 45` Round-2, `45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.{txt,cast}`) and across 250+ Linux network-namespace phases (`qubes-core-agent-linux` `v4.3.48`, IPv6 off and IPv6 on).
~~~~

New:

~~~~text
> Tested live on Qubes OS 4.3.2 (`Trace 45` Round-2, `45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.{txt,cast}`) and in 250+ Linux network-namespace model phases (`qubes-core-agent-linux` `v4.3.48`, IPv6 off and IPv6 on). Live: the guides' leaks, both files loaded at qube start (then uplink re-attach, resolver stop, `qubes-firewall` restart), and the `sys-dns` file loaded into a running qube with one open UDP DNS socket. Model only: the VPN file loaded into a running qube with open connections, both files keeping the qube's own and locally answered connections, and an invalid `VPN_IF` at qube start.
~~~~

**B20** (N7). `advisories/WORKAROUNDS-sys-dns-and-vpn-dropins.md`, line 44

Old:

~~~~text
Round-2 `50-sys-dns-fail-closed` automatically evicts pre-existing forwarded port-53 conntrack/flowtable flows while preserving existing TCP/UDP port-53 connections already answered by `sys-dns`'s local resolver.
~~~~

New:

~~~~text
Round-2 `50-sys-dns-fail-closed` then forgets existing forwarded port-53 connections (shown live for one open UDP socket, otherwise in the model) and keeps port-53 connections that `sys-dns`'s local resolver already answers (model).
~~~~

**B21** (N7, N3). `advisories/WORKAROUNDS-sys-dns-and-vpn-dropins.md`, line 74

Old:

~~~~text
(or run `sudo systemctl restart qubes-firewall` — Round-2 `50-vpn-fail-closed` evicts pre-existing forwarded client flows off Qubes's `qubes-accel` flowtable fast path while preserving the VPN ProxyVM's own local `OUTPUT` connection to its VPN server, and keeps Stage-1 `inet vpn-failclosed-guard` blocking all client forwarding if `VPN_IF` fails `nft` validation).
~~~~

New:

~~~~text
(or run `sudo systemctl restart qubes-firewall`; that was run live with new connections only. For connections that are already open at that moment there is a model result only: the file then forgets existing forwarded connections so they cannot keep using Qubes's `qubes-accel` fast path, keeps the VPN client's own connection to its server, and leaves stage-1 `inet vpn-failclosed-guard` blocking all client forwarding if `nft` rejects `VPN_IF`. Forgetting takes about one second per 200 open connections to different hosts, and those connections can still send during that time).
~~~~

## Appendix B. Optional additions to the live run

None of these is required for the wording in Appendix A. Each one would turn a "model only" line of finding N7 into a live one. All use only the throwaway `t45-*` qubes.

1. **Invalid `VPN_IF` at qube start (`F2`).** With the GUI firewall rules of `D2` in dom0: set the invalid name in the file, then `qvm-shutdown --wait t45-sys-vpn; qvm-start t45-sys-vpn`. Print `nft list tables` (expected: `inet vpn-failclosed-guard`, no `inet vpn-failclosed`), run the probes, then print `nft list table inet vpn-failclosed-guard` **after** the probes (expected: the first counter above 0) and the capture (expected: 0 packets). For a "before": the same with the Round-1 file (expected: the DNS and ping packets of `D2`).
2. **A "before" for `C0`.** The `C0` steps with the Round-1 file (expected: the three later queries are still answered by the upstream resolver and appear on `sys-net`).
3. **Side effect (b).** Use a stand-in resolver that keeps TCP connections open (in `e5dnssrv.py` the `tcp()` function has to loop over queries until the client closes), and let the client write its error output to the result file. Expected: the `POST` line with `192.0.2.127` on the same connection after the `qubes-firewall` restart.
4. **Side effect (a).** Open the qube's own UDP socket to `10.0.2.3:53` **before** `tun0` exists, or add a host route for `10.0.2.3` through `eth0` first, and keep the socket open in a background process. Print `conntrack -L -p udp --sport 51820 -o id` before and after the `qubes-firewall` restart. Expected: the same entry with the same `id`.
5. **`F1` for the VPN file.** A VPN qube without the file, tunnel down, a client socket that stays open and whose entry shows `[OFFLOAD]`; then install the file and restart `qubes-firewall`. Expected: 0 packets of that socket on `sys-net` afterwards; with the Round-1 file they continue.
