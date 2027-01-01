# Intel Xe SR-IOV PF/VF isolation: audit and 17-patch RFC series

This page covers 10 SR-IOV PF/VF isolation bugs in the Intel Xe graphics driver of Linux, and a 17-patch RFC series that fixes eight of them. The driver lives in `drivers/gpu/drm/xe`. Each bug is present in the Qubes kernel `v7.3.9` and in upstream Linux. The upstream base is commit `4282ca8931bb8199f569bb2bb46752b22b6b31f4`. The two bugs without a patch are explained in the table below.

The series is revision 4 and sits in this public tracker so upstream maintainers and Qubes users can review it. The 13 fixes are patches `0001` to `0013`. The 4 KUnit test commits are `0014` to `0017`. An earlier candidate patch for the MERT catastrophic-error handler is dropped. The commit that sets that wedge policy cites BSpec 74625, so the documented behaviour stays.

Nothing here ran on Intel GPU hardware. The tests are UML KUnit runs and ASan/UBSan models of extracted driver code. No end-to-end exploit was shown, so this page makes no claim of a demonstrated security impact. The Limitations section lists what is not covered.

## Findings and patches

| Finding | What goes wrong | Patches | Status |
|---|---|---|---|
| `XE-SRIOV-01` | VF VRAM is handed to a VF without being cleared, so it can hold stale data | `0001` | Fixed |
| `XE-SRIOV-02` | A VF can make the PF queue unlimited relay requests, send replies twice after a failed send, and flood the host log with malformed messages that have no ratelimit, which on debug builds also captures a CT snapshot. The G2H channel itself does not break | `0007`, `0008`, `0009` | Fixed |
| `XE-SRIOV-03` | The adverse-event handler takes the PF master mutex while holding the GuC CT lock, which is a lock order inversion | `0005` | Fixed |
| `XE-SRIOV-04` | VF LMEM is freed while the LMTT still maps it, and the MERT TLB is not invalidated when pages are dropped | `0003`, `0004` | Fixed |
| `XE-SRIOV-05` | LMTT page tables are freed twice or used after free when an allocation fails | `0002` | Fixed |
| `XE-SRIOV-06` | GuC relay teardown leaves queued actions behind and does not cancel the worker | `0010` | Fixed |
| `XE-SRIOV-07` | MERT catastrophic error handler wedges the whole GPU | none | Documented policy kept, candidate patch dropped |
| `XE-SRIOV-08` | Migration packet handling: NULL dereference, packets without storage, empty VRAM packet, double free, and a reader left waiting after an interrupted save (sub-issue 08C is already fixed upstream) | `0011`, `0012`, `0013` | Fixed, except zero-size GGTT, MMIO and GuC packets |
| `XE-SRIOV-09` | The control worker requeues a VF while it waits for PAUSE_DONE | `0006` | Fixed |
| `XE-SRIOV-10` | The GGTT TLB is not invalidated when VF GGTT regions are released. Upstream mitigates this only on `GRAPHICS_VERSION(3510)` B0 and later, through `Wa_14028597154` | none | Low-priority defense-in-depth, left unpatched in this series |

## The 17 patches

The cover letter and the 17 patch files sit next to this page, under the names listed in `MANIFEST.json`.

| Patch | Commit subject | Finding | Evidence |
|---|---|---|---|
| `0001` | drm/xe/pf: Clear VF LMEM when provisioning it | `XE-SRIOV-01` | Harness |
| `0002` | drm/xe/lmtt: Drop the whole page table tree on allocation failure | `XE-SRIOV-05` | Harness |
| `0003` | drm/xe/lmtt: Also invalidate the MERT TLB when dropping pages | `XE-SRIOV-04` | Harness |
| `0004` | drm/xe/pf: Unmap VF LMEM before releasing it | `XE-SRIOV-04` | Harness |
| `0005` | drm/xe/pf: Don't take the PF master mutex from the adverse event handler | `XE-SRIOV-03` | KUnit with lockdep |
| `0006` | drm/xe/pf: Don't spin the control worker while waiting for PAUSE_DONE | `XE-SRIOV-09` | KUnit |
| `0007` | drm/xe/guc_relay: Fix replies to failed incoming actions | `XE-SRIOV-02` | KUnit |
| `0008` | drm/xe/guc_relay: Limit incoming requests queued per VF | `XE-SRIOV-02` | KUnit |
| `0009` | drm/xe/guc_relay: Don't fail the G2H message for a bad VF message | `XE-SRIOV-02` | KUnit |
| `0010` | drm/xe/guc_relay: Flush and free incoming actions on teardown | `XE-SRIOV-06` | KUnit |
| `0011` | drm/xe/pf: Drop a migration packet that failed to initialize | `XE-SRIOV-08` (A1, A2) | KUnit |
| `0012` | drm/xe/pf: Reject an empty VRAM migration packet | `XE-SRIOV-08` (B, E) | KUnit and harness |
| `0013` | drm/xe/pf: Fail an interrupted VF save instead of leaving the reader waiting | `XE-SRIOV-08` (D) | KUnit |
| `0014` | drm/xe/tests: Cover the GuC relay limits, replies and teardown | tests for `0007` to `0010` | 11 new relay cases |
| `0015` | drm/xe/tests: Cover rejected migration packet writes | tests for `0011`, `0012` | 6 new packet cases |
| `0016` | drm/xe/tests: Add tests for the PF control state machine | tests for `0006`, `0013` | 12 control cases |
| `0017` | drm/xe/tests: Add a lock order test for PF adverse events | test for `0005` | 1 monitor case |

Before the fixes, 19 of the 22 harness scenarios fail. With the fixes, all 22 pass. On the tests-only tree, the KUnit suites fail as shown in the decisive lines below. With the full series, all 45 focused cases pass.

## Tree identities

| Item | Value |
|---|---|
| Base commit | `4282ca8931bb8199f569bb2bb46752b22b6b31f4` |
| Final tip | `94f28c8abc32089c48872b98964ab88098be5554` |
| Final tree | `74ec26f2c7215aee4c461671dc7d4dd000c1f964` |
| Commits | 13 fixes plus 4 test commits, 17 RFC patches |
| Trailers | zero `Signed-off-by`, zero `Co-authored-by` |
| SHA-256 digests in `MANIFEST.json` | 121, all verified by the Round 4 review |
| Replay | the 17 exported patches, applied in order from the base, reproduce every commit tree and the final tree |

The series carries no `Signed-off-by` on purpose. It is in anonymous RFC format, and the cover letter asks a maintainer to take the patches over.

## What was verified, and how

These are different kinds of evidence. They are not merged into one claim.

| Check | Result |
|---|---|
| Fresh `ARCH=um W=1` build of `drivers/gpu/drm/xe/` | 173 objects, 0 diagnostics. Each of the 17 commits also builds clean on its own. |
| UML KUnit, `7.4.0-g94f28c8abc32`, with `CONFIG_PCI_IOV`, KASAN and lockdep | 45 of 45 focused cases pass: packet 7, control 12, relay 25, monitor 1. Zero kernel WARN lines. |
| Regression check against the previous round | The old tip `ad4f5185662c` fails `save_reset_right_after_finish_keeps_the_save_saved`. The new tip passes it. |
| Full xe KUnit run, base | 857 tests: 799 passed, 44 failed, 14 skipped |
| Full xe KUnit run, series tip | 887 tests: 829 passed, 44 failed, 14 skipped |
| ASan/UBSan extracted-C harnesses | 22 of 22 scenarios pass: LMTT 7, configuration 11, VRAM 4. The previous tip fails only the new scenario, with `ret=0 stale=2` where the tip now gives `ret=-110 stale=2`. |
| `scripts/checkpatch.pl --strict --no-signoff` | 0 errors, 0 checks, 2 warnings. Both are new-file reminders on `0016` and `0017`, already covered by `MAINTAINERS:13603`. All 14 `Fixes:` lines matched 9 commits. |

The 44 full-suite failures are the same test names on base and tip. They are the `xe_log` suites, where the fake device init returns `-ENODEV`. The same 14 tests skip on both. The series adds 30 test cases and changes one existing relay test, as described in the limitations.

The Round 4 review also replayed the extracted finish, cleanup and drain code for patch `0013` under ASan/UBSan. It checked five orderings of reset, read, finish and READY. It replayed the provisioning mode change for patch `0004` with a timeout at each of six release positions. The first error was kept every time.

The four focused suites were also run five more times on the series tree. Every run passed.

## Decisive lines

<details>
<summary>KUnit counters, tests-only tree against the full series</summary>

```text
  prefix: pf_relay: Ran 25 tests: passed: 16, failed: 9 | pf_control: Ran 12 tests: passed: 2, failed: 10 | pf_monitor: Ran 1 tests: failed: 1 | sriov_packet: Ran 7 tests: passed: 1, crashed: 6, errors: 7
  series: pf_relay: Ran 25 tests: passed: 25 | pf_control: Ran 12 tests: passed: 12 | pf_monitor: Ran 1 tests: passed: 1 | sriov_packet: Ran 7 tests: passed: 7
  harness scenarios that fail / pass (exit status per scenario, see section 7): prefix 19/3  series 0/22  round 3 tip 1/21  (revision 2: 8/13)
```

</details>

<details>
<summary>Full xe KUnit run on base and series</summary>

```text
 base:   Testing complete. Ran 857 tests: passed: 799, failed: 44, skipped: 14
 series: Testing complete. Ran 887 tests: passed: 829, failed: 44, skipped: 14
   failing test names: 44 on the base, 44 on the series, identical sets: True
```

</details>

<details>
<summary>W=1 build on base, series and every commit</summary>

```text
   objects compiled: base 173, series 173, warnings: 0 and 0, errors: 0 and 0 (series: logs/series-w1-build.log, revision 4 tip)
    17 94f28c8ab rc=0 warnings=0 errors=0  drm/xe/tests: Add a lock order test for PF adverse events
```

</details>

<details>
<summary>Provisioning mode change after a failed LMTT drop (patch 0004)</summary>

```text
   round 3 tip (ad4f5185662c): reset provisioning: ret=0 stale=2 active=0       FAIL (err == -ETIMEDOUT)
   series tip:                reset provisioning: ret=-110 stale=2 active=0     PASS
```

From the Round 4 review:

```text
| Additional one-object model calling `pf_change_mode()` | `ret=0 stale=1 active=0 mode=auto` | `ret=-110 stale=1 active=0 mode=custom` |
```

</details>

<details>
<summary>Save finished, then reset (patches 0013 and 0016)</summary>

```text
   round 3 tip (ad4f5185662c, the same test file with the shim of logs/r3tip-test-shims.txt): pf_control Ran 12 tests:
     passed: 11, failed: 1; the failing case reports wakeups == 1 and check_save_failed true (ABORTED was latched for a
     save that finish had reported as saved)
   series tip: pf_control Ran 12 tests: passed: 12.
```

From the Round 4 review:

```text
| READY immediately after finish unlocked | At unlock: SAVED set, SAVE_WIP clear. Finish returned `0`, no abort, no wakeup. |
READY **still clears the SAVED bit** at `:426`. What survives reset is the successful outcome, not that bit.
```

</details>

<details>
<summary>Round 4 review summary lines</summary>

```text
VERDICT: PASS

Both Round 3 blockers are resolved. READY no longer turns a successful finish into an abort. A failed LMTT drop now stops the switch to AUTO and returns the release error.

- Fresh boots of retained UML `7.4.0-g94f28c8abc32` with PCI IOV, KASAN and lockdep: 45/45 focused cases passed (packet 7, control 12, relay 25, monitor 1). Zero kernel WARNs.
- Fresh `ARCH=um W=1` Xe build with the retained configuration: 173 objects, no diagnostics.
- All 121 listed SHA-256 digests and seven named Git trees matched.

These are UML and model results, not Intel hardware or live VFIO migration tests. I did not rerun the full suite. The supplied base and tip summaries both report 44 `xe_log` failures and 14 skips.
```

</details>

<details>
<summary>checkpatch</summary>

```text
 checkpatch (scripts/checkpatch.pl --strict --no-signoff --no-tree --ignore UNKNOWN_COMMIT_ID, run from the tree
 checkout, logs/checkpatch.log): 0 errors, 0 checks, 2 warnings on the 18 files.
```

From the Round 4 review:

```text
`scripts/checkpatch.pl --strict --no-signoff` on the cover and 17 patches, with the history clone and SPDX dependencies available: exit 1, 0 errors, 2 warnings, 0 checks. Only the new-file reminders on 0016 and 0017 remain. `MAINTAINERS:13603` covers both. All 14 `Fixes:` subjects matched nine commits.
```

</details>

## Limitations

These results come from software models, not from a running Intel GPU.

- No Intel Arc, Battlemage or other Xe SR-IOV GPU was used. No physical FLR, TLB invalidation, MERT or GuC behaviour was observed, Flat-CCS clearing was not exercised on hardware either, and no live VFIO migration ran. The ASan/UBSan harnesses copy driver functions out of the tree and model the hardware around them. A passing model shows that the code does what the model says. It does not show that the hardware behaves like the model.
- The KUnit tests run on UML with a fake PF device and a fake H2G channel. They drive steps one after the other. They cannot race two steps on two CPUs. The finish-first case for patch `0013` splits finishing at the point where a reset can arrive and then resets. It does not run the two at the same time.
- The Round 4 review did not rerun the full xe suite. It relied on the supplied base and tip summaries.
- The `Fixes:` tags were picked by pickaxe search in a separate history clone. Maintainers should confirm them.
- Patch `0007` removes what may be a deliberate fallback, an error response after the normal response could not be sent. The commit message and cover letter raise this as a question for the maintainers.
- Patch `0012` changes what the restore path returns once a packet is in the ring. A failed restore is now latched and returned on the next data packet enqueued on that GT, not by the write that queued the last packet. Trailer packets bypass the enqueue check.
- Patch `0013` adds a `SAVE_ABORTED` state. READY still clears the `SAVED` bit. What a reset keeps is the successful outcome, and READY cannot latch `SAVE_ABORTED` for a save that already finished. The device reader that waits for a save still holds `migration->lock` across the wait. That was already the case on the base, and the new transitions do not take that lock. The worker-side check has no KUnit case of its own. The ring-full check and the entry to WAIT_DATA are not serialized with the consumer, as on the base.
- Patch `0004` keeps a VF's LMEM on the side if the LMTT drop is never confirmed. A later release, a provisioning call or driver removal frees it. That the hardware is quiet at removal comes from reading the removal order, and it was not measured. The two callers of `xe_sriov_pf_unprovision_vfs()` in `xe_pci_sriov.c` still ignore its return value.
- Patch `0003` does not fix a MERT request that never gets its interrupt. Every later call would still time out, as before.
- `XE-SRIOV-08` is only partly covered. Zero-size GGTT, MMIO and GuC packets are the same class as the empty VRAM packet and are unchanged.
- The test patch for migration packets adds a `KUNIT_STATIC_STUB_REDIRECT()` hook to the packet init function. The hook changes no behaviour.
- Without `CONFIG_PCI_IOV`, the driver builds, but three of the four focused suites are not built. The 14 old relay tests fail there on base and series alike, and the 11 new cases skip themselves.
- Patch `0009` renames one existing relay test and changes its expected result from `-EPROTO` to 0, because a message without a payload is now consumed.

## Files

- `0000-cover-letter.patch` and the 17 `.patch` files sit next to this page.
- [`MANIFEST.json`](MANIFEST.json) lists each patch with its findings and tests, the tree identities, the results and the SHA-256 digests.
- [`verification.log`](verification.log) holds the pre-fix and post-fix results, the build output and the open items.
- [`code-review.md`](code-review.md) holds the written code review for Rounds 1 to 4.

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Finding hunt (32 turns) | Gemini 4 Neon |
| Independent verification (40 turns) | Gemini 4 Carbon |
| Patches, KUnit tests, harnesses and verification log, Rounds 1 to 4 | Claude Sonnet 5.5 |
| Code review, Rounds 1 to 4 | GPT-6.3 Astra |
| This page, Rounds 1 and 2 | Claude Sonnet 5.5 |
| Review of this page, Rounds 1 and 2 | Gemini 4 Neon |

GPT-6.3 Astra was also asked to verify the vulnerabilities. It declined after 1 turn and produced no file, so the verification above is Gemini 4 Carbon's alone.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches and this page, GPT-6.3 Astra reviewed the code, and Gemini 4 Neon and Gemini 4 Carbon audited and verified findings, with no check by hand.
