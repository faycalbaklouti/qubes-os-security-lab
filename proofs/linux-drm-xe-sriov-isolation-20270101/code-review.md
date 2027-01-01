# Independent Cross-Family Code Review Record (Rounds 1 to 4)

All four code reviews of the 17-patch Linux `drivers/gpu/drm/xe` SR-IOV PF/VF isolation series were conducted read-only by `GPT-6.3 Astra` (`openai/gpt-6.3-astra`) against patches written by `Claude Sonnet 5.5` (`ai-gateway-anthropic/claude-sonnet-5-5`). Round 4 passed all 17 patches.


---

## Round 1

VERDICT: FAIL

Hold the series. A timed-out clear can outlive the VF allocation, the MERT change removes recovery for errors the driver treats as fatal, and an interrupted save can still leave a reader waiting. The passing tests don't cover those cases.

Reviewed `0001` through `0018` by GPT-6.3 Astra. The manifest names Claude Sonnet 5.5 as the writer. Line numbers below refer to `drivers/gpu/drm/xe/` at `f1033f804c0b13a859f35d082bc46af823c7e1ef` unless noted. The base is `4282ca8931bb8199f569bb2bb46752b22b6b31f4`.

## Memory and hardware recovery

### 0001: Keep the BO until the clear finishes, and check its result

`xe_gt_sriov_pf_config.c:1720-1736,1783-1808` treats a positive wait result as a successful clear. It means the fence signaled. The scheduler also signals failed jobs (`drivers/gpu/drm/scheduler/sched_fence.c:80-85`). Check `dma_fence_get_status()` before dropping the fence or publishing the mapping.

On timeout the new caller immediately unpins and puts the BO. `xe_migrate_clear()` takes dependencies from its reservation but doesn't add the returned fence to it (`xe_migrate.c:2163-2184`). The migration context holds a fence reference, not a pin on the destination. TTM can return the storage to the allocator while the GPU still has work outstanding (`drivers/gpu/drm/ttm/ttm_bo.c:249-319`).

Reserve a fence slot before submission and track the clear as `DMA_RESV_USAGE_KERNEL` under the BO lock, or otherwise retain the storage until completion. Compare `xe_bo.c:1323-1330`. Test both a signaled error and a late completion after timeout.

The order is PF master mutex, BO reservation, then migration job mutex. The last is released before the wait. Waiting under the reservation lock is allowed (`drivers/dma-buf/dma-fence.c:93-96`).

### 0002: Keep the recursive unwind

`xe_lmtt.c:369-403,447-485` detaches the populated subtree, clears the PDE and frees each linked child once. The caller's second drop at `xe_gt_sriov_pf_config.c:1686-1690` finds a null entry. The two-level variant has no recursive allocation here.

### 0003 and 0004: Correct order on success, no guarantee on timeout

`0003` uses the right root-tile MERT gate. But `xe_mert.c:46-57,116-124` can time out with invalidation still pending. `xe_lmtt.c:322-342,397-402` only logs the error and destroys the page tables anyway. A later request can join the previous pending invalidation. The existing GuC wait also ignores fence status (`xe_tlb_inval.c:120`, `xe_tlb_inval.h:40-43`).

`0004` correctly drops mappings on all tiles before unpinning, then rebuilds for surviving allocations under the PF master mutex (`xe_gt_sriov_pf_config.c:3013-3021`). It still cannot tell whether invalidation completed. On live reconfiguration, propagate failure and keep affected tables and backing storage out of reuse until completion or a reset that makes reuse safe. Test timeout and multi-tile rebuild failure. The ignored rebuild return predates this series.

For `0004`, `c063cce7df3a` added the late rebuild. `ac6598aed1b3` already freed the BO without first unmapping it. Use the latter for the original lifetime bug, or explain the narrower backport boundary.

### 0007: Retain the documented fatal-error policy

The cited commit `def675cf3f10` explicitly calls for wedging on all catastrophic errors except a VF LMTT fault, citing BSpec 74625. I verified the commit, not the BSpec. `xe_mert.c:70-92` now treats every nonzero VFID as sufficient to continue after an unmapped GGTT access or even an unknown code. An eight-bit field doesn't establish either valid attribution or safe recovery for those codes.

Keep the existing response unless hardware guidance establishes a specific recoverable case. Don't label the PF as `VF0`. The MERT harness encodes the proposed policy as its expected result, so passing it can't settle this question.

## Control and relay

| Patch | Review |
|---|---|
| `0005` | Keep. Removing the getter preserves threshold identification and counting. Configuration takes `master_lock` then `ct->lock`. CT can dispatch G2H while waiting for credits (`xe_guc_ct.c:1284,1336,1891-1893,2146`). The handler no longer takes the reverse edge. |
| `0006` | Keep. The wait bit is set before sending. `PAUSE_DONE` clears it and independently queues the VF (`xe_gt_sriov_pf_control.c:516-520,548-551,1953-1962,2071-2075`). Say the worker continually requeues, not that a test measured 100% CPU. |
| `0008` | Keep the no-reply rule for events. Justify the separate change to failed request replies. A send can fail before the CT write or time out after submission (`xe_guc_ct.c:1191-1212,1520-1568`). Not every failure exhausts retries. The test counts attempts, not deliveries. Cover a known non-delivery, an ambiguous timeout and a failed BUSY send. |
| `0009` | Revise the cap and scope as described below. |
| `0010` | Correct the CT failure claim and specify which inner errors should be consumed. |
| `0011` | Keep. The worker is canceled outside `relay->lock`. Each incoming transaction is unlinked under the lock and released outside it before `mempool_exit()`. Outgoing transactions remain sender-owned. |

`0009`: Normal G2H producers are serialized by `ct->lock`, not the IRQ fast path. But the debug BUSY worker can dequeue one of eight, let CT refill the queue to eight, then add its own transaction back at the head (`xe_guc_relay.c:668-674,748-775,814-844`). That's nine queued. Account for BUSY until final release and test refill. The shared helper also limits PF-origin actions on a VF (`:932`), not just VF-origin requests on the PF. Restrict the direction or justify and test both. The mempool tries allocation with `GFP_ATOMIC` first, then its reserve, not the reverse.

`0010`: `process_g2h_msg()` logs the error, calls `CT_DEAD(ct, NULL, PROCESS_FAILED)` and returns zero. Both implementations set `broken` only for a non-null CTB. The debug build can capture diagnostics. This path doesn't stop all GuC communication or request a reset (`xe_guc_ct.c:1920-1926,2158-2162,2223-2227,2414-2464,2528-2532`). Correct the commit and cover letter.

`relay_process_msg()` returns early without logging an empty payload or bad origin (`xe_guc_relay.c:853-857`). The supplied `CONFIG_DRM_XE_DEBUG_SRIOV=y` also bypasses the relay rate limiter (`:64-69`). The new wrapper discards even local allocation failures. Distinguish those from malformed messages and retain a bounded diagnostic for local failures.

`0011` teardown: the device-managed CT stop serializes with dequeue and cancels G2H work before final DRM release. The SR-IOV workqueue, service data and CT finalizer were registered before the relay, so they outlive its reverse-order cleanup (`xe_device.c:932-947`, `xe_gt.c:479,521`, `xe_guc.c:779-783`, `xe_guc_ct.c:434-481,835-842`, `xe_sriov.c:124-128`). No new relay-lock-to-CT edge was found.

## Migration

### 0012: Separate initialization failure from a retryable copy fault

Freeing and nulling a rejected header under `migration->lock` is correct. But `copied < 0` also discards previously accepted segments on `-EFAULT`. Neither copy helper advances its cursor on that error (`xe_sriov_packet.c:277-311,337-347`). After a successful header write and a fault on the payload, retrying that payload now starts a new header. Neither the outer write loop nor VFIO marks the stream unusable (`xe_sriov_pf_migration.c:324-333`, `drivers/vfio/pci/xe/main.c:215-234`). Preserve the partial packet on copy faults or explicitly fail the session. Test segmented writes and retry.

### 0013: The local guard is correct, but rejection comes after handoff

`xe_gt_sriov_pf_migration.c:647-680` balances the LMEM reference on rejection and avoids locking a missing BO. Without LMEM it returns `-ENXIO`. A normal copy drops the master mutex before taking both reservations via `drm_exec`, then releases them before waiting. The harness's `-EINVAL` is the worker helper's result, not necessarily the write result.

The valid-copy path still checks only for a zero wait result at `:667-672`. As in `0001`, a signaled fence can carry an error. This predates `0013`; the valid-packet test doesn't rule it out.

Reject zero-length VRAM before enqueue, without rejecting the valid empty trailer. There is an existing ownership ambiguity on asynchronous failure: after `ptr_ring_produce()` succeeds, the worker can consume and free the packet and set `RESTORE_FAILED`. The producer's subsequent notification can then return `-EIO` (`xe_gt_sriov_pf_migration.c:955-969`, `xe_gt_sriov_pf_control.c:1165-1189,1258-1267`). The writer frees the same pointer on any nonzero return (`xe_sriov_packet.c:349-355`). The worker doesn't take the writer's migration mutex. Make ownership transfer definitive on successful enqueue. This isn't caused by the new pre-enqueue cleanup in `0012`.

### 0014: Make the abort visible until the reader observes it

The ordinary finish path clears `SAVE_DATA_DONE` first, so the new check doesn't falsely fail that path. Cancellation isn't atomic with consumption:

- The ring is drained before `SAVE_DATA_DONE` is cleared. A concurrent reader can see an empty ring and DONE, select the trailer and miss the failure (`xe_gt_sriov_pf_control.c:827-838`, `xe_gt_sriov_pf_migration.c:993-1010`, `xe_sriov_packet.c:62-72`).
- A consumer can clear `SAVE_WAIT_DATA` before setting `SAVE_PROCESS_DATA` (`xe_gt_sriov_pf_control.c:944-950`). During the gap none of the three bits need be set, so the abort test can miss the save.
- A second READY transition clears `SAVE_FAILED` via `pf_exit_vf_mismatch()` before a woken reader rechecks its predicate (`:339-350,420-429,2210`). With no more data the reader can sleep again.

Latch the terminal result for this save before draining, give it precedence over EOF and serialize the state handoff. Don't take `migration->lock` to wake the reader: it holds that mutex across the wait (`xe_sriov_pf_migration.c:127-139,187-196,290-300`).

## Tests and evidence

| Patch | What to fix or qualify |
|---|---|
| `0015` | `tests/xe_guc_relay_test.c:485-493` accepts zero through 32 for the first VF. It doesn't establish eight as claimed in `verification.log:29`. Assert actual admission, the exact boundary and refill. At `:556-573` worker scheduling is stubbed out and only list emptiness is checked. Check two items existed and both returned to the pool. Use `drmm_release_action()` instead of calling a still-registered finalizer directly. Exercise real cancellation separately. Guard PF-only cases when `CONFIG_PCI_IOV=n`; the stub returns `-ENODEV`. |
| `0016` | The mapped user buffer exercises the real header writer. `U8_MAX` fails GT lookup before allocation (`xe_sriov_packet.c:123-126`). Call this invalid GT, not allocation failure. Cover an actual allocation failure and the copy-fault boundary. |
| `0017` | The pause test checks the return value, not the later notification. The save test sets PROCESS manually, calls READY, counts a callback and calls the GT consumer. It doesn't run FLR or block a device reader. Cover WAIT, DONE with unread data, repeated reset and successful finish. |
| `0018` | The lockdep report is meaningful for the synthetic forward edge and real handler. It isn't a reproduced hang. Check the counter increment too, and pair the fixture's `mutex_init()` with cleanup. Share the duplicate fake-PF setup with `0017`. |

I replayed all four sanitizer scripts against fresh exports of the tests-only and series commits. All four returned 1 before and 0 after. The valid VRAM case passed both times. All 18 extracted function bodies per tree matched the committed sources byte-for-byte.

- `config_harness.c:34-60,105-139` assumes one dGPU tile, 4 KiB alignment, synchronous `memset`, ignored flags and a successful fence. It models LMTT updates with a boolean. It can't detect the `0001` failure modes, prove Flat-CCS clearing or validate multi-tile rebuilds.
- `lmtt_harness.c:67-84,117-142` exercises real multi-level allocation and checks for leaks after the caller's second drop. Check the tree immediately on allocation failure too. The invalidation stubs count calls, not completion or order relative to free.
- `mert_harness.c:25-58` injects a register value and counts wedge calls. `vram_restore_harness.c:21-50,71-85` fabricates the packet and stubs locks, references, copying and fences. A successful return doesn't prove data transfer.
- `verification.log:184-198,224` quotes `final-` runs, while the bundled sanitizer logs use `final2-`. The saved headers match, but regenerate excerpts from the attached logs. Lines 179-180 omit `-Wno-unused-function` in three scripts. Without that exemption only the tests-only config harness failed compilation, on unused `pf_sanitize_lmem`.

## Reproduction and scope

All 65 manifest hashes matched. Replaying with private Git indexes reproduced every intermediate tree, the final tree `5dd17d6d5c9637a84ff56f5b5a919034153adea1` and the tests-only tree `79c61a2d88eb4a8d3fc5f8c1b112720e357f0bf0`. Per-patch and cumulative `git diff --check` passed. The 14 fixes also apply individually. All 14 `Fixes:` hashes and subjects match the local history copy. No RFC carries a sign-off or co-author trailer. The cover should explain the missing sign-off and request maintainer takeover.

The ten new KUnit cases are separate in `0015`-`0018`. `0010` also renames and reverses the existing outer no-payload expectation. The inner rejection test remains. Don't claim 857 unchanged tests. Both full logs have identical 44 `xe_log` failures at `tests/xe_kunit_helpers.c:89` and 14 skips. Passes rose from 799/857 to 809/867. Both runs exited 1. Section 7 omits three failing cases outside the three parameter groups: `demo_cper`, `demo_dmesg`, `test_cper_null_xe`.

I compiled all eight changed translation units on base and tip with GCC 13.3, the supplied UML headers, W=1 warning flags and `-Werror`. All passed. Rebuilding from the original source paths matched all eight supplied objects byte-for-byte. I checked the UML image and logs, not a fresh kernel boot. Strict `checkpatch.pl --no-signoff` reported no errors, two MAINTAINERS warnings and a cover wrap warning. The SPDX helper lacked GitPython, so its automated check was incomplete.

No Intel GPU was available. The iGPU path skips LMEM provisioning; the shared control, relay and migration changes still apply. The dGPU paths select multi-level LMTT from graphics version 12.60, and standalone MERT on the root tile where present. The live migration and CCS checks were skipped. Hardware completion, error recovery and VF-visible data remain unverified.


---

## Round 2

VERDICT: FAIL

Hold the series. A late MERT acknowledgement can still authorize a drop that it did not confirm. An interrupted save can still queue work after cancellation or report both success and failure.

GPT-6.3 Astra reviewed the 17 revised patches attributed to Claude Sonnet 5.5 in `out/MANIFEST.json`. Base `4282ca8931bb8199f569bb2bb46752b22b6b31f4`, tip `9636413e209e6afd9a13629e428d2816b9da6ed8`, tree `87a77e8292851b5875453ad9b26518689999c96c`. Paths below are relative to `drivers/gpu/drm/xe/` at that tip unless noted. Old `0007` is gone. Old `0008` through `0018` are now `0007` through `0017`.

## Blocking findings

### 0003/0004: A completion must cover the latest page-directory change

The direct timeout cases are fixed. `xe_lmtt.c:292-314,338-352,398-426` checks the GuC fence status, includes standalone MERT on the root tile and keeps the subtree linked on error. A second allocation then gets `-ENOTEMPTY`. The PF checks all tiles before unpinning. `0004` now correctly cites `ac6598aed1b3`.

The first review also flagged joining a pending invalidation. The final invalidate after populating the tables can time out (`xe_gt_sriov_pf_config.c:1704,1824-1827`). Rollback at `:1838-1844` clears the PDE and needs another invalidate. But `xe_mert.c:46-57` leaves `tlb_inv_triggered` set on timeout. The second call can skip the MMIO write and wait on the old completion. The IRQ at `:110-117` then satisfies that wait. The drop unlinks and destroys the table, and rollback can release the BO.

I exercised the revised PF invalidate/reset and LMTT drop functions with the unchanged MERT request and IRQ functions. I modeled one root tile, successful GuC invalidation, MMIO and completion timing, and counted calls to destroy the table. The initial request timed out in every row.

| Old acknowledgement | Drop result | New MERT requests after PDE clear | Table destroyed |
|---|---:|---:|---|
| During the drop | 0 | 0 | yes |
| Before the drop | 0 | 1 | yes |
| Neither wait completes | `-ETIMEDOUT` | 0 | no |

This proves the missing request, not stale access on hardware. `out/harness/lmtt_harness.c:108-112,169-177` substitutes a fresh return code and cannot distinguish the first two rows. Require an invalidation issued after the PDE change, or retain the memory until a reset known to make reuse safe. Test the late acknowledgement across two different updates.

Release also loses errors. `pf_release_vf_config()` logs a failed drop and returns void. It ignores the result of cleanup after a failed rebuild (`xe_gt_sriov_pf_config.c:3043-3069`). The non-forced release returns only the GuC reset result, and restore proceeds despite a failed release (`:3082-3100,3424-3429`). Propagate failures to live callers. Keep retained memory distinct from valid provisioning. On persistent failure, `fini_config()` retries the same path, and `xe_lmtt.c:143-155` asserts the entries are empty and frees only the root. That is not cleanup of retained children or LMEM. Provide a release path after hardware quiescence.

### 0013: The abort bit survives reset, but the handoff is not atomic

`xe_gt_sriov_pf_control.c:824-850,964-975,1007-1011` sets `SAVE_ABORTED` before draining, wakes the queue and preserves the bit across READY. The empty-ring path now checks failure before DONE. The abort path does not acquire `migration->lock`. The **reader still holds it across the wait** (`xe_sriov_pf_migration.c:179-198,283-304`).

Individual bit operations do not serialize these transitions:

- A consumer clears WAIT at `xe_gt_sriov_pf_control.c:957`. READY can complete cancellation before the consumer resumes at `:960-961`, sets PROCESS and queues the VF again. Dispatch at `:2099-2106,932-952` does not require a live save.
- A consumer arriving after the abort bit is set but before drain can still take a packet. The nonempty path at `xe_gt_sriov_pf_migration.c:1001-1010` calls `xe_gt_sriov_pf_control_process_save_data()`, which checks only `SAVE_FAILED` (`xe_gt_sriov_pf_control.c:1022-1030`).
- Finish at `:1075-1086` tests only DONE. It can still mark the save successful after abort is set and before DONE clears.

I ran the revised state and consume functions with deterministic scheduling at the bit transitions. The ring, work queue and wakeups were modeled. These are the observed results, not a live FLR:

```text
reset in WAIT handoff: wip=0 aborted=1 process=1 saved=0 queued=1 wakeups=1 returned_packet=1 next_empty=-5
read at abort before drain: wip=0 aborted=1 process=0 saved=0 queued=0 wakeups=1 returned_packet=1 next_empty=-5
finish after abort before DONE clears: finish=0 saved=1 aborted=1 empty=-5
```

Two sequential resets gave one wakeup and `-EIO`. Ordinary finish set SAVED without an abort. Serialize abort, finish and the consumer's handoff using the same short state transition, without taking the sleeping reader's mutex. A terminal save must not rearm work or succeed. Test a resumed consumer and a blocked device reader. `0016` holds workers back, counts a wake callback and checks the GT consumer after READY. Its gap test never resumes the interrupted handoff.

## Other first-round findings

| Revised patch | Result |
|---|---|
| Old `0007` | Dropped cleanly. `xe_mert.c` is byte-identical to base. Unmapped GGTT and unknown errors still wedge; the LMTT fault exception stays. I verified `def675cf3f10`, which cites BSpec 74625, not the BSpec itself. |
| `0001` | Fixed. `xe_gt_sriov_pf_config.c:1733-1769,1818-1827` locks the BO, reserves one slot before submission, adds `DMA_RESV_USAGE_KERNEL` before waiting, and checks `dma_fence_get_status()` before put and mapping. TTM's delayed delete waits for that fence. Both the signaled error and late completion failed in the revision-one logs and passed in my revised run. |
| `0002` | Recursive unwind retained. The model now checks the software link, PDE and live allocations immediately on failure and again after the caller drops the pages. |
| `0005/0006` | The adverse-event handler no longer takes the master mutex and still counts the event. PAUSE waits without requeueing. The new test delivers PAUSE_DONE and verifies scheduling and PAUSED. No measured CPU use or live deadlock is implied. |
| `0007` | Failed events get no reply. A handler failure gets one error attempt. A failed send does not cause another reply or a BUSY retry. The cover explains the fallback trade-off. Delivery is simulated. The timeout stub uses `-ETIMEDOUT`; the actual CT returns `-ETIME` (`xe_guc_ct.c:1563-1568`). |
| `0008` | Fixed for production producers. CT serializes admission under `ct->lock`. The worker keeps BUSY linked, so refill cannot add a ninth action. `PFID` bypasses the cap on the VF. Allocation order is now described correctly. |
| `0009` | Corrected the null-CTB claim. It does not break the channel or request a reset. Only `-EPROTO`, `-EBADRQC`, `-EBUSY`, `-ESRCH` and `-ENOBUFS` from the inner message are consumed. `-ENOMEM` still reaches CT. The bounded-diagnostic request is only partly met: debug SR-IOV bypasses the relay limiter, and CT logs local errors without a limiter (`xe_guc_relay.c:68-76,907-912`, `xe_guc_ct.c:1920-1926`). |
| `0010/0014` | Cancellation precedes drain and pool destruction. Outgoing transactions remain sender-owned. Tests check exact admission to eight, a second VF, refill including during BUSY, two queued objects and balanced pool returns. Both teardown cases use `drmm_release_action()`. One cancels genuinely pending work. |
| `0011/0015` | Rejected initialization frees and nulls the pending packet. Segmented header and payload `-EFAULT` retries preserve the cursors. Do not generalize this to replaying a whole mixed write: `xe_sriov_pf_migration.c:325-336` returns an error even when an earlier segment of that call advanced. |
| `0012` | Zero-length VRAM fails before enqueue; the empty trailer succeeds. Successful `ptr_ring_produce()` transfers ownership regardless of the notification result. The next **data enqueue on that GT** sees a latched restore failure, not necessarily the next write. Trailers bypass the enqueue check. The existing valid-copy wait still does not check fence status (`xe_gt_sriov_pf_migration.c:667-672`). |
| `0016/0017` | Packet, control and monitor tests share the fake PF fixture. The monitor checks the counter and registers mutex cleanup. Lockdep exercises a synthetic forward edge and the real handler. WAIT, unread DONE, repeated reset and normal finish have sequential coverage, not concurrent coverage. |

## Verification and evidence corrections

- Fresh foreground boots of the supplied `7.4.0-g9636413e209e` UML image with KASAN and lockdep passed all 40 focused cases: relay 25, control 7, monitor 1, packet 7. **The packet run was not warning-free.** `tests/xe_sriov_packet_kunit.c:148-159` requests 1 TiB. This hits the `size > INT_MAX` warning at `mm/slub.c:7223`, not ordinary memory pressure. I reproduced it before `ok 4`; see also `kbuild-uml/test.log:111,145,174`. Use controlled allocation failure without triggering a kernel WARN. Keep the invalid-GT test separate.
- The supplied full runs both exit 1. Base: 799/857 passed. Tip: 824/882 passed. The same 44 `xe_log` cases fail with `-ENODEV` and the same 14 skip. `out/verification.log:287` still incorrectly says no other test changed. `0009` renames the outer no-payload test and changes `-EPROTO` to 0. The inner test still expects rejection.
- Without PCI IOV, the supplied logs show all 11 new relay cases skipped, 14 pre-existing failures including that renamed case, and no control, monitor or packet suite built. The retained no-IOV image is the base, not the tip. I did not rerun the full or no-IOV suites.
- The nine affected translation units compiled on base and tip with the recorded UML `W=1` flags plus `-Werror`. The two applicable tip units also compiled without PCI IOV. Both full build logs list 173 objects without warnings. All 17 per-commit builds report success. The retained objects match the base `.text`, not evidence of a fresh tip build.
- `checkpatch.pl --strict --no-signoff` with tree and history checks returned **0 errors, 2 warnings, 0 checks**. `0016` and `0017` each exit 1 for the new-file MAINTAINERS reminder. Both files are already covered by `MAINTAINERS:13603`. SPDX validation passed. The cover explains the missing sign-off and requests takeover.
- All 85 manifest hashes, 17 exported diffs and tree IDs, and 14 `Fixes:` lines (nine commits) matched. Per-commit and cumulative `git diff --check` passed. All 45 harness excerpts match the logs. The recorded failures are 12/15 on tests-only and 8/15 on revision one. I verified the extracted bodies against all three trees and rebuilt all three tip harnesses. All 15 revised scenarios passed. The VRAM script adds `static` to the packet-free declaration. Without its unused-function exemption, `-Werror` fails on `gt_to_xe` at `out/harness/vram_restore_harness.c:74`. With the warning visible, the rebuilt binary matched the supplied one after matching debug paths.

No Intel hardware, VF-visible data, Flat-CCS clearing, physical TLB behavior or full VFIO migration was tested. The models establish software decisions, not hardware effects.


---

## Round 3

VERDICT: FAIL

Hold the series. Finish can still return success for a save that READY marks aborted. A live switch back to automatic provisioning can also report success after a failed release.

GPT-6.3 Astra re-reviewed Claude Sonnet 5.5's Round 3 exports against the three Round 2 items only. Tip `ad4f5185662c9fd2dcb9575a35c614676fdb6c6f`, tree `3c422349dcdac0ef82819a0be09379acdd41e5c8`. Source paths below are relative to `drivers/gpu/drm/xe/`.

## 0013: Finish and READY still disagree

The three Round 2 orderings now pass. I replayed the tip's state, finish, ring drain and GT consume functions with modeled bit operations, ring, queue and wakeups. The synchronous scheduler deferred a competing operation until the save lock was released.

| Ordering | Observed result |
|---|---|
| Reset requested between clearing WAIT and setting PROCESS | The consumer won the lock and got the packet. One queue before abort, none after. Reset cleared PROCESS. The next consume returned `-EIO`. |
| Read after abort was set, before drain | The consumer freed the packet and returned `-EIO`. No queue. |
| Finish requested after abort was set, before DONE cleared | Finish returned `-EIO`. SAVED stayed clear. |
| READY immediately after finish released `save_lock` | Finish returned **0**, SAVED was clear, ABORTED was set, one wakeup, next consume `-EIO`. |
| Finish without reset | Finish returned 0, SAVED was set, no abort or wakeup. |

The fourth row is the remaining gap in the same transition. In `xe_gt_sriov_pf_control.c:889-904`, finish consumes DONE and sets SAVED under `save_lock`, but leaves both WIP bits set at unlock. READY clears SAVED outside that lock at `:421-429`. It then wins the outer WIP clear at `:398-411`. At `:845-865`, cleanup sees SAVE_WIP without SAVED, latches ABORTED and wakes the reader. Finish resumes and returns success. The new sequential tests in `0016` do not cover this order.

Commit the terminal outcome and retirement of SAVE_WIP together, so READY cannot change the outcome before cleanup. Keep draining and waking outside the spinlock. Add a finish-first regression alongside abort-first.

The new transitions do not take `migration->lock`. The device reader **still holds it across the wait**: `xe_sriov_pf_migration.c:291-302` calls `xe_sriov_packet.c:272-282,55-68`, which can reach `wait_event_interruptible()` at `xe_sriov_pf_migration.c:187-196`. The tests count wakeups, not a sleeping device reader.

## 0003/0004: Fresh invalidation fixed, one caller still loses errors

Both late-IRQ rows failed in the supplied Round 2 log and passed in my rebuilt Round 3 harness. `xe_mert.c:52-70` waits out the pending request, then issues a new one. Both rows check for a write after the PDE clear. An old acknowledgement alone kept the subtree linked and the allocation count unchanged. Acknowledging the fresh request freed both tables.

The direct release, forced release and restore paths now propagate errors. In an additional two-tile model run, failing the second tile's rebuild returned `-ENOMEM` from all three. Neither tile retained a partial mapping and restore never started. A failed drop moves the BO from `lmem_obj` to `lmem_stale`. Retry releases it after confirmation. The quiesced teardown cases freed the retained BO and child tables. The removal order follows `xe_pci.c:1160-1177` and `xe_pci_sriov.c:224-251`; physical quiescence was not measured.

The remaining caller is not just removal. `xe_sriov_pf_provision.c:55-71` discards every forced-release result. With VFs disabled, `pf_reset_provisioning()` then returns only the default scheduling result (`:157-169`). `pf_change_mode()` can therefore switch to AUTO despite a failed drop (`:171-192`). I ran the extracted reset and unprovision functions with the configuration harness, a timed-out drop and successful default scheduling:

```text
reset provisioning: ret=0 stale=1 active=0
```

Keep attempting all releases, but return the first failure to the live mode change. The bundle acknowledges the ignored return in `verification.log:677-679`.

## 0015 and verification

- The retained UML image was the tests-only prefix. I rebuilt the tip in a private output directory and booted `7.4.0-gad4f5185662c` with KASAN, lockdep and PCI IOV. All 44 focused cases passed: packet 7, control 11, relay 25, monitor 1. The raw packet boot had **zero kernel WARNs**. The 4 KiB `pkt_init()` stub returns `-ENOMEM`; invalid GT remains a separate test.
- The `0007` timeout test lives in `0014`. It uses `-ETIME` at `tests/xe_guc_relay_test.c:705`, matching `xe_guc_ct.c:1568`. `verification.log:334-337` correctly describes `0009` in **section 5**, not section 7. The outer test was renamed and now expects 0. The inner test still expects `-EPROTO`. Section 7 covers the harnesses.
- The fresh UML `W=1` Xe build compiled 173 objects without diagnostics. The per-commit log reports success for all 17 commits. `checkpatch.pl --strict --no-signoff` with tree and history checks exited **1**: 0 errors, 2 warnings, 0 checks. Only `0016` and `0017` triggered the new-file reminder. `MAINTAINERS:13603` already covers both. No SPDX errors. All 14 `Fixes:` lines matched nine commits.
- All 90 SHA-256 entries and five named trees matched. Private-index replay from `4282ca8931bb8199f569bb2bb46752b22b6b31f4` reproduced all 17 intermediate trees. Per-commit and cumulative `git diff --check` passed.
- No regression observed in the other 14 patches. Eleven exported diffs were identical to Round 2. `0014` changed the timeout, `0015` replaced the oversized allocation with the stub, and `0016` added four control cases. All 21 rebuilt ASan/UBSan harness cases matched their series logs: 7 LMTT, 10 configuration, 4 VRAM.
- The supplied full runs report 799/857 passing on base and 828/886 on tip, with the same 44 `xe_log` failures and 14 skips. I compared the logs, not fresh full or no-IOV boots. The scheduling and memory results are software models, not live Intel hardware, FLR or VFIO migration tests.


---

## Round 4 (Final PASS)

VERDICT: PASS

Both Round 3 blockers are resolved. READY no longer turns a successful finish into an abort. A failed LMTT drop now stops the switch to AUTO and returns the release error.

GPT-6.3 Astra reviewed Claude Sonnet 5.5's Round 4 exports against the two remaining findings only. Tip `94f28c8abc32089c48872b98964ab88098be5554`, tree `74ec26f2c7215aee4c461671dc7d4dd000c1f964`. Source paths below are relative to `drivers/gpu/drm/xe/`.

## 0013 and 0016: finish before READY

`xe_gt_sriov_pf_control.c:884-902` consumes DONE, sets SAVED and clears SAVE_WIP under `save_lock`. Abort can set SAVE_ABORTED only if it clears SAVE_WIP under the same lock (`:849-857`). Only one path can win. Both drain the ring after unlocking (`:862`, `:910`), and the abort wakeup is outside the lock (`:865`). Neither takes `migration->lock` under `save_lock`.

READY **still clears the SAVED bit** at `:426`. What survives reset is the successful outcome, not that bit. READY finds SAVE_WIP clear, so it cannot latch SAVE_ABORTED or wake the reader. The new KUnit case checks failure, wakeups and SAVE_WIP, not persistent SAVED.

I replayed the extracted finish, cleanup, drain and consume functions under ASan/UBSan. The synchronous model deferred competing lock acquisitions until unlock and checked that drain and wake ran unlocked.

| Ordering | Round 4 result |
|---|---|
| Reset requested between clearing WAIT and setting PROCESS | Consumer got the packet and queued once before abort. Reset cleared PROCESS. Next read returned `-EIO`. |
| Read after abort, before drain | Packet freed, `-EIO`, no queue. |
| Finish requested after abort, before DONE cleared | `-EIO`, SAVED clear. |
| READY immediately after finish unlocked | At unlock: SAVED set, SAVE_WIP clear. Finish returned `0`, no abort, no wakeup. |
| Finish without reset | `0`, SAVED set, no abort or wakeup. |

On `ad4f5185662c` the fourth replay returned `0` with SAVE_WIP still set at unlock, then aborted and woke once. I also relinked a private UML copy with both old driver sources and `logs/r3tip-kunit-test-file.c`. The old test shim matches the old finish critical section. The kernel version string came from the retained build. Only `save_reset_right_after_finish_keeps_the_save_saved` failed (one wakeup, failure true). The unmodified retained tip passed all 12 control cases.

## 0004: release failure reaches the mode switch

`xe_sriov_pf_provision.c:55-78` calls every GT/VF release before accumulating the first error. Reset still applies PF defaults, then prefers the release error (`:163-181`). `pf_change_mode()` returns that error before assigning AUTO (`:183-203`).

| Fresh sanitizer run | Round 3 | Round 4 |
|---|---|---|
| Bundled config harness, `pf_reset_provisioning()` | `ret=0 stale=2 active=0` | `ret=-110 stale=2 active=0` |
| Additional one-object model calling `pf_change_mode()` | `ret=0 stale=1 active=0 mode=auto` | `ret=-110 stale=1 active=0 mode=custom` |

All 11 tip config cases passed. With the timeout removed, retry entered AUTO with no stale object. A default-only failure returned `-EINVAL`. In a two-GT, three-VF model, I placed `-ETIMEDOUT` at each of six release positions. All six releases and both GT default passes ran each time. Later `-EIO` and default `-EINVAL` never replaced the first error.

## Series checks

- Fresh boots of retained UML `7.4.0-g94f28c8abc32` with PCI IOV, KASAN and lockdep: 45/45 focused cases passed (packet 7, control 12, relay 25, monitor 1). Zero kernel WARNs. UML's host-side warning concerned the lane's non-tmpfs temporary directory.
- Fresh `ARCH=um W=1` Xe build with the retained configuration: 173 objects, no diagnostics. The supplied per-commit log also records clean builds for all 17 commits.
- `scripts/checkpatch.pl --strict --no-signoff` on the cover and 17 patches, with the history clone and SPDX dependencies available: exit 1, 0 errors, 2 warnings, 0 checks. Only the new-file reminders on 0016 and 0017 remain. `MAINTAINERS:13603` covers both. All 14 `Fixes:` subjects matched nine commits.
- All 121 listed SHA-256 digests and seven named Git trees matched. All 17 exports matched `git format-patch`. Private-index replay from `4282ca8931bb8199f569bb2bb46752b22b6b31f4` reproduced every intermediate tree. Per-commit and cumulative `git diff --check` passed. The other 14 patches are byte-identical to Round 3 apart from mailbox commit IDs.

These are UML and model results, not Intel hardware or live VFIO migration tests. I did not rerun the full suite. The supplied base and tip summaries both report 44 `xe_log` failures and 14 skips.
