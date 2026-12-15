# Review: QubesOS/xen `dev-qubes` and qubes-vmm-xen `main` past `release4.3`

Branches reviewed (12 December 2026):
- `QubesOS/xen` `dev-qubes` `119f9b8f47`: 56 commits on top of upstream `staging` `ada7fa3491` (20 Nov 2026), all re-committed by Val Packett on 22 Nov 2026.
- `QubesOS/qubes-vmm-xen` `main` `9b0525d` (4.22.0-1): 8 commits past `release4.3` (update to 4.22, XSA-523, README, test subpackage, CI, archlinux deps).

## Method

1. Matched every `dev-qubes` commit to the `qubes-vmm-xen` patch files with `git patch-id --stable` (`pid-files.txt`). For non-matches, compared the added and removed lines with the `main` or `release4.3` patch of the same name.
2. Compared every `main` patch with its `release4.3` counterpart the same way. The `release4.3` queue was audited earlier (tracker `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`, advisories 08, 37 and 45).
3. Reviewed every substantive difference, guest-reachable surfaces first.

## Result

| Group | Commits | Verdict |
|---|---|---|
| Identical patch-id to a `main` patch (and in most cases also to `release4.3`) | 47 | Already audited code. Clean for this pass. |
| Differences only in whitespace, comments or declaration placement (`22b40f9152` PAT robustness, `881815cbeb` Linux PAT (a duplicated "and is" in a comment), `c52e746d52` EFI memory descriptors, `d766f0db3e` EFI GetTime) | 4 | Clean. Same logic as the audited `release4.3` patches. |
| Hypervisor-internal power management, not guest-reachable (`b80d15b058` mwait-idle ACPI, `2abeb82367` HWP default) | 2 | Rebase adaptations. Clean. |
| Build only (`4f2c5731af` x86/boot text-gap alignment, `119f9b8f47` `combine_two_binaries.py` error message) | 2 | Clean, no runtime code. |
| `0bc9cd4722` "Always allocate domid sequentially, and do not reuse them" | 1 | **Two bugs, below.** Dom0-only trigger, so a functional/reliability issue, not security. |

Guest-reachable surfaces in this series (hypercalls, emulation, grant/evtchn, IOMMU, stubdomain interfaces, libxl paths a stubdomain can reach): `0617`/`0619` stubdomain IRQ control, `0607`/`0608` vchan-socket-proxy reconnect marker (stubdomain QMP), `0610`-`0614` stubdomain suspend, `1015` gnttab v2 off, `0619`/`1018` PAT in `mm.c`, `0624` hwdom MSR read. All are patch-id-identical to `main`, or comment-only different from the audited `release4.3` versions. The three one-line `main` vs `release4.3` differences (`0610` drops a now-duplicate `dm_domid` declaration, `0612` drops a log line, `0628` IGD class check moved upstream) don't change behaviour. `1200-hypercall-XENMEM_get_mfn_from_pfn` (still applied in `main` by `%autosetup`) is hardware-domain only and was already recorded in tracker advisory 08. `main` also drops `0631` (legacy IRQ skip; now upstream in 4.22) and the `0300`-`0305` sub-page-RO/time patches that went upstream.

`main`'s rewrite of patch 1011 onto 4.22's `xen/common/domid.c` is correct. A harness built from the real 4.22.0 `domid.c` with `main`'s 1011 applied refuses explicit domids, never reuses a freed ID, and returns `DOMID_INVALID` cleanly after exhaustion (`harness-domid/run-main422.log`). Through `do_domctl()`'s normal `break` that becomes `-EEXIST`, so no lock leaks.

## `dev-qubes` `0bc9cd4722`: domid patch reintroduces old bugs

`dev-qubes` doesn't carry the `domid.c` version that `main` uses. Its commit message says "[val: brought back is_free_domid]": the domctl-based allocator from 4.19 was restored on top of a `staging` tree that has had a central domid allocator since 4.22. That causes two problems.

**1. `domctl_lock` leak, same as `release4.3` (advisory 37, our `qubes-vmm-xen#226`).** In `xen/common/domctl.c`, the `XEN_DOMCTL_createdomain` case runs after `domctl_lock_acquire()`, and its three new error paths use `return -EINVAL` (explicit domid), `return -ENOMEM` (rover exhausted) and `return -EEXIST` (domid in use). All three skip `domctl_lock_release()` at the end of `do_domctl()`. After the first such return, every later domctl that needs the lock spins in hypercall continuations, so the toolstack hangs instead of reporting an error. Trigger: dom0 only (an explicit domid, or about 32,750 domain creations since boot, which long-running systems with many disposables could reach). Evidence: source reading of `dev-qubes` `xen/common/domctl.c`. The identical pattern in 4.19 was shown live in nested Xen earlier (tracker `saturation/s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch`, advisory 37). Not rebuilt for `staging`.

**2. Domid bitmap never set, so `domid_free()` hits `ASSERT` on every domU teardown in debug builds.** On `staging`, `XEN_DOMCTL_createdomain` gets its domid from `domid_alloc()`, which sets a bit in `domid_bitmap`. `_domain_destroy()` (`xen/common/domain.c`, unchanged) always calls `domid_free(d->domain_id)`, which does `ASSERT(__test_and_clear_bit(...))`. The `dev-qubes` patch removes the `domid_alloc()` call and takes the ID from a static rover instead. The bit is never set, so the first domU destruction fails the assertion. Debug hypervisors panic. Release builds do nothing, because `ASSERT` compiles out and nothing else reads the bitmap after boot (the only other `domid_alloc()` callers are boot-time dom0 setup and dom0less). Qubes ships a debug hypervisor variant (`xen-hypervisor-debug`, `xen-...~debug.gz` in `xen.spec.in` lines 339-560), which users boot for troubleshooting.

Harness evidence (real `dev-qubes` `xen/common/domid.c` with upstream's own `tools/tests/domid/harness.h`; the lifecycle around it is hand-modelled from `domctl.c` and `domain.c`, `harness-domid/test-qubes-1011.c`):

```
$ ./test-qubes-1011 upstream      # staging createdomain: domid_alloc(DOMID_ANY)
dom0 domid_alloc(0) = 0
staging createdomain -> domid 1
_domain_destroy -> domid_free(1)
domid_free returned normally
$ ./test-qubes-1011 qubes         # dev-qubes createdomain: rover, no domid_alloc
dom0 domid_alloc(0) = 0
dev-qubes createdomain -> domid 1
_domain_destroy -> domid_free(1)
test-qubes-1011: src/xen/common/domid.c:92: domid_free: Assertion `rc' failed.
Aborted
```

Evidence tier: harness of the real allocator plus source reading of the caller change. Not booted. No debug `dev-qubes` hypervisor was built.

Impact and priority: neither bug is reachable from a qube, and `dev-qubes` isn't what R4.3 ships. R4.3 ships `release4.3` (bug 1 only, already reported as #226), and the next release currently builds from `main` (correct). This only matters if `qubes-vmm-xen` is regenerated from `dev-qubes`. Low priority. The fix is to take `main`'s `domid.c` version of 1011 into `dev-qubes`.

## Not reviewed

- Upstream `staging` code itself between `ada7fa3491` and `fd1959f8f6` beyond the commits in `xsa-mapping.md` (that's upstream review, not Qubes code).
- `dev-qubes` wasn't built or booted.
