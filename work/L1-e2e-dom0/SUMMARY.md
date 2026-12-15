# L1 (qubesd / Admin API / dom0 tools): end-to-end proof pass, 12 Dec 2026

All runs: bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64, KSM off in dom0), packages built as
RPMs from git in Fedora 41/44 containers (the rebuild method gives file digests identical to the signed 4.3.53 /
4.3.36 / 4.3.1 packages), installed under `/root/e2e/LOCK`, and reverted to the signed stock RPMs with `rpm -V` clean
after every run. All `e2e-l1-*` qubes, template clones and temp files were removed at the end; management_dispvm and
dom0 features are back to their original values.

Where a PR targets `main`: qubes-core-dom0 `main` (4.4.1) installs on a 4.3.2 dom0 (qubes.xml round trip checked
offline), so core-admin PRs were tested as whole `main` packages (merge base vs PR head). The `main` client needs
qrexec 4.4, so client PRs were tested as release4.3 ports (stated in each README), except #541 (whole `main` stack).

| PR | status | tested | result | proof (tracker) |
|---|---|---|---|---|
| core-admin#1017 | FULL | main RPMs | unknown `+options` -> ProtocolError | proofs/QubesOS__qubes-core-admin__1017 @ c049dbb |
| core-admin#1010 | FULL | main RPMs | protected tags not copied, warning logged | proofs/QubesOS__qubes-core-admin__1010 @ d07a6ff |
| core-admin#1014 | FULL | main RPMs | stale guivm-/audiovm-dom0 tags gone | proofs/QubesOS__qubes-core-admin__1014 @ 993fe4e |
| core-admin#1007 | FULL | main RPMs | identical tar streams; CPU 0.67->0.27 s, 6.0->2.9 s; backup round trip identical | proofs/QubesOS__qubes-core-admin__1007 @ 965608b |
| core-admin#1006 | NEEDS_ATTENTION | main RPMs, base/new x2 + old head | balances 1902/1803 -> 85/22 per 240 s; but a live maxmem raise is picked up after 2.3-2.5 s (main 0.3-0.4 s), not immediately as the 8b194aea commit intends; cause not traced | proofs/QubesOS__qubes-core-admin__1006 @ 8cedad9 |
| core-admin#1005 | FULL (after a fix) | release4.3 RPMs | original head d2474612 hung `qvm-run --dispvm` cleanup (deadlock in our commit 3); fixed by a signed amend, head now 5e6c1d25 (same tree as retested); failed-start disposables removed, regressions pass. PR body bullet now stale (see CLARITY-HANDOFF.md) | proofs/QubesOS__qubes-core-admin__1005 @ bc1ba05 |
| core-admin#1018 | FULL | Sphinx build of release4.3 vs PR | Malformed-table ERRORs gone; full-screen Firefox captures of both pages | proofs/QubesOS__qubes-core-admin__1018 @ 547647d |
| core-admin#1016 | SKIPPED | - | lane P owns it | - |
| admin-client#540 | FULL | 4.3.36 port (RPMs) | `rpm2archive -n` + plain tar; same root.img sha256; user CPU 99->66 s; template boots | proofs/QubesOS__qubes-core-admin-client__540 @ d6e502e |
| admin-client#541 | FULL (with caveat) | whole main stack RPMs | admin.vm.CurrentState after qubesd restart 127 -> 0 (shared host noise in the before window) | proofs/QubesOS__qubes-core-admin-client__541 @ 090448a |
| admin-client#542 | FULL (CI) | test-only: upstream GitLab CI | pylint 4.2: 5x W1508 -> 10.00/10; 892 tests OK | proofs/QubesOS__qubes-core-admin-client__542 @ ae0668f |
| admin-client#543 | FULL | 4.3.36 + clean cherry-pick (RPMs) | paranoid restore: backup-restore-mgmt dropped; admin.vm.List refused | proofs/QubesOS__qubes-core-admin-client__543 @ fd4738b |
| admin-client#545 | FULL | 4.3.36 port (RPMs) | missing volume / bad inner tar / 40 MiB qubes.xml / heavy scrypt header now fail fast; honest restore identical. Note: header scrypt rejection shows the generic "Corrupted backup header" message | proofs/QubesOS__qubes-core-admin-client__545 @ 6220886 |
| desktop-linux-common#83 | FULL | main RPMs | appmenus calls per auto-cleanup disposable 3 -> 1; named unchanged | proofs/QubesOS__qubes-desktop-linux-common__83 @ 9e5f72f |
| desktop-linux-common#84 | FULL | main RPMs | `../` menu-items no longer re-tint another qube's icon; full-screen screenshots | proofs/QubesOS__qubes-desktop-linux-common__84 @ 0dc2a69 |
| notification-proxy#24 | FULL | PR on 1.1.2 agent (fc44 RPM) in a template clone | agent no longer panics; Failed returned; next notification shown (full-screen screenshots) | proofs/QubesOS__qubes-notification-proxy__24 @ f2c4e6f |

## Public actions

- PR body edits (Tested paragraph + 5 trace folds) on core-admin#1017, #1010, #1014, desktop-linux-common#84,
  admin-client#542, made BEFORE the clarity-judgement rule arrived; they still need that judgement (CLARITY-HANDOFF.md).
- Force-push (signed amend of our own commit 3) on core-admin#1005: d2474612 -> 5e6c1d25.
- No other PR bodies were edited: planned add_traces specs for the remaining 10 PRs are in `planned/` for the clarity
  judge (this lane has no subagent tool).

## Side findings

- Another lane briefly created `/etc/qubes/policy.d/29-e2e-I.policy` (uppercase name) on the shared host; while it
  existed qubesd's `admin.vm.Kill` failed with `AccessDenied: invalid filename` (seen in run-1005fix.log, ~15 s).
- The restore DisposableVM of `--paranoid-mode` fails with "Corrupted backup header (hmac verification failed)" when it
  starts with 400 MiB and the host is loaded (scrypt needs 256 MiB); same for stock and PR; 1200 MiB fixed it.
- 4.3 widgets against the 4.4 client log `no such method: 'admin.vm.device.webcam.Attached'` (unrelated).
