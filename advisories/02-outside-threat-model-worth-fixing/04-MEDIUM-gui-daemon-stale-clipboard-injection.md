# Clipboard: a qube you once copied from can later plant its own text in the Qubes clipboard

A compromised qube can replace or erase the Qubes global clipboard after you copy from it once. The fix is `qubes-gui-daemon` 4.3.20 from [QSB-127][qsb127], which dom0 gets as the package `qubes-gui-dom0`. It has been in the stable `current` repositories since 16 December 2026, so a normal update installs it.

Qubes OS treats this as a security issue: the Qubes Security Team issued [QSB-127][qsb127] for this clipboard injection. The attacker is a compromised qube that withholds its answer to your copy request and sends it later. dom0 then accepts the late answer as the global clipboard, so your next paste puts the attacker's text into another qube. The attack needs an earlier copy in the attacker's qube and a paste without a fresh copy. This audit showed it in a test harness built from the real dom0 source, not on a live system.

For that reason the second review pass of this repository placed the page in the outside-threat-model folder. dom0 also shows a notification naming the source qube. The path is kept so that links to the page keep working. That placement follows the bar of this repository, not an assessment by the Qubes OS project.

| Status | 17 December 2026 |
|---|---|
| Severity | MEDIUM |
| Threat model | The Qubes OS project issued [QSB-127][qsb127] for it. This repository placed the page outside by its own bar. |
| Shown by | A test harness that compiles the real dom0 source (`xside.c`) with AddressSanitizer, UBSan and LeakSanitizer. Not reproduced on a live Qubes OS system. |
| Fixed upstream | `qubes-gui-daemon` 4.3.20, in the testing repositories since 5 December 2026 and in the stable `current` repositories since 16 December 2026 ([updates-status#7078][us7078]). |
| Patch of this audit | Repaired in the second review pass. It targets `<= v4.3.18`. |
| Workaround | [WORKAROUNDS.md, section 12][wa12] |

## Plain-English summary

When you press `Ctrl+Shift+C` in a qube, dom0 asks that qube for its clipboard and waits for the answer. That request never expires.

A compromised qube can stay silent after you press `Ctrl+Shift+C` in it, and answer much later. If you pasted in between, dom0 accepts that late answer as the new Qubes global clipboard. If you then press `Ctrl+Shift+V` without copying again, you paste the attacker's text into another qube.

The same weakness lets the late answer wipe something you copied from another qube in the meantime.

The attacker cannot read another qube's clipboard this way. They can only replace or erase it.

## Official status: QSB-127

Checked on 8 December 2026: the Qubes Security Team published [QSB-127][qsb127] ("Global clipboard injection") for the clipboard injection reported from this audit. The bulletin is dated 5 December 2026 and was revised and re-signed on 7 December. It names `qubes-gui-daemon` 4.3.20 as the fix and credits: "The issue was first reported by hippalecryon, followed soon after by faycalbaklouti."

The bulletin describes two cases: content injected after a paste emptied the global clipboard, and the clipboard cleared by an invalid copy reply. It also describes the X11 time wrap that made the old QSB-13 check ineffective after about 50 days of uptime. Whether every case on this page is one of the bulletin's cases was not checked one by one.

To see whether you have the fix, run `rpm -q qubes-gui-dom0 qubes-gui-daemon` in dom0. Versions older than `4.3.20` do not have it. After updating, the same command shows `4.3.20` or later. Restart running qubes as the bulletin says.

## Affected shipped packages

| Where | Package | Observed |
|---|---|---|
| dom0 | `qubes-gui-dom0` | `4.3.18-1.fc41.x86_64` is installed on the test system. |

`4.3.20-1.fc41` has the clipboard fixes from upstream. It has been in `current-testing` and `security-testing` since 5 December 2026 and in `current` since 16 December 2026. It was tested only in the source harness, not live.

The review confirmed the logic in upstream `main` and in source tag `v4.3.19`. In tag `v4.3.18` the pending request is likewise cleared in only one place after start-up (`gui-daemon/xside.c:1324`).

The tests ran against a build of the upstream source (base commit `9d1dc96`), not against the installed dom0 binary.

## Real-world impact

The attacker is a compromised qube in which you pressed `Ctrl+Shift+C` at least once since it started. The sequence from the test harness is:

1. You press `Ctrl+Shift+C` in qube A. A is compromised and does not answer.
2. You copy something in qube B and paste it into qube C. This works normally.
3. A now sends its late answer. dom0 accepts it, and A's text becomes the global clipboard.
4. You press `Ctrl+Shift+V` again without a new copy. A's text is pasted.

The pasted text is whatever the attacker chose, for example a command in a terminal of a qube you trust, or a different payment address.

The attack needs your earlier copy in the attacker qube and a paste that is not preceded by a fresh copy. The `qubes.ClipboardPaste` policy still applies.

### Related, lower severity: memory growth in dom0

Clipboard answers that dom0 discards were not freed. In the harness, 100 discarded answers left 100,000 bytes allocated. A compromised qube can repeat this to use up memory in dom0 (or the interface qube) once you have pressed `Ctrl+Shift+C` in it. This only affects availability. The review placed it outside the threat-model folder. The same patch fixes it.

## Upstream fix and harness re-test

On 5 December 2026 upstream merged 9 clipboard fixes into `main` at `4d8c2519ec`. The same fixes are in release `v4.3.20` (`0542143e1b`). Among them:

| Commit on `main` / `release4.3` | Subject |
|---|---|
| `432a384` / `ac7598d` | "fix error handling on oversize/empty clipboard responses" |
| `685c652` / `fdfded3` | "fix memory leak in clipboar handling" |
| `4209719` / `3222ec7` | "do not allocate buffer for oversized clipboard data" |
| `115400b` / `cd97afd` | "use paste event time when saving metadata on paste" |

In `v4.3.20` the reply handler clears the pending request on every reply (`xside.c:1311`). It handles empty or oversized replies only after taking the clipboard lock and passing the wrap-safe timestamp check (`xside.c:1316-1328`). Both line numbers are on `release4.3`.

Both revisions were re-tested on 11 December 2026 with the original 15-case `test-xside` harness. It builds the real `xside.c` in Fedora 41 with `-Wall -Wextra -Werror`, ASan and UBSan. `main` at `4d8c2519ec` passes 10 of 15 cases. `v4.3.20` at `0542143e1b` passes 8 of the 13 cases that apply to it. The two image-clipboard cases are N/A on `v4.3.20` because that release has no image clipboard code. They are not counted as passes.

| Case group | `main` | `v4.3.20` |
|---|---|---|
| Leak of discarded replies | pass | pass |
| Two stale text replies, empty and oversized | pass, pass | pass, pass |
| Reply after paste | pass | pass |
| Reply across X timer wrap | pass | pass |
| Reply one hour after request | **fail**, reply accepted | **fail**, reply accepted |
| Prompt reply control | pass | pass |
| Two stale image cases | pass, pass | N/A |
| Two metadata cases | pass, pass | pass, pass |
| Cardinal property allocation | fail, UBSan size error | fail, UBSan size error |
| Three window management cases | fail, fail, fail | fail, fail, fail |
| Total | 10 of 15 | 8 of 13 |

This repository has no per-case log of the 11 December re-run. The two passes in the stale-reply row follow from the totals.

The upstream changes fix the tested stale replies across copy and paste operations and the discarded-reply memory leak. A reply arriving one hour after the copy request is still accepted on both revisions, because upstream did not add the 30-second request expiry of the harness. The other failures are older hardening cases (a cardinal property allocation size and three window-management cases), not clipboard regressions. This is a harness result, not a live dom0 test.

The package `qubes-gui-daemon-4.3.20-1.fc41` has been in the testing repositories since 5 December 2026 and in the stable repositories since 16 December 2026. The patch of this audit and the [verified userspace patch](../../patches/verified/userspace-c/README.md) target `<= v4.3.18`. The verified userspace patch no longer applies to `v4.3.20`.

## Step-by-step verification

The current patch has its own record ([rebuild record](../../verification/adversarial-review/second-pass/patch-evidence/qubes-gui-daemon/summary.md)). Each of its 15 commits has a test that fails on the code before it and passes after it. On the code before the fix the harness shows the injection: in "reply after paste is discarded", a late reply refilled the clipboard after a paste. In "empty stale reply keeps newer clipboard", the newer copy was wiped.

All 34 harness tests pass on the applied series: 22 `test-xside`, 3 double-buffer and 7 `pacat` checks, and 2 pytest tests. The 9 existing upstream tests give the same results with and without the series. The maintainer of this repository re-ran the tests commit by commit on 30 November 2026. At the tip of the series all 32 C checks passed, and the pytest run exited 0 ([re-runs](../../verification/adversarial-review/second-pass/patch-evidence/maintainer-reverify-r4/README.md)).

A harness log excerpt is in [`traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt`](../../traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt), with its replay [`.cast`](../../traces/03-gui-daemon-stale-clipboard-and-memory-leak.cast). The excerpt is short and ends mid-line. Use the evidence file for the full picture.

What has not been done: nobody pressed the keys on a real Qubes OS desktop and watched the wrong text arrive. The evidence file says so itself.

To check your own system, see [Check and protect: clipboard][wa12].

## Verified fix

[`patches/qubes-gui-daemon.patch`][patch] has 15 single-change commits, from `c2e798a` to `31e3cb1`. A backport for the 4.3 line is in [`patches/backports/`](../../patches/backports/README.md). Both target `<= v4.3.18`. Upstream `v4.3.20` carries its own clipboard fixes, which [QSB-127][qsb127] names as the fix.

The current patch keeps the six clipboard changes of the first version, which the fold below describes, with a time check that works for any gap:

| Change | Effect |
|---|---|
| Request expiry | A copy request now expires after 30 seconds. |
| Pending request | Every answer clears the pending request. |
| Lock and check first | dom0 takes the clipboard lock and checks the timestamp before it clears anything. |
| Paste counts | A paste is recorded as a clipboard operation, so an answer that arrives after a paste is discarded. |
| Clock wrap | The timestamp comparison handles the 32-bit X11 clock wrapping around. |
| Leak | Discarded answers are freed. |

The other commits of the patch fix unrelated bugs: the icon receiver size check, audio proxy error paths and window placement. The first version carried them in the same commit. The 30-second timeout is a judgment call, and the evidence file explains the choice. The current patch has unit and harness proof only: it has not run on a live dom0, and no hostile review of it has been done yet.

<details>
<summary>The first version of the fix and its tests, withdrawn in the second review pass</summary>

The first harness was written for the first version of the fix. On the code before that fix, 14 of 15 `test-xside` cases fail. Among them are three named cases and the leak of 100,000 bytes. "reply after paste is discarded" is the injection above. "empty stale reply keeps newer clipboard" is the wipe. In "expired request is discarded", a reply one hour late is accepted.

With that first version, all 36 checks pass: 15 `test-xside`, 4 `test-double-buffer`, 6 `test-pacat`, 11 pytest. The leak test reports `live heap growth after 100 replies: 0 bytes`.

The before and after table, and how the harness works, are in [`patches/gui-daemon-evidence.md`](../../patches/gui-daemon-evidence.md). That file was written for the first version of the fix, commit `4210829`. Its revision `8d1ecfd` was published next, and the 36 checks were run again against it on 30 November 2026. All passed.

That revision was the patch published before the second review pass: one commit, `8d1ecfd`, across 13 files. The second review pass withdrew it, because its timestamp comparison refused all copy and paste once the last clipboard use was more than about 24.9 days old. The current patch keeps the same fixes as 15 separate commits ([rebuild record](../../verification/adversarial-review/second-pass/patch-evidence/qubes-gui-daemon/summary.md)).

</details>

## Immediate workaround

There is no setting that turns this off. Until `qubes-gui-daemon` `4.3.20` or later is installed, three habits remove the conditions the attack needs. `4.3.20` carries the clipboard fixes from upstream, but in the harness re-test above it still accepts a reply one hour late.

1. Copy again immediately before every paste. Do not press `Ctrl+Shift+V` a second time for the same copy.
2. Avoid `Ctrl+Shift+C` inside qubes you do not trust.
3. If you did copy from an untrusted qube, shut that qube down when you are finished. The pending request is held by that qube's own GUI daemon process in dom0 and disappears with it.

Details and the version check: [WORKAROUNDS.md, section 12][wa12].

## Technical details

Line numbers refer to upstream `main` at `9d1dc96`, `gui-daemon/xside.c`.

| Item | Location | Notes |
|---|---|---|
| Request never expires | `1357-1368`, `1374-1380`, `1409` | The pending-request flag is cleared only on the success path at `1409`. The oversized, empty and discard exits leave it set. |
| Clear before check | `1357-1370` | The oversized and empty exits clear the clipboard before taking the lock and without the timestamp check, so a stale answer can wipe a newer clipboard. |
| Paste moves the stored time backwards | `1032`, `1122`, `1272`, `1761` | Paste stamps the clipboard with the last copy time of the pasting daemon, so an older request passes the freshness check afterwards. |
| Discarded answers not freed | `1374-1380` | The buffer allocated at `1345` is not released on this exit. |

## What the reviews said

In the second review pass both reviewers downgraded the clipboard issue, one to MEDIUM and one to LOW, and placed the memory growth outside the threat model as LOW. The fold has the details and the links.

<details>
<summary>What each review found, the review records and the first-pass audit notes</summary>

The first review confirmed the stale clipboard injection from source in `main` and `v4.3.19` and kept it in the threat-model folder. Its caveats: it "needs an earlier user copy on the attacker qube and a second paste without a new copy", and no runtime reproduction was seen. It confirmed the memory growth as denial of service only. It downgraded the 10 MB image claim because that does not affect 4.3.2. At the time of that review no patch existed. The second and third reviews did not cover this component.

In the second review pass the ledger moved both items out of the threat-model folder. The repaired patch had no separate code review.

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md).

Second pass: rows QSB05-CLIPBOARD (the clipboard issue) and QSB05-LEAK (the memory growth) of the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). The Claude reviewer rated the clipboard issue MEDIUM and Gemini LOW.

Original first-pass audit notes: [`audit/phase1/gui-daemon.md`](../../audit/phase1/gui-daemon.md).

The verified userspace patch named above is `w2-5-05` in that index.

</details>

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether these GUI daemon and window-manager bugs could let a qube take over the instruction pointer (`RIP`) of the daemon. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The bugs change window borders or clipboard state, or end in a clean `exit(1)`, and none of the tested cases corrupted memory. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check inspected the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary with `readelf` and `elf_cfg_check.py`. It also used the mechanism checks `M3`/`M7` ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md)) and `M2` ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md)). The binary has PIE, Full RELRO (`BIND_NOW`), NX and Intel CET (`IBT, SHSTK`), and `0` untrusted format strings.

It has `0` dynamic indirect calls across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` and `handle_clipboard_*`. `update_work_area` exits or `goto`s before indexing `scratch[0..3]` when `_NET_WORKAREA` is short.

`42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings.

Across all `84` forked `pc_guard` runs, `canary_hits = 0` and `PC_CONTROLLED = 0`. The runs cover GCC and Clang, before the fix and with `-DFIX_APPLIED` after it.

The proof index files this result as Class A1: no tested case gave `PC` control, before or after the fix (`PC_CONTROLLED = 0`).

The proof is [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The second review pass moved this page out of the Qubes threat-model folder. |
| 30 November 2026 | The first patch (commit `8d1ecfd`) was withdrawn and has been repaired. Its time check stopped all copy and paste once the last clipboard use was more than about 24.9 days old. |
| 8 December 2026 | The official status was added: the Qubes OS project published QSB-127 for this clipboard injection. |
| 15 December 2026 | The harness table listed the empty and the oversized stale reply as one case. The totals of 10 of 15 and 8 of 13 count them as two. |

One further claim from the first audit does not apply to Qubes OS 4.3.2: the crash when pasting an image larger than about 10 MB. Image clipboard support is absent in `v4.3.19`.

[qsb127]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt
[us7078]: https://github.com/QubesOS/updates-status/issues/7078
[patch]: ../../patches/qubes-gui-daemon.patch
[wa12]: ../WORKAROUNDS.md#12-clipboard-copy-again-before-every-paste

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
