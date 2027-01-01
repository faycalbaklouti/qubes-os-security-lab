# Independent Cross-Family Code Review Record (Rounds 1 to 5)

All five code reviews of the 25-commit Intel GPU SR-IOV, Xen PCI passthrough, and `qubes-core-admin` series were conducted read-only by `GPT-6.3 Astra` (`openai/gpt-6.3-astra`) against patches written by `Claude Sonnet 5.5` (`ai-gateway-anthropic/claude-sonnet-5-5`). Round 5 passed all 25 commits.


---

## Round 1

VERDICT: FAIL

Hold the series. Both IOMMUs can mistake a late completion for the next
operation. AMD can also finish assigning a device after its invalidation
timed out. The Xe reset hooks lack a stable PF lifetime and an abort path.
I reproduced missed PF/VF conflicts and a startup failure in Qubes.

## Scope

Read-only review by GPT-6.3 Astra, January 1, 2027. The numbers below are
the export numbers within each repository. Line references are to the
following heads, not the intermediate commits.

| Repository | Base | Head | Head tree |
|---|---|---|---|
| `linux-xe` | `d88db0afbbce` | `51a83e3b385a` | `11539d8666afee1b3e85921f55588eb66b01706c` |
| `xen-sriov` | `c80235986e8e` | `3747d705b5f6` | `09aeade3708c1ac5f41b34cabfcb628a4c9f8242` |
| `qubes-core-admin` | `8e45f31d198d` | `347e8a0aa923` | `e407625b15b1356bc836af075f43b8a43324c2c7` |

I checked the source, replayed the unit tests and ran additional checks with
mock I/O. I did not build or boot Linux or Xen, build libxl, run a live
qube, or use PCI hardware. The concurrency findings below are source
orderings, not races observed on hardware.

## Linux

### xen-pciback

1. `85c4cd26ac07` (01), flags: OK for release. `pci_stub.c:327-342`
   clears `permissive` and `warned_on_write` before making the device
   available again. It changes neither host suspend behavior nor the global
   permissive parameter. This tree has no `pm_suspend` member in
   `xen_pcibk_dev_data`. The test checks the per-device flags only.
2. `a8fef6baaf35` (02), reset: revise the failure path with 07.
   `pci_stub.c:101-113` correctly preserves nonfatal `-ENOTTY` on PV and
   still calls `xen_reset_device()` on non-PV for success or `-ENOTTY`.
   Other failures now reach init. But a missing saved state skips the reset
   altogether (`452-462`), and the release callers at `133` and `311`
   still discard errors. Don't claim every handoff has succeeded. Handle
   save failure and define how a failed reset affects reuse.
3. `4bea286ad2a9` (03), VF header: correct the message and comment.
   `drivers/pci/probe.c:1892-1920` takes the class and subsystem **vendor**
   from the PF, but reads the revision and subsystem **device** from the VF.
   They aren't necessarily zero. The new read-only fields use the cached
   values and leave non-VFs alone. The test substitutes its own exact-width
   reader, not `xen_pcibk_config_read()` or its partial-read merging.
4. `02ff356a68b9` (04), work drain: revise. Unlinking under the list
   mutex, unlocking, then flushing before put is right for normal unplug.
   But `pci_stub.c:682-696` also calls release with only the PCI device
   lock held. Once it unlinks the last entry, `free_pdev()` can finish
   disconnect and free the backend without taking that device lock
   (`xenbus.c:88-105`, `passthrough.c:161-177`, `vpci.c:212-232`).
   The new flush at `passthrough.c:93` or `vpci.c:177` still needs the
   backend. Keep it alive through the flush and serialize bulk and individual
   teardown. Don't hold the list mutex across work that uses it. Test both
   callers, not just `lock=true` with a no-op mutex.
5. `bc3f680f0d9d` (05), VF reference: the get under the list lock and
   matching put are correct for `pci_dev` lifetime. They don't reserve the
   binding. `pci_stub.c:1686-1718` selects an idle VF, drops the lock and
   calls an unconditional `device_release_driver()`. A new assignment or
   driver can intervene. Revalidate the idle pciback binding under
   serialization with assignment and unbind. A wrapper kref alone would
   move final cleanup to the wrong context.
6. `39e4dc629537` (06), quirks: matching by device and unregistering on
   failure fix the identical-ID case. The new lock protects the outer list,
   not the fields traversed at `pci_stub.c:1400-1412`. Guest release can
   still free dynamic fields while the quirk remains registered
   (`pci_stub.c:329`, `conf_space.c:330-354`). Addition at
   `conf_space.c:433` also uses no common lock. Serialize field traversal
   with mutation, or take a stable snapshot. The fixture uses empty lists.
7. `d7b91f0007db` (07), cleanup: freeing fields before clearing drvdata
   and freeing the saved allocation on error are correct. Deferred init
   still calls the locked reset without taking the device lock, then
   `kfree(psdev)` on failure (`pci_stub.c:504-537`). That misses the
   `pci_dev_get()` at `86` and can leave the enable and MSI-X preparation
   at `433-448` outstanding. The immediate path instead drops the kref at
   `604` and enters release, which attempts another reset. Balance acquired
   resources exactly once on both paths. The init harness calls neither
   caller.

### Xe and the PCI core

8. `b5a4e9c4de2a` (08): separate optional disable from mandatory PF
   teardown. The sysfs `-EPERM` guard precedes teardown, but
   `xe_pci.c:1113-1131` ignores that return and continues removing Xe.
   This skips `pci_disable_sriov()`, unprovisioning and the matching PM
   put (`xe_pci_sriov.c:191-229`). PCI core only warns at
   `drivers/pci/iov.c:997-1007`. Also, pciback sets the assigned bit on
   bind and clears it on final unbind, not guest detach. An idle bound VF
   can therefore block sysfs disable. Test that case and PF removal.
9. `e6ef16db94ba` (09): protect one PF driver and its data throughout
   prepare, reset and completion. `drivers/pci/pci.c:5207-5234` reads
   `pf->driver` twice independently under a VF lock. Removal or reprobe
   can change it between callbacks. The lifetime contract at `iov.c:54-80`
   requires VF driver attachment and PF teardown ordering that 08 does not
   guarantee. Simply taking the PF mutex here reverses the PF-before-VF
   order at `iov.c:239-260`. Document the contract in `include/linux/pci.h`.
   Also handle a single VF with zero stride before using `pci_iov_vf_id()`
   (`iov.c:41-51,110-115`); the helper divides by that stride.
10. `51a83e3b385a` (10), with 09: prepare only for the reset that will
    generate the expected FLR, and pair it with completion or cancellation.
    The core prepares before trying **any** method, calls done on any
    success, and skips it on error (`pci.c:5271-5299`). For example,
    `pcie_flr()` can fail before issuing FLR (`4445-4458`). Xe has
    already set `FLR_WIP` and `FLR_PREPARE`. A retry can encounter the
    old operation. `xe_pci_sriov.c:279-305` discards every prepare result,
    including a possible multi-GT `-EUCLEAN` (`xe_sriov_pf_control.c:135-171`).
    An existing operation isn't necessarily this reset. Coordinate with
    `drivers/vfio/pci/xe/main.c:91-147`, which already prepares and waits,
    and test retries, overlapping work, PF removal and a failed GT with
    the real state machine. The zero-to-one-based VF conversion is correct.

## Xen and libxl

Paths below are relative to `xen/drivers/passthrough/` unless qualified.

1. `7b454e9678c6` (01): the `-EBUSY` check at `pci.c:877-935` runs
   under `pcidevs_lock` before vPCI, MSI or IOMMU teardown. It retains
   the device and marks it broken. Hardware-domain and `dom_io` removal
   remain available, subject to the existing PF-with-VFs rule. Clarify
   that the new condition also covers hidden `dom_xen` devices, not just
   running guests. It cannot stop physical removal: Linux logs a notifier
   error and returns `NOTIFY_OK` (`drivers/xen/pci.c:221-242`).
2. `7182f7a51b2f` (02): the locked check precedes deassignment and
   allows sibling VFs in different guests when the PF stays in dom0.
   A PF requested first is refused while a VF still belongs to the hardware
   domain, even if both are destined for one guest. Test both orders.
   `XEN_DOMCTL_test_assign_device` checks only the requested device
   (`pci.c:1905-1918`). The new refusal can thus occur after libxl grants
   resources (`libxl_pci.c:1342-1447`). Check the relationship at preflight
   where possible, keep the final check, and unwind earlier grants on failure.
3. `2e43bec3d135` (03): the ordinary replacement path now flushes the
   old DID, then the listed requester, before changing software ownership
   (`vtd/iommu.c:1625-1690,2792-2828`). Verify recovery with 04. The
   timeout fixture sets `MAP_ERROR_RECOVERY`, bypassing normal rollback.
   Basic quarantine uses unmap instead. `ats.c:72-86` clears the enable
   bit and unlinks the entry; the tests do not establish the manifest's
   claim about hardware ATC contents after disable.
4. `61e2d4553cb2` (04): **block this and 06**.
   `vtd/qinval.c:153-216` and `amd/iommu_cmd.c:57-105` return
   with a queued write of constant `1` to a reusable per-CPU slot. The
   next wait zeros the same word. A late write can satisfy it before its
   own command completes, even for another device. Marking a device broken
   does not retire the write. Don't reuse completion storage until the
   outstanding command is retired or safely isolated. Test two successive
   waits with delayed completion of the first. The current tests only
   simulate no completion. The shared backoff also grows after each timeout.
   The commit messages misstate the lock held while polling: AMD releases
   its command lock at `iommu_cmd.c:54`, and VT-d drops the register lock
   at `qinval.c:177` and `iommu->lock` on the mapping path at `iommu.c:1626`.

   On VT-d the timeout callback disables ATS before checking ownership
   (`pci.c:1809-1830`). `disable_ats_device()` unlinks without clearing
   membership state. Later unmap tests capability, not membership, and
   can unlink again (`vtd/iommu.c:1982-1984`). It also returns `drhd`
   even on unmap error (`2031-2035`). Make removal idempotent, check the
   current owner first and propagate errors. Recovery is not unconditional:
   `dev_invalidate_sync()` can fail to resolve the DID or ignore a timeout
   on an already broken device (`vtd/qinval.c:229-257`).
5. `0290e3465ea1` (05): the AMD flush follows the DTE flush even for
   an already enabled device. Confirm ATS list registration before relying
   on the timeout handler: a set hardware bit alone skips registration at
   `amd/pci_amd_iommu.c:279`, while `ats.c:72-86` requires a saved
   capability and list entry to disable ATS. The setup fixture starts with
   the new owner and counts calls, not ordering.
6. `b6bc7063fcf4` (06): in addition to the slot reuse in 04, AMD loses
   the error.
   `amd/iommu_cmd.c:284-316` calls the timeout handler with the **old**
   `pdev->domain` and returns void. `amd/pci_amd_iommu.c:275-289` returns
   success, so `reassign_device()` can move the device to the target at
   `481-501`. Return the error through setup and reconcile the already
   changed DTE with the retained owner before exiting. The timeout fixture
   replaces the handler. Also distinguish the device-wait operation from
   its duration: with the timeout parameter set to zero, AMD falls back to
   unlimited polling, while VT-d uses a zero-duration deadline.
7. `a085f37b44ce` (07): the VF queue-depth value agrees with Linux
   `drivers/pci/ats.c:164-187`, and non-VF zero still means 32. This
   does not verify shared-queue throttling. Linux also sets the PF source
   ID when DIT is supported (`drivers/iommu/intel/iommu.c:3408-3417`).
   The Xen queue-depth test covers neither that nor PF STU setup.
8. `e01893b7453a` (08), `tools/libs/light/libxl_pci.c`: revise the
   fallback and write checks. An exact-function test with simulated
   `open`/`write` returned `ERROR_NI` both for two absent paths and for
   `do_flr` denied plus generic reset absent. A zero-byte generic write
   and a short legacy write both returned success. Preserve the hard open
   error if fallback is absent and require full writes. Negative writes,
   including `EIO` and `ENOTTY`, return `ERROR_FAIL`, not `ERROR_NI`.
   This is distinct from pciback's unsupported-reset policy. There is no
   `no_strict_reset` field in this libxl IDL.

   The new error exit precedes stubdom setup and removes the Xenstore
   `domid` marker (`1588-1611,1703-1731`). It doesn't undo a prior
   `seize`. Define the intended disposition and test retry. For `.*`,
   `tools/libs/util/libxlu_pci.c:44-60` initializes function zero, but
   `libxl_pci.c:1665-1695` can select a different function after reset.
   Check the reset result for the actual function handed off. The detach
   path still ignores the return at `2116`.
9. `6e9db9c7d6f4` (09): the VF enable and memory-enable test matches
   `xen/arch/x86/msi.c:682-694`. Non-VFs retain the command-register
   check. The fixture tests the predicate, not MSI-X delivery. Linux
   pciback still checks PF `PCI_COMMAND_MEMORY` at `pciback_ops.c:218-220`.
10. `3747d705b5f6` (10): the capability ID and ordinary per-VF sizes
    agree with Linux. Bound the number of entries and validate the size
    before updating `vf_rlen` (`pci.c:670-688`). Xen's six-bit size field
    feeds `1ULL << (size + 20)` in `xen/include/xen/pci_regs.h:555-560`;
    encodings of 44 or above exceed the shift width. The fixture copies
    those macros and checks the cache, not the resulting MSI-X table or PBA
    address for a later VF.

## qubes-core-admin

I exercised the actual `DeviceCollection`, `DeviceAssignment`, PCI extension
and path helpers with temporary sysfs links. Libvirt responses and the bind
operation were mocked. The counts are calls, not hardware changes.

| Startup case | Observed |
|---|---|
| PF and assigned VF in different qubes, either direction | Refused before bind |
| VF attached only to another qube | Refused before bind |
| Sibling VFs in separate qubes; PF and VF in one qube | Allowed by the check |
| PF and another qube's `0000_00_18.1` instead of `00_18.1` | Allowed, one bind call |
| PF and a wildcard assignment resolving to that VF | Allowed, one bind call |
| VF with an unrelated `RemoteVM` present | `AttributeError: 'RemoteVM' object has no attribute 'devices'` |
| Ordinary PCI with that `RemoteVM` | Allowed, one bind call |
| Ordinary device followed by a conflicting PF | Refused after one bind call |

1. `4ac2b1b3ddf0` (01): revise `qubes/ext/pci.py:172-190,585-595`.
   Both port spellings above resolve to `0000:00:18.1`. Comparing a raw
   assignment key with one canonical path misses aliases and `*`. Compare
   resolved device identities, include attached-only devices, and skip
   domains without local devices as `qubes/vm/__init__.py:580-589` does.
   Validate the entire set before detaching any host driver. The code
   checks startup, not persistent assignment. PCI supports only `REQUIRED`;
   `DeviceCollection.attach()` rejects manual attachment before the new
   pre-attach hook (`qubes/devices.py:199-202,261-296`).
2. `d333cdaacf42` (02): replace the path and collection mocks with the
   real helpers and a valid sysfs topology. The supplied `_sriov_sysfs()`
   raises `AssertionError` in the real `sbdf_to_path()` because its links
   lack the `devices/pci<segment>:<bus>/...` hierarchy. Cover the failed
   rows above through startup. Four pre-fix failures (030-033) are missing
   helper errors, not four behavioral regressions. Tests 034-035 directly
   exercise the two handlers.
3. `ff53d79075f7` (03): OK for negative caching. I observed `UnknownDevice`,
   then `PCIDevice` after creating the link, then the identical cached
   object. Close clears the positive cache. Narrow the message: ordinary
   device enumeration constructs devices directly (`pci.py:414-441`).
   This does not invalidate a previously successful lookup on removal.
4. `347e8a0aa923` (04): the cache test fails for the intended reason on
   the parent of the fix. It simulates resolution rather than creating a
   VF. Prefer the device collection and a real fixture link over asserting
   a private helper's call count.

## Evidence and patch hygiene

- All 24 exports matched `git format-patch -1 --stdout --no-signature`
  byte for byte. `git diff --check` passed on every parent/commit pair
  and all three base/head ranges. The Qubes sequence is fix, tests, fix,
  tests. No `Signed-off-by` or `Co-authored-by` trailers. The exports
  say `[PATCH]`, not `[RFC PATCH]`. They are not ready-to-send RFC mail.
- Git authors match the manifest. All 24 `trees.json` author values are
  the shell error `bash: line 1: %ae: No such file or directory`. Regenerate
  them with a quoted format argument. All 29 listed SHA-256 values match.
  The 29 test files match the originals but are absent from the digest list.
  `tests/cases/xe_vf_reset.c:46` has trailing whitespace outside Git's check.
- The workspace shape checks returned zero with warnings about aggregate
  size and repeated statements. The separate commit-message checks rejected
  subject lengths on Linux 03, 08, 10; Xen 01, 02, 03, 05, 09; Qubes 04.
  These are local style checks, not upstream build failures.
- `c-harness.log` matches the C section of `verification.log`. All 25
  cases extract changed code. I replayed the parent and fix cases with
  GCC 13.3 and the supplied ASan/UBSan settings. There were 24 behavioral
  parent failures and one absent new helper, 25 passes on the individual
  fixes and 24 passes on the final trees. The quirk-only case manually
  frees the saved state and is rightly excluded after 07. I redirected
  the libxl fixture's hard-coded `/tmp` path in memory only. The mocks
  do not prove locking, device lifetimes or hardware completion.
- I ran pytest 7.4.4 in separate lane-local Git snapshots, checking
  the loaded module and source/test bytes. PCI results matched the log:
  base 24 passed; exclusion 6 failed/24 passed then 30 passed; cache
  1 failed/30 passed then 31 passed. The 54 generic `devices.py` failures
  were identical on base and head: missing `testclass`. With only the
  test metadata from `QUBES_TEST=1 python3 setup.py egg_info --egg-base
  test-packages` on the import path, all 54 passed on both. The event-loop
  deprecation warning remained. No supplied repository, patch or log was
  changed.


---

## Round 2

VERDICT: FAIL

Hold the series. The revised waits pass both delayed-completion tests, but
they still share completion storage across IOMMUs. AMD's timeout cleanup
can skip the DTE it just installed. Linux still has gaps in VF unbind and
reset coordination, and libxl still lacks grant rollback. The Qubes startup
changes pass all eight Round 1 cases.

## Scope

Read-only re-review by GPT-6.3 Astra, January 1, 2027. Patch numbers are
local to each series. Line numbers refer to these final trees.

| Repository | Base | Head | Head tree |
|---|---|---|---|
| Linux | `d88db0afbbce` | `e035c638a495` | `999acc5fafc25de17b95a2b657611ba5c12a4e80` |
| Xen | `c80235986e8e` | `3b2305c4a015` | `58ed8ca032d9cda36934ce726a525bc9a5e6f89a` |
| qubes-core-admin | `8e45f31d198d` | `d595947388dd` | `1626aa60bbcdd603ada5270e088dfe591bac982c` |

I ran the supplied tests synchronously in temporary directories in this
lane. All 32 applicable C cases passed on the final trees. The quirk-only
case passed at Linux 06, before 07 took over freeing the saved state.
These are GCC 13.3 ASan/UBSan runs of extracted functions with mocks.
I redirected the libxl fixture's `/tmp` path in memory. I did not run the
bundle's log-writing driver, build Linux, Xen or libxl, boot a qube, or
test hardware. The ordering and lifetime findings below are from source,
not observed hardware failures. I used local Git objects only; the sparse
Xen checkout lacked `xen/common/domctl.c`, so I did not verify the common
dispatcher between libxc and the PCI domctl handler.

## Linux: xen-pciback

1. **01 passes.** `pci_stub.c:353-365` clears both per-device flags
   before clearing the backend link. The global setting is unchanged.
2. **02/07 pass the resource checks, but save failure is incomplete.**
   `pci_stub.c:460-524,534-570,603-643` balances successful enable and
   MSI-X preparation on init failure. Both callers drop the PCI reference
   and free the wrapper without a second reset. Deferred init takes the
   device lock. Unbind frees fields before clearing drvdata. Missing
   stored state fails init, `-ENOTTY` remains nonfatal, and release logs
   reset failure rather than guaranteeing a clean handoff.

   Line 475 still ignores `pci_save_state()` itself. The core sets
   `state_saved` before saving capabilities, which can return `-ENOMEM`
   (`drivers/pci/pci.c:1691-1695,1814-1828`). The store at 1924-1955
   can then succeed. Route the save error through the same cleanup and
   test it separately. `pciback_init_device.c:50` models save as `void`.
3. **03 passes.** The message and comment distinguish PF class and
   subsystem vendor from VF revision and subsystem device, consistent with
   `drivers/pci/probe.c:1892-1920`. The fixture now calls the real
   configuration reader, including partial and merged reads.
4. **04 fixes backend lifetime across the flush.** Unbind holds a backend
   reference through release (`pci_stub.c:693-705,730-749`). The last put
   frees both allocations (`xenbus.c:68-80,103-124`). Both backends flush
   outside the list mutex. Bulk release pins the PCI device and rechecks
   membership under its device lock. Both scripted race cases passed.
   They are in `verification.log`, not the 31-case `verify_all.py` map.

   Individual Xenbus unplug still unlinks before taking the device lock
   (`passthrough.c:79-98`, `vpci.c:157-182`). If unbind runs in that
   interval, it finds no backend entry and removes the stub from the list
   (`pci_stub.c:746-756`). The later put then returns at 323-324 without
   dropping the assignment reference. Serialize that handoff too. The
   race fixture replaces the real put and tests bulk versus unbind, not
   this pair of individual releases.
5. **05 remains open.** The reference and `unbinding` flag protect the
   selected wrapper against reassignment. But `pci_stub.c:1783-1787`
   unlocks after checking the driver and before detaching it.
   `drivers/base/dd.c:1373-1383,1396-1404` reacquires the lock with no
   expected driver. The operation must check the same idle binding under
   the serialization that actually detaches it. The fixture sets the
   fourth driver to NULL before selection, not between check and release.
6. **06 passes the requested traversal check.** `quirks_show()` holds
   the quirk lock over both lists (`pci_stub.c:1439-1469`). Insertion and
   dynamic unlink take that lock, with freeing after unlink
   (`conf_space.c:342-354,438-440`). Full teardown unregisters first.
   The identical-ID test passes, but still uses empty field lists and
   no-op spinlocks. Lock coverage is a source check.

## Linux: PCI and Xe

8. **08 passes for Xe.** `xe_pci_sriov.c:238-288` refuses sysfs disable
   with `-EPERM` for assigned VFs, including idle pciback-bound VFs.
   `xe_pci_remove()` calls the unconditional helper before destroying
   driver state (`xe_pci.c:1113-1131`). The disable path removes VFs,
   unprovisions them and drops the PM reference. Both fixtures passed.
9. **09 is partial.** The zero-stride guard and callback documentation
   are present (`iov.c:41-55`, `include/linux/pci.h:1018-1034`).
   The core uses one driver pointer for the pair. Xe now orders removal
   correctly for a bound VF. But reading `pf->driver` once is not a
   lifetime reference (`pci.c:5229-5258`). The generic helper also runs
   without an attached VF driver. The existing lifetime guarantee in
   `iov.c:58-73` requires attachment, and `pci_iov_remove()` only warns
   if a PF driver leaves VFs enabled (1001-1011). Establish the lifetime
   for all supported callers without reversing PF/VF lock order. The
   fixture uses a static driver and never runs removal during reset.
10. **10 is partial.** The core brackets only `pcie_reset_flr`, propagates
    prepare errors, maps callback `-ENOTTY` to `-EIO`, and pairs each
    successful prepare with one done call. Xe converts the ID correctly
    and undoes earlier GT preparations on a later failure. Two requirements
    remain:

    - Cancellation tests `FLR_PREPARE` and then exits the entire work
      state (`xe_gt_sriov_pf_control.c:1807-1811,397-410`). The GuC path
      can consume that bit and queue work between those actions
      (1547-1553,1813-1825,1935-1949). Cancellation must only withdraw
      its own still-pending preparation. A failed PCI return is not proof
      that FLR was never issued (`pci.c:4458-4473`). The retry and
      failed-GT tests replace all three per-GT operations with a model
      (`xe_vf_reset.c:15-38`), not the requested real state machine.
    - A registered VF `reset_prepare` does not mean it ran. The normal
      PCI wrapper calls the VF hooks, so the skip avoids a duplicate there.
      But `drivers/vfio/pci/xe/main.c:167-176` calls generic close, which
      calls disable (`vfio_pci_core.c:804-821`). Disable directly calls
      `__pci_reset_function_locked()` at 778-785 without the wrapper.
      `pci.c:5225-5227` still skips the PF hooks. Coordinate based on
      which path actually owns the reset. The fixture checks only that
      a non-NULL handler suppresses the PF calls.

## Xen and libxl

Xen paths below are relative to `xen/drivers/passthrough/` unless noted.

1. **01 passes.** The removal guard precedes teardown, includes `dom_xen`
   and exempts the hardware domain and `dom_io`. The message correctly
   limits the claim to Xen state, not preventing physical removal.
2. **02 is partial.** Both assignment orders and the preflight predicate
   passed. The PCI domctl and final assignment use the same check under
   `pcidevs_lock` (`pci.c:1699-1705,1919-1945`). But libxl only preflights
   HVM at `tools/libs/light/libxl_pci.c:1598-1608`. It grants I/O, memory
   and IRQ access at 1342-1411 before final assignment at 1432. The
   failure exit at 1444-1448 deregisters timers and calls back. It does
   not unwind those grants. This applies to a late HVM refusal as well
   as PV. The Xenstore marker cleanup is not grant rollback.
3. **03 passes the ordinary rollback check.** The requester flush follows
   the old-DID flush. The fixture now tests the normal recovery branch
   without `MAP_ERROR_RECOVERY` and checks the restored DID
   (`vtd/iommu.c:1625-1690`). The flush result is injected. This does
   not prove hardware ATC contents or unconditional recovery.
4. **04/06 pass the specific delayed-write regression, not full isolation.**
   I ran both new tests against the Round 1 fixes, the Round 2 parents,
   the individual fixes and the final tree.

   | Test | Round 1 | Round 2 parent | Round 2 fix and head |
   |---|---|---|---|
   | `vtd-qi-wait-timeout` | `61e2d4553cb2`: `own_written` failed | Spin limit | Pass |
   | `amd-iotlb-wait-timeout` | `b6bc7063fcf4`: `own_written` failed, then spin limit | Spin limit | Pass |

   Both fixtures replay the first queued store at step 3 of wait two,
   then its own store at step 6. Both require the second store before
   returning (`vtd_qi_timeout.c:55-56,79-81`, `amd_iotlb_timeout.c:78-79,101-103`).
   VT-d uses a non-device second wait. AMD uses another device wait and
   mocks the handler. Zero-duration device waits now time out in both.
   Device timeouts no longer increase the shared backoff.

   Both implementations still reuse one word per CPU, not per IOMMU
   (`vtd/qinval.c:156-172,198-215`, `amd/iommu_cmd.c:58-83,88-102`).
   A delayed store from another unit can overwrite the new completion
   before software observes it. A non-device wait then has no terminating
   deadline. The manifest acknowledges this untested order. Isolate or
   retire outstanding stores before reuse and cover both completion orders.

   VT-d now checks the owner before disabling ATS, clears `cap_pos` after
   unlink and propagates unmap errors (`pci.c:1821-1844`, `ats.c:72-90`,
   `vtd/iommu.c:2035,2807-2814`). The repeated-disable test passed.
   `dev_invalidate_sync()` still returns an unresolved DID timeout without
   running the handler and ignores a timeout on an already broken device
   (`vtd/qinval.c:244-263`).
5. **05 passes the registration and ordering checks.** AMD requests
   registration even with the hardware bit set if `cap_pos` is missing.
   The fixture now checks DTE flush before ATC flush and skips broken
   devices. It models list registration, not the actual hardware.
6. **06 still needs DTE reconciliation for basic quarantine.** The error
   reaches setup and returns before the owner changes
   (`amd/iommu_cmd.c:322-326`, `amd/pci_amd_iommu.c:296-306,502-521`).
   The ordinary timeout fixture verifies a blocked DTE, not restoration
   of the old translation. But cleanup passes the old owner to the
   disable helper. For `dom_io` without a root table, that helper returns
   before touching the newly programmed DTE (29, 440-441). Basic quarantine
   without a unity mapping permits exactly that state
   (`amd/iommu_map.c:829-852`). `amd_setup_device.c:15` hardcodes
   `QUARANTINE_SKIP` to zero. Check the actual DTE on this path too.
   The ordinary cleanup also waits for non-device flushes (476 and
   `amd/iommu_cmd.c:384-395`), so the device timeout alone does not
   establish a bound for the whole operation.
7. **07 passes for queue depth.** VF depth is zero and non-VF zero
   still means 32. This does not cover shared-queue throttling, PF STU
   or the DIT source ID.
8. **08 passes reset I/O and retry, but wildcard selection is partial.**
   Only two absent paths give `ERROR_NI`. A hard open error without a
   usable fallback, negative writes, zero writes and short writes fail.
   The failed attach removes the marker, leaves a seized device bound
   for retry, and detach remains best effort.

   For `.*`, `libxl_pci.c:1503-1523` resets the first scan's functions.
   The later callback scans again at 1698-1728 and selects from that
   second mask. Nothing checks that the chosen function was in the reset
   set. Use the same validated set or verify the selected function before
   handoff. `libxl_pci_add.c:34-35,45` fixes the mask at `0x81` and
   replaces the selection callback. Its function-7 failure test passes
   for a stable mask.
9. **09 passes for the decode predicate.** VFs require both PF SR-IOV
   enable bits. Non-VFs retain the command-register test. This is not
   MSI-X delivery testing or a change to Linux pciback's separate check.
10. **10 passes.** `pci.c:670-697` bounds the count and index to six BARs
    and checks size `<= 43` before shifting by `size + 20`. The fixture
    accepts 43, skips 44 and 63, and stops at entry 5. It checks the cache,
    not the resulting MSI-X table or PBA address.

## qubes-core-admin

**01/02 pass all eight startup rows.** The tests use real collections,
assignments and path helpers, with a copied sysfs hierarchy under
`devices/pci0000:00`, real PF/VF symlinks and mocked libvirt and attached
device events. The wildcard goes through enumeration and `sbdf_to_path()`.
`qubes/ext/pci.py:152-192,585-601` compares resolved identities and
validates the entire list before binding. This is a startup check, not
an assignment-time restriction.

| Round 1 row | Test | Round 2 result |
|---|---|---|
| PF and VF assigned to different qubes, both directions | 030 | Refused before detach |
| VF attached only to another qube | 031 | Refused before detach |
| Same-qube PF/VF and separate sibling VFs | 032, 033 | Allowed |
| Segment alias `0000_00_18.1` | 034 | Refused before detach |
| Wildcard `*` resolving to the VF | 035 | Refused before detach |
| VF with unrelated `RemoteVM` | 036 | Allowed |
| Ordinary PCI with that `RemoteVM` | 036 | Allowed |
| Ordinary device before conflicting PF | 037 | Refused, zero detaches |

**03/04 pass for negative caching.** Test 040 uses the dom0 collection,
creates a bus symlink and checks the resolved SBDF and object identity.
The link target directory for `18.5` is absent. This exercises the real
`lexists()` lookup (`qubes/utils.py:512`), not creation of a physical VF.
Successful lookups remain cached until close. Enumeration is separate.

I used pytest 7.4.4 in lane-local Git archives, checked the imported paths
and source/test bytes, and generated test entry points with
`QUBES_TEST=1 setup.py egg_info --egg-base test-packages`.

| Source and tests | Result |
|---|---|
| Base with 02 tests | 5 failed, 27 passed; expected refusals missing |
| Round 1 head with 04 tests | 034-037 failed, 29 passed; alias, wildcard, RemoteVM, one early detach |
| Parent of 03 with 04 tests | Only 040 failed, 32 passed; still `UnknownDevice` |
| Round 2 head | 33 PCI and 54 generic device tests passed |

The existing event-loop deprecation warning remained.

## Export checks

All 24 authors, committers, subjects and tree IDs match Git and the
recorded identity. The longest subject is 60 characters. All three series
match `git format-patch --stdout --no-signature` with the usual message
separators and `--rfc` for Linux and Xen. Those 20 patches use numbered
`[RFC PATCH]` subjects. The four Qubes patches use numbered `[PATCH]`
subjects as specified in the manifest. No sign-off or co-author trailers.

All 62 listed SHA-256 digests match, including all 33 test files, which
also match the originals. Only the manifest itself is unlisted.
`git diff --check` passed for every commit and all three full ranges.
Commit messages, added lines and test files have no trailing whitespace.
The literal bundle-wide check is not clean: `c-harness.log` has six
trailing-space lines and `verification.log` has eight, all captured output.


---

## Round 3

VERDICT: FAIL

Xe can still lose a reset notification during cancellation. I reproduced
this with the extracted driver code. Libxl now undoes the guest's grants
on late assignment refusal, but not the grants made earlier to its
stubdomain. The latter is a source finding, not a live observation.

## Remaining Round 2 items

### Linux 10: the bit clear is atomic, but cancellation is not

`xe_gt_sriov_pf_control.c:311-319,1834-1838` uses `test_and_clear_bit`
on `FLR_PREPARE`. If the GuC already took that bit, cancellation leaves
the queued reset alone. The supplied `xe-vf-reset-callbacks` test passes
and now runs the real per-GT transitions, including retry, rollback on
the second GT, and accepting an existing VF announcement.

The opposite order still fails. After cancellation clears `FLR_PREPARE`
but before it releases `FLR_WIP`, `pf_begin_vf_flr()` sees work in
progress and no pending announcement. It returns `-EALREADY` without
queuing work. The report handler ignores that return. Cancellation then
clears the remaining state and signals completion (lines 397-410,
1547-1579, 1840-1852, 1962-1976). A PCI error can follow the FLR write
(`drivers/pci/pci.c:4458-4473`).

I replayed case 8 of `out/tests/cases/xe_vf_reset.c` with only the timing
of `guc_races(b, false)` changed in memory. The supplied mock calls it
before the read and clear. I moved it immediately after the clear,
before the mock returns. The extracted code and assertions were unchanged.

```text
  FAIL <stdin>:175: ST(0, FLR_WIP) && ST(0, WIP) && ST(0, FLR_SEND_START) && the_xe.gts[0].queued[VFID] == 1 && !the_xe.gts[0].cs[VFID].done.done -- a FLR reported by the GuC during the cancel was wiped (state 0)
RESULT: FAIL (1 check(s) failed)
```

The manifest acknowledges this window. The cancellation and report
paths need to agree on who owns the transition, including this order.
Keep both timings in the regression test.

### Xen 02/11: rollback covers only the current domain

`libxl_pci.c:1754-1763,1769-1802,1849-1851` adds the device to the
stubdomain first and then to the guest. `do_pci_add()` overwrites
`pas->pci_domid` on each call (1072). The first call grants BAR and IRQ
access but skips `xc_assign_device()` for the stubdomain (1408-1428,
1449-1549). On a late guest refusal, the local flags and `domid` at
1555-1565 cover only the guest. The failure callback at 1859-1887 removes
the Xenstore marker, not the stubdomain grants. Normal detach explicitly
visits the stubdomain at 2200-2215.

`libxl-add-unwind` failed on Round 2 and passed on Round 3 for direct
PV and HVM refusal, including the PVH dom0 GSI case. Its stubdomain
helpers always return false or zero. Track the successful first stage
and undo its grants too on late refusal. Test both domain IDs, with
the first stage succeeding and the second refused.

## Checks that passed or were explicitly deferred

| Item | Result |
|---|---|
| Linux 02/07 | `pci_stub.c:475-485,516-529` propagates save failure through cleanup before storing or resetting. Round 2 returned 0 and reset the device. The save-error case passed at 02 and HEAD. Separate store and cleanup tests passed, including balanced enable/MSI-X calls, no remaining quirk and zero live allocations. |
| Linux 04 | Both backends pin the PCI device, take its lock before unlinking, and recheck membership. Only the winner flushes and puts (`passthrough.c:89-126`, `vpci.c:168-211`). Both individual-unplug tests went from zero puts and one outstanding reference to one put and zero references. Both flush tests passed. |
| Linux 05 | Accepted as deferred, not fixed. The commit and `MANIFEST.json` `open_items` explicitly drop the check-before-detach claim. The patch retains the device reference and assignment exclusion. The reference test passed. `device_release_driver()` can still detach a replacement driver (`pci_stub.c:1741-1795`). |
| Linux 09/10, VFIO and lifetime | Xe close calls generic close, then disable, then the locked reset if the trylocks succeed (`drivers/vfio/pci/xe/main.c:167-176`, `vfio_pci_core.c:778-785,804-826`). A registered VF hook no longer suppresses PF callbacks. The PCI test changed from `F` to `PFW` for this case and from `PFW` to `F` without a VF driver. |
| Xen 04/06, waits | VT-d and AMD allocate sequence numbers under their respective queue locks and poll status in each IOMMU, not on the CPU (`vtd/qinval.c:158-196`, `amd/iommu_cmd.c:60-95`). Both old versions hit the 1,000,001-iteration limit. Both new versions passed stale-before-own and own-before-stale before the next poll, reverse-unit reuse, same-unit ordered completion, wrap and zero timeout. |
| Xen 06, basic quarantine | `amd/pci_amd_iommu.c:296-308,442-478,504-519` disables the newly programmed target DTE before returning the error. With `dom_io` and no root table, Round 2 left translation enabled. Round 3 returned `-ETIMEDOUT`, retained `dom_io` and left `v=1, tv=0`. This blocks translation rather than restoring an old mapping. |
| Xen 08 | `libxl_pci.c:1623-1645,1751,1820-1851` selects `.*` from the saved reset mask. With a first mask of `0x01` and a possible later `0x81`, Round 2 handed over function 7. Round 3 selected from `0x01`. Stable `0x81` selected 7, and failure resetting 7 stopped handoff. |

The PF lifetime argument is conditional on the documented driver
contract, not a new module reference. The VF lock and attached driver
are required (`pci.c:5201-5269,5296-5326`, `iov.c:58-85`).
`include/linux/pci.h:1018-1037` requires the PF to keep callback state
until `pci_disable_sriov()` returns. Xe does so before tearing down
driver state (`xe_pci.c:1113-1131`, `xe_pci_sriov.c:191-224,282-288`).
I checked VFIO from local Git objects, not a running driver.

## Unchanged patches and export checks

All 14 previously passing patches match Round 2 in author, author date,
message and code hunks. All four Qubes commit IDs are identical. Linux
01/03/06/08 and Xen 01/03/05/07/09/10 have identical Git diffs except
for Linux 06's blob IDs and hunk offsets. Rebased IDs and Xen's new
11-patch numbering mean the mail files are not all byte-identical.

| Repository | Round 3 head tree | Commit checks | Message warnings | Shape warnings |
|---|---|---:|---:|---:|
| linux-xe | `2a736e2ab766187a333b2ccf22ae4a6b337e3a19` | 10 | 40 | 6 |
| xen-sriov | `154d9d7e44cb647df568f8339451ca8b959c2737` | 11 | 35 | 6 |
| qubes-core-admin | `1626aa60bbcdd603ada5270e088dfe591bac982c` | 4 | 8 | 2 |

All 64 listed SHA-256 digests matched. Only the manifest itself is
unlisted. All 34 test files match the originals. All 25 exports match
`git format-patch --stdout --no-signature` with mail separators and
`--rfc` for Linux and Xen. Commit metadata and trees matched Git.

`git diff --check` passed for every commit and all three base-to-head
ranges. `style-check --kind commit-msg` on each message and `--kind shape`
on each full branch returned **0 failures**. Message warnings concerned
sentence style, wrapping and subject form. Shape warnings concerned
series size and repeated code. No changes were made to clear warnings.

Review date: January 1, 2027. I ran 15 distinct supplied C cases on the
final trees, all passing as supplied, with GCC 13.3 and ASan/UBSan.
These use extracted functions, scripted scheduling and mocked hardware.
The additional Xe timing failed as shown above. I did not build or boot
Linux, Xen or libxl, race real threads, test hardware, or rerun the
unchanged Qubes suite. All commands ran in the foreground with scratch
files confined to this lane.


---

## Round 4

VERDICT: FAIL

Linux 10 closes the Round 3 cancellation race. Xen 11 now rolls back both
domains when guest assignment fails, but still leaves the stubdomain's
grants in place if its own Xenstore operation fails. The other 23 patches
are byte-identical to Round 3.

## Xen 11: first-stage rollback still fails

The stubdomain gets access before the guest gets the device. In
`tools/libs/light/libxl_pci.c:1554-1595`, the stubdomain skips
device assignment but still sets `assign_done = true`. Its Xenstore
operation can then fail, for example at transaction start or commit
(`:202-227`). The local rollback skips cleanup because `assign_done` is
true. Both saved grant flags are false because `rc` is nonzero. The final
callback therefore revokes nothing (lines 1808-1823, 1898-1914 and 1416-1427).
This is before guest assignment, not the documented post-assignment case.

I reran `libxl-add-unwind`. Four checks failed on `c07ccec5b` and all
passed on `ebebd354a`. The supplied Xenstore error test uses `run()`,
not `run_stubdom()`. I also ran the latter with the existing Xenstore
error setting and read its counters. I didn't change the bundle.

| Mocked result | Guest grants | Stubdomain BAR grants / revokes | Stubdomain IRQ state |
|---|---:|---:|---|
| Late guest refusal | 3, all revoked | 3 / 3 | Unmapped once, permission removed |
| Stubdomain Xenstore error, PIRQ | 0 | 3 / 0 | 1 mapped, 1 permitted |
| Stubdomain Xenstore error, GSI | 0 | 3 / 0 | 1 mapped |
| Successful attach | 3 retained | 3 / 0 | 1 mapped, 1 permitted |

The partial-failure cases also don't prove exact rollback. A failed
second memory grant produced two grants but three revoke calls. The
supplied test expects three revokes. A failed IRQ permission grant
produced one unmap and a permission balance of `-1` in the mock.
These are excess calls, not proof of a double revoke on live Xen.

Keep rollback active until the stubdomain has successfully handed off
its grants to the next stage. Track successful grants separately from
mapping an IRQ or opening the resource file. Test first-stage Xenstore
failure with both IRQ models and require balanced counts.

## Linux 10: Round 3 race fixed

`drivers/gpu/drm/xe/xe_gt_sriov_pf_control.c:1787-1799,1843-1867,2236`
uses the same per-GT lock for announcement, cancellation and the GuC
report. A report that wins consumes the pending bit, so cancellation
leaves the queued work alone. If cancellation wins, it clears the old
state before the report can start fresh work and reset the completion.

Cancellation still wakes waiters on the old work via `complete_all()`
(`:386-411`). That wakeup is not a successful PCI reset: `pci_vf_flr_done()`
preserves the original reset error (`drivers/pci/pci.c:5252-5267`).
The harness checks that a newly queued reset has an unsignaled completion.
It doesn't establish that an independent waiter can distinguish cancellation
from success.

`xe-vf-reset-callbacks` failed three timing checks on `0eafbf9e9`.
It passed all four scripted timings on `6cc075ebd`. `pci-vf-reset-hook`
also passed on that head.

## Export and test evidence

All 64 listed SHA-256 digests match. Only the manifest itself is unlisted.
All 25 patch files match Git's formatted mails after removing the separator
between messages. The commit chains, metadata, individual trees and logged
head trees match Git. `git diff --check` passed for each commit and range.

| Repository | Round 4 head tree | Identical Round 3 patches |
|---|---|---|
| linux-xe | `53828f3a412957a4ba9dfb24d07716683a5a2254` | 01-09 |
| xen-sriov | `9a72fccd23d543f6633c9846f52d4a26f99760a8` | 01-10 |
| qubes-core-admin | `1626aa60bbcdd603ada5270e088dfe591bac982c` | 01-04 |

SHA-256:

```text
048451a549b4fd9091f12a7fa1a00e9e0c699e400539f86cdaaa70c93fd9b34a  MANIFEST.json
e8833e1df19fab492eeb8560cd38768cd99f47b3f1a1f25b504430c6ede9a48c  verification.log
b78509853aef8533e218ea75494c13f2611c5b382d7ae8a19b6e74b5f9317d75  live-qubes-4.3.2-before-after-reversal.log
```

The separate Qubes log shows the same device remaining permissive for
the next strict qube on stock, clearing on the patched module, then
remaining permissive again on restored stock. A second permissive qube
worked and cleared on exit. Both KSM settings were off. The log records
kernel 6.18.51-1, Xen 4.19.5-2, clean stock RPM verification at both ends
and no remaining test qubes. I reviewed the log, not a new live run.
`pciback-permissive-reset` passed on the Round 4 head.

I ran the focused extracted-C tests with GCC 13.3 and ASan/UBSan, all
in the foreground. The bundle records 34 passing final-tree C cases
and 33 PCI plus 54 device tests for Qubes. I didn't rerun those full
suites. `verification.log:16-18` explicitly excludes kernel, Xen and
libxl builds and real concurrency tests. The sibling `fix-sriov-xe`
KUnit/UML log covers a different 17-patch tree (`3c422349d`), not Linux
10 here. I couldn't verify a matching KUnit/UML run or full libxl build.

Written with AI assistance: the agent reviewed the code, ran the focused tests and checked the supplied logs and exports, with no separate human verification.


---

## Round 5 (Final PASS)

VERDICT: PASS

Xen 11 fixes the Round 4 blocker. Both first-stage Xenstore failures
left the stubdomain with no active ranges, IRQ mappings or permissions.
The guest received no grants. The partial failures reported in Round 4
now revoke exactly what succeeded.

## Rollback

I ran `python3 -B out/tests/run_test.py libxl-add-unwind REV` with GCC
13.3, ASan and UBSan. Seven of 32 checks failed on `ebebd354a` (exit 1).
All 32 passed on `ee3fb1b41` (exit 0). These were extracted C functions
with mocked Xen calls and sysfs, not a live Xen or full libxl run.

| Stubdomain failure | Round 4 | Round 5 |
|---|---|---|
| Xenstore, PIRQ | 3 ranges, 1 mapping, 1 permission left | 3 revokes, 1 unmap, 1 permission removed |
| Xenstore, GSI | 3 ranges, 1 mapping, 1 permission left | 3 revokes, 1 unmap, 1 permission removed |
| Second memory grant, after one memory and one port grant | 2 grants, 3 revokes | 2 grants, 2 revokes |
| PIRQ permission denied | 1 unmap, permission balance -1 | 1 unmap, no permission removal, balance 0 |

The mixed-range and PIRQ permission checks also passed for the guest.
With memory ranges only, I saw 0, 1 and 2 revokes for 0, 1 and 2 grants.

In `tools/libs/light/libxl_pci.c:1570-1615`, only the guest marks
assignment complete. A stubdomain error triggers local cleanup and
leaves nothing for the final callback to revoke again. The BAR loop
excludes the failed resource, and the PIRQ path tracks mapping and
permission separately (`:1340-1367`, `:1405-1422`, `:1483-1555`).

## Scope of the GSI result

The supplied GSI mock counts mappings only. I also ran the extracted
x86 helpers with separate mapping and permission counters. Both balanced
on the revised Xenstore error path.

A different failure, before Xenstore, still leaves one mapping in that
test on **both** heads. If the GSI permission grant itself fails after
mapping, `libxl_x86.c:934-946` returns without unmapping. The caller
hasn't set `irq_mapped` yet (`libxl_pci.c:1519-1525`). I counted zero
unmaps and zero permission removals. This helper is unchanged from the
series base. The pass covers only the Round 4 cases, not that separate
GSI helper failure.

## Bundle integrity

I regenerated Round 4 mail from the Git heads identified by the previous
verdict's trees and the reflogs. All 24 other exports matched byte for
byte. Only Xen 11 changed, and its source delta is confined to
`tools/libs/light/libxl_pci.c`.

All 25 Round 5 exports match Git. All 64 listed SHA-256 digests match.
Only the manifest itself is unlisted. All commit chains, individual
trees and logged head trees match Git. `git diff --check` passed for
each commit and each series.

| Series | Unchanged patches | Round 5 head tree |
|---|---|---|
| linux-xe | 01-10 | `53828f3a412957a4ba9dfb24d07716683a5a2254` |
| xen-sriov | 01-10 | `c893197715359d822a1f3e12ce8726b9a2db800f` |
| qubes-core-admin | 01-04 | `1626aa60bbcdd603ada5270e088dfe591bac982c` |

`MANIFEST.json` SHA-256: `87228fcd011ffd2ade657411eee0e66bc99353b5fcc80598dfa80e71a9f1efe8`
