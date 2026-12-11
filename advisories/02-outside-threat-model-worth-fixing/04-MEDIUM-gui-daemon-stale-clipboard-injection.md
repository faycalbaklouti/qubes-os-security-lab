# Clipboard: a qube you once copied from can later plant its own text in the Qubes clipboard

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** Shown only in a test harness, and dom0 shows a notification naming the source qube. **The first patch was withdrawn and has now been repaired:** its time check stopped all copy and paste once the last clipboard use was more than about 24.9 days old. The repaired [`qubes-gui-daemon.patch`](../../patches/qubes-gui-daemon.patch) works for any gap and was re-tested; a backport for the 4.3 line is in [`patches/backports/`](../../patches/backports/README.md). Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

> **Official status (checked 8 December 2026):** the Qubes Security Team published [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt) ("Global clipboard injection", dated 5 December 2026; revised and re-signed on 7 December) for the clipboard injection reported from this audit. It names `qubes-gui-daemon` 4.3.20 as the fix and credits: "The issue was first reported by hippalecryon, followed soon after by faycalbaklouti." The bulletin describes two cases (content injected after a paste emptied the global clipboard, and the clipboard cleared by an invalid copy reply) plus the X11 time wrap that made the old QSB-13 check ineffective after about 50 days of uptime; whether every case on this page is one of the bulletin's cases was not checked one by one. **This page keeps its path in folder `02` for link stability and because this repository showed the issue only in a test harness, not live; that is this repository's own bar, not Qubes' assessment.** Am I affected? In `dom0`: `rpm -q qubes-gui-dom0 qubes-gui-daemon` — versions older than `4.3.20` do not have the fix. After updating, the same command shows `4.3.20` or later; restart running qubes as the bulletin says.

> **Upstream status (5 December 2026; harness re-test 11 December 2026):** `QubesOS/qubes-gui-daemon` merged 9 clipboard fixes into `main` (`4d8c2519ec`) and `release4.3` `v4.3.20` (`0542143e1b`), among them `432a384` / `ac7598d` "fix error handling on oversize/empty clipboard responses", `685c652` / `fdfded3` "fix memory leak in clipboar handling", `4209719` / `3222ec7` "do not allocate buffer for oversized clipboard data" and `115400b` / `cd97afd` "use paste event time when saving metadata on paste". In `v4.3.20`, `handle_clipboard_data()` clears the pending request on every reply (`xside.c:1311` on `release4.3`) and handles empty or oversized replies only after taking the clipboard lock and passing the wrap-safe timestamp check (`xside.c:1316–1328`). **Re-tested 11 December 2026 with the original 15-case `test-xside` harness** (real `xside.c` built in Fedora 41 with `-Wall -Wextra -Werror`, ASan and UBSan): `main` (`4d8c2519ec`) passes 10 of 15 cases, and `v4.3.20` (`0542143e1b`) passes 8 of the 13 cases that apply to it. The two image-clipboard cases are N/A on `v4.3.20` because that release has no image clipboard code; they are not counted as passes. Upstream's changes fix the tested stale replies across copy and paste operations and the discarded-reply memory leak. A reply arriving one hour after the copy request is still accepted on both revisions, because upstream did not add the harness's 30-second request expiry. The other failures are older hardening cases (a cardinal property allocation size and three window-management cases), not clipboard regressions. This is a harness result, not a live dom0 test.
>
> | Case group | `main` `4d8c2519ec` | `v4.3.20` `0542143e1b` |
> |---|---|---|
> | Discarded-reply leak | pass | pass |
> | Empty or oversized stale text reply | pass | pass |
> | Reply after paste | pass | pass |
> | Reply across X timer wrap | pass | pass |
> | Reply one hour after request | **fail, reply accepted** | **fail, reply accepted** |
> | Prompt reply control | pass | pass |
> | Two stale image cases | pass, pass | N/A |
> | Two metadata cases | pass, pass | pass, pass |
> | Cardinal property allocation | fail (UBSan size error) | fail (UBSan size error) |
> | Three window-management cases | fail, fail, fail | fail, fail, fail |
> | Total | 10 of 15 | 8 of 13 applicable |
>
> `qubes-gui-daemon-4.3.20-1.fc41` is in `current-testing`/`security-testing` since 5 December 2026. `patches/qubes-gui-daemon.patch` and the verified [`w2-5-05`](../../patches/verified/userspace-c/README.md) patch target `<= v4.3.18`; `w2-5-05` no longer applies to `v4.3.20`.

| | |
|---|---|
| **Severity** | MEDIUM |
| **Qubes threat model** | Outside, as decided in the second review pass: it was shown only in a test harness, and dom0 shows a notification naming the source qube. **Qubes itself issued [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt) for this clipboard injection** (see the status note above); this repository keeps the page in folder `02` only by its own bar (no live run). |
| **How it was proven** | Test harness that compiles the real dom0 source (`xside.c`) with AddressSanitizer, UBSan and LeakSanitizer. Not reproduced on the live Qubes lab. |
| **Hostile review** | Second pass: both reviewers downgraded the clipboard issue (QSB05-CLIPBOARD: Claude lane MEDIUM, Gemini LOW) and placed the memory growth (QSB05-LEAK) outside the threat model as LOW. The ledger moved both out of the threat-model folder. The repaired patch had no separate code review; the maintainer re-ran its tests commit by commit. |
| **Fix** | [`patches/qubes-gui-daemon.patch`](../../patches/qubes-gui-daemon.patch), repaired in the second pass (15 single-change commits); a 4.3 backport is in [`patches/backports/`](../../patches/backports/README.md); both target `<= v4.3.18`. Upstream `v4.3.20` carries its own clipboard fixes, which [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt) names as the fix (see the status notes above). |

## Plain-English summary

When you press `Ctrl+Shift+C` in a qube, dom0 asks that qube for its clipboard and waits for the answer. That request never expires.

A compromised qube can stay silent after you press `Ctrl+Shift+C` in it, and answer much later. Under the right conditions dom0 accepts that late answer as the new Qubes global clipboard. If you then press `Ctrl+Shift+V` without copying again, you paste the attacker's text into another qube.

The same weakness lets the late answer wipe something you copied from another qube in the meantime.

The attacker cannot read another qube's clipboard this way. They can only replace or erase it.

## Affected shipped packages

| Where | Package | What we know |
|---|---|---|
| dom0 | `qubes-gui-dom0` | `4.3.18-1.fc41.x86_64` is installed on the lab (`4.3.20-1.fc41`, with upstream's clipboard fixes, has been in `current-testing`/`security-testing` since 5 December 2026; it was tested only in the source harness above, not live). The review confirmed the logic in upstream `main` and in source tag `v4.3.19`. In tag `v4.3.18` the pending request is likewise cleared in only one place after start-up (`gui-daemon/xside.c:1324`). |

The tests ran against a build of the upstream source (base commit `9d1dc96`), not against the installed dom0 binary.

## Real-world impact

- **Who can attack:** a compromised qube in which you pressed `Ctrl+Shift+C` at least once since it started.
- **What has to happen:** the sequence from the test harness is:
  1. You press `Ctrl+Shift+C` in qube A. A is compromised and does not answer.
  2. You copy something in qube B and paste it into qube C. This works normally.
  3. A now sends its late answer. dom0 accepts it, and A's text becomes the global clipboard.
  4. You press `Ctrl+Shift+V` again without a new copy. A's text is pasted.
- **What the attacker gains:** text of their choice lands in a qube you trust, for example a command in a terminal or a different payment address.
- **Limits:** it needs your earlier copy in the attacker qube and a paste that is not preceded by a fresh copy. The `qubes.ClipboardPaste` policy still applies.

### Related, lower severity: memory growth in dom0

Clipboard answers that dom0 discards were not freed. In the harness, 100 discarded answers left 100,000 bytes allocated. A compromised qube can repeat this to use up memory in dom0 (or the GUI qube) once you have pressed `Ctrl+Shift+C` in it. This only affects availability. The review placed it outside the threat-model folder. The same patch fixes it.

One further claim from the first audit does not apply to Qubes 4.3.2: the crash when pasting an image larger than about 10 MB. Image clipboard support is absent in `v4.3.19`.

## Step-by-step verification

What the recorded evidence shows:

- **Before the fix:** 14 of 15 `test-xside` cases fail. Among them: "reply after paste is discarded" (the injection above), "empty stale reply keeps newer clipboard" (the wipe), "expired request is discarded" (a reply one hour late is accepted), and the leak of 100,000 bytes.
- **After the fix:** all 36 checks pass: 15 `test-xside`, 4 `test-double-buffer`, 6 `test-pacat`, 11 pytest. The leak test reports `live heap growth after 100 replies: 0 bytes`.

Where to read it:

- Before and after table, and how the harness works: [`patches/gui-daemon-evidence.md`](../../patches/gui-daemon-evidence.md). That file was written for the first version of the fix (commit `4210829`). The published patch is a later revision (commit `8d1ecfd`). The 36 checks were run again against `8d1ecfd` while this page was written, and all passed.
- Harness log excerpt: [`traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt`](../../traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt) and its replay [`.cast`](../../traces/03-gui-daemon-stale-clipboard-and-memory-leak.cast). The excerpt is short and ends mid-line; use the evidence file for the full picture.

What has not been done: nobody pressed the keys on a real Qubes desktop and watched the wrong text arrive. The evidence file says so itself.

To check your own system, see [Check and protect: clipboard](../WORKAROUNDS.md#12-clipboard-copy-again-before-every-paste).

## Verified fix

> **Second review pass:** the patch described below (commit `8d1ecfd`) was withdrawn: its timestamp comparison refused all copy and paste once the last clipboard use was more than about 24.9 days old. The repaired patch keeps these fixes as 15 separate commits, with a time check that works for any gap ([evidence](../../verification/adversarial-review/second-pass/patch-evidence/qubes-gui-daemon/summary.md)). The list below describes the first version.

[`patches/qubes-gui-daemon.patch`](../../patches/qubes-gui-daemon.patch) (commit `8d1ecfd`, 13 files):

- A copy request now expires after 30 seconds.
- Every answer clears the pending request.
- dom0 takes the clipboard lock and checks the timestamp before it clears anything.
- A paste is recorded as a clipboard operation, so an answer that arrives after a paste is discarded.
- The timestamp comparison handles the 32-bit X11 clock wrapping around.
- Discarded answers are freed.

Things a maintainer should know before applying it:

- The patch also carries unrelated fixes in the same commit (icon receiver size check, audio proxy error paths, window placement). It is not minimal.
- The 30-second timeout is a judgment call. The evidence file explains the choice.
- It has unit and harness proof only. It has not run on a live dom0 and has not been through hostile review.

## Immediate workaround

There is no setting that turns this off. Until `qubes-gui-daemon` `4.3.20` or later (upstream's clipboard fixes; the harness re-test above still accepts a reply one hour late) is installed, three habits remove the conditions the attack needs:

1. Copy again immediately before every paste. Do not press `Ctrl+Shift+V` a second time for the same copy.
2. Avoid `Ctrl+Shift+C` inside qubes you do not trust.
3. If you did copy from an untrusted qube, shut that qube down when you are finished. The pending request is held by that qube's own GUI daemon process in dom0 and disappears with it.

Details and the version check: [WORKAROUNDS.md, section 12](../WORKAROUNDS.md#12-clipboard-copy-again-before-every-paste).

## Technical details

Line numbers refer to upstream `main` at `9d1dc96`, `gui-daemon/xside.c`.

| Item | Location | Notes |
|---|---|---|
| Request never expires | `1357-1368`, `1374-1380`, `1409` | The pending-request flag is cleared only on the success path at `1409`. The oversized, empty and discard exits leave it set. |
| Clear before check | `1357-1370` | The oversized and empty exits clear the clipboard before taking the lock and without the timestamp check, so a stale answer can wipe a newer clipboard. |
| Paste moves the stored time backwards | `1032`, `1122`, `1272`, `1761` | Paste stamps the clipboard with the pasting daemon's last copy time, so an older request passes the freshness check afterwards. |
| Discarded answers not freed | `1374-1380` | The buffer allocated at `1345` is not released on this exit. |

## What the reviews said

- First review ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md)): the stale clipboard injection is confirmed from source in `main` and `v4.3.19`, kept in the threat-model folder, with the caveat that it "needs an earlier user copy on the attacker qube and a second paste without a new copy" and that no runtime reproduction was seen. The memory growth is confirmed as denial of service only. The 10 MB image claim was downgraded because it does not affect 4.3.2. At the time of that review no patch existed.
- The second and third reviews did not cover this component.

Original first-pass audit notes: [`audit/phase1/gui-daemon.md`](../../audit/phase1/gui-daemon.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 (structurally absent `PC` control both pre-fix and post-fix: `PC_CONTROLLED = 0`)
- **What the proof shows:** In plain English: these GUI daemon and window-manager bugs affect window borders, clipboard state, or cause a clean `exit(1)` — none of them corrupts memory or controls `RIP`. Inspection of the signed Fedora 41 `qubes-guid` `4.3.20-1.fc41` binary (`readelf` + `elf_cfg_check.py`, plus [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M3`/`M7` and [Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`) confirms PIE, Full RELRO (`BIND_NOW`), NX, Intel CET (`IBT, SHSTK`), `0` untrusted format strings, and **`0` dynamic indirect calls** across `handle_map`, `do_shm_update`, `moveresize_vm_window`, `update_work_area` (which exits or `goto`s *before* indexing `scratch[0..3]` when `_NET_WORKAREA` is short), and `handle_clipboard_*`, while `42/42` Python GUI helper files pass `py_ast_boundary_check.py` with `0` findings. Across all `84` forked `pc_guard` runs (GCC & Clang, pre-fix & `-DFIX_APPLIED` post-fix), `canary_hits = 0` and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-09-11316-p4-gui-daemon.md`](../../verification/pc-control-proofs/proofs/lane-09-11316-p4-gui-daemon.md) (JSON verdict: [`lane-09-11316-p4-gui-daemon.json`](../../verification/pc-control-proofs/verdicts/lane-09-11316-p4-gui-daemon.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
  ```

