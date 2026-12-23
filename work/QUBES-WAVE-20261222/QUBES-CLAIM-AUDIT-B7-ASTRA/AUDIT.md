# Batch 7: what the saved tests show

The 12 fixture logs contain 24 `PASS` lines across 11 report rows. They do not establish 11 new Qubes defects. Two rows combine different claims, and several results describe the fixture rather than a running system.

This is a partial, local evidence review. It covers the saved scripts, output, checkout identities and prior records. It does not validate attack paths, determine affected releases, or certify the source references, default permissions or security impact. No harness was rerun. Do not use these rows as verified findings.

## Reading the table

The unit is a numbered row of `QUBES-HARNESS-BATCH7/RESULTS.md`. Row 7 was excluded. Rows 9 and 12 each retain two IDs, for 13 IDs in all. `log only` means the release appears in the log, not that the installed release is affected. `partial` accepts only the observation described below. `no` rejects the fixture as a measurement of the principal claim, not the possibility of a defect.

`code-note` retains a limited observation. `needs-live-verification` means the report draws a conclusion about system behavior that the fixture does not measure. Neither is a positive security verdict. `[bug:low]` is a provisional label for internal follow-up, not a risk assessment. The preconditions describe test setup, not permissions available to a real caller. A dash means no exact match established, not proof of novelty.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q43-D-0034-02 | needs-live-verification | [bug:low] | log only | log only | partial | Fake device database and event recipients | Part: qubes-issues#11339, usb-proxy#66 | Listing error, not failed attach and detach commands |
| Q43-D-0034-04 | code-note | [bug:low] | log only | log only | partial | Fake lookup and isolated policy directory | Part: p5-ipc-userspace | Parser exception, not a system outage; r43 path printed |
| Q43-D-0034-01 | needs-live-verification | [bug:low] | log only | log only | partial | Pending operation and manual state change | - | Check during an open operation, not after its cleanup |
| Q43-D-0053-02 | code-note | [bug:low] | log only | log only | partial | Miniature domains and direct method calls | Related only: core-admin#1010, #1032 | Property changes alone do not establish unauthorized access |
| Q43-D-0041-02 | code-note | [bug:low] | log only | log only | partial | Hand-built selection and filter | - | Summary formatting, not caller access or measured usage |
| Q43-D-0057-03 | code-note | [bug:low] | log only | log only | partial | Two custom in-memory policies | - | Predicate decisions, not a returned profile |
| Q43-D-0064-01 | code-note | [bug:low] | log only | log only | partial | Synthetic exception and recording transport | - | Five baseline split elements, not four; no client |
| Q43-D-0055-02 + Q43-D-0042-02 | needs-live-verification | [bug:low] | log only | log only | partial | Local processes and synthetic backup data | Part: phase1 L3, core-admin#1024, qubes-issues#6537 | Task cancellation, not API cancellation in B1; no GiB measurement |
| Q44-G-0011-02 | code-note | [bug:low] | log only | log only | no | Wrapped graphics calls and assigned version | Related only: trace 59 | Counter arithmetic, not allocated memory |
| Q44-G-0024-01 | needs-live-verification | [bug:low] | log only | log only | partial | Forced process creation errors and mock channel | - | Local bookkeeping, not demonstrated permanent system failure |
| Q44-G-0163-03 + Q44-G-0078-01 | needs-live-verification | [bug:low] | log only | log only | partial | Fake menu events and local shell processes | First ID: AUDIT-DLC-81-NEON F1 | Separate the prior menu note from the shell timing sample |

## Evidence by report row

References starting with `h` name the unique matching scripts and logs under `QUBES-HARNESS-BATCH7/work/`. Tracker references are relative to `qubeswave/ref/tracker/`.

1. USB listing (`h01`, lines 20–61, 94–117). The fixture supplies the database, recipients and event recorder. It observes a listing exception, not a failed user command, hardware state change or displayed notification. The malformed-interface symptom already has a proof in `proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md:1–5`. That proof concerns qubes with an assignment. It does not establish the broader claim about unrelated qubes.

2. USB lookup (`h02`, lines 16–24, 41–75). The lookup examples and parser test are separate calls. The r44 test loads a temporary directory; no running daemon reloads it. Line 75 prints a literal on r43 instead of observing a file write. An absent attribute on `FakeVM` says nothing about a real administration domain. The batch cites `patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch:244` for earlier lookup work. That is a local reference, not evidence of a deployed change.

3. USB cleanup (`h03`, lines 109–155). The fixture explicitly changes the fake database and calls a second handler before releasing the first. Both logs show an empty directory after the original task completes. Neither shows restart, reboot, a later physical device or an operation after normal cleanup. A separate subprocess produced 8 MiB. That is a finite buffer sample, not an out-of-memory event.

4. Property handling (`h04`, lines 34–95, 133–193). The fixture constructs an API object without normal initialization and supplies its own source, destination and miniature VM classes. It records property and tag changes and class-specific errors. It does not establish the caller's rights, perform a restore, start a VM or read a volume. A tag reflecting a changed property is not by itself a forged tag. The records for `proofs/QubesOS__qubes-core-admin__1010` and `__protect-backup-restore-tags` concern different tag operations.

5. Backup summary (`h05`, lines 29–51). The test supplies the selected VMs, sizes, aggregate total and filter separately. The selected and unselected sections differ in the rendered text. Both logs print `backup_info api_method_scope=None`; neither measures a release-specific grant. The 510 MiB total is fixture input, not a disk measurement. The report also drops one leading space from the unselected item.

6. Backup filter (`h06`, lines 28–52). The test substitutes its own policy cache and calls returned predicates on simple objects. It observes different Boolean answers under custom rules. It does not load installed policy, request a backup profile or capture an API reply. This is distinct from row 5: one tests a predicate and the other supplies the filter result.

8. Resize errors (`h08`, lines 24–31, 56–75). A recording transport captures serialized bytes with debug disabled. Splitting the logged sample gives six elements, including the trailing empty element. Removing just the additional separator gives five. The assertion `> 4` therefore also passes that control. Separate byte checks still matter. There is no client parse, log rendering or terminal observation.

9. Backup lifecycle (`h09`, lines 73–98, 119–126, 136–204, 209–243). A1 calls the cancellation method, but B1 calls `backup_task.cancel()` directly. B1 waits 1.5 seconds before forced cleanup and suppresses the final task exception. Its 12 chunks total 1.5 MiB plus a six-byte header. B2 waits for the helper to exit before returning it and checks directory existence, not retained contents. The passphrase subprocess timeout does not establish process state. Neither profile lockout nor memory exhaustion was measured.

   The terminal behavior overlaps `audit/phase1/core-admin.md:99–107` (L3). `proofs/QubesOS__qubes-core-admin__1024/README.md:9–10` links the earlier `proofs/QubesOS__qubes-core-admin__backup-target-vm-hang/README.md:86–89`, which explicitly excludes a stalled reader and cites qubes-issues#6537. The revised proof's own exclusions at lines 91–95 differ. The batch did not compare the revised packages. Do not call this a new regression in that change.

10. Graphics accounting (`h10`, lines 31–70, 137, 163–175). The harness assigns the protocol version. Its replacement graphics function increments a counter from request metadata. Both memory figures are calculations on that counter. Neither is a kernel or X server measurement. The saved test does not support the words “negotiated” or “mapped” as observed outcomes. `docs/baremetal-xen-419-verification-2026-12-11.md:32,67` describes a different GUI check; its live evidence does not transfer.

11. Agent bookkeeping (`h11`, lines 16, 115–153). The fixture forces process creation to fail and checks a local table and mock channel. After disabling fault injection it tries one direct registration, not a successful full client session. It does not observe a separate daemon's table, system resource limits, recovery across a restart or permanent loss of service. The saved stderr already omits 251 repeated lines per release. The report further abbreviates the final diagnostic.

12. Menus and USB import (`h12a`, lines 20–42, 69–80; `h12b`, lines 8–13, 31–46, 53–88). The menu fixture records calls and tests for strings in a start routine. It never observes a VM being killed or persistence across starts. This part matches `work/AUDIT-DLC-81-NEON/FINDINGS.md:25` (F1). The shell fixture substitutes module loading, sources the script for BusyBox, samples process survival and RSS, then kills the processes. It does not identify the blocked system call or measure a guest, lock lifetime or memory exhaustion. The raw headers have no `EXIT=0`, although both report excerpts add it. The separate port-selection record for qubes-issues#11120 is not the same observation.

## Scope and provenance

All ten local checkout HEAD prefixes match the batch manifest. This comparison does not attest to what was built or installed, the contents of the working trees at execution time, or the behavior of a live release.

| Checkout | r44 | r43 |
|---|---|---|
| qubes-app-linux-usb-proxy | 7c09f19 | ae8b603 |
| qubes-core-admin | f4313e5 | d092db8 |
| qubes-gui-daemon | cd07ead | 89e98a4 |
| qubes-core-qrexec | b36b251 | 205db68 |
| qubes-desktop-linux-common | 992d022 | 3667bff |

The overlap check used local `history.tsv`, tracker advisories, proofs, docs, patches, saved work and all seven `audit/phase1/*.md` notes. History rows 433 and 438 identify usb-proxy#66 and core-admin#1024. Related records are not automatically duplicates. No current upstream status or exhaustive absence of prior reports is asserted.
