# qubes-linux-kernel: repair of the Xen driver hardening series

Repository: `/srv/qubes-lab/repos/qubes-linux-kernel`, branch `fix/security-hardening` (9 commits on `origin/main` 74975ed, kernel 7.3.5).
Export: `qubes-linux-kernel.patch` (`git format-patch --stdout origin/main..fix/security-hardening`). Logs: `logs/`.

Every test below was run twice. The "after" run is on the commit itself. The "before" run is on the commit's parent with that commit's `tests/` checked out (`logs/scripts/evidence.sh`). The kernel tests take the signature-verified `linux-7.3.5.tar` that `make get-sources` fetches, apply every `PatchN` of `kernel.spec.in` with rpm's `%autopatch` options, cut the real functions out of the patched files, and run them in C harnesses (`tests/harness/*.c`) built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| xen-pciback-pm-suspend.patch: `xen_pcibk_suspend_noirq()` returns early for a device without driver data (kept from 34b633a) | `tests/test_pciback_pm_suspend.py::test_suspend_noirq_handles_missing_drvdata` | FAIL: UBSan "member access within null pointer of type 'struct xen_pcibk_dev_data'" | PASS | `logs/01-pciback-pm-suspend-before.log`, `logs/01-pciback-pm-suspend-after.log` |
| kernel-updater: 30 s timeout on the releases.json request (kept from 34b633a) | `tests/test_kernel_updater.py::test_request_uses_timeout` | FAIL: `assert None == 30` | PASS | `logs/02-kernel-updater-timeout-before.log`, `logs/02-kernel-updater-timeout-after.log` |
| kernel-updater: a stable-X.Y branch matches only X.Y and X.Y.* (kept from 34b633a) | `test_branch_matches_version_boundary`, `test_branch_matches_exact_release` | FAIL: stable-6.1 picked `6.18.3` and `6.10.2` | PASS | `logs/03-kernel-updater-branch-match-before.log`, `logs/03-kernel-updater-branch-match-after.log` |
| kernel-updater: return None when no release matches (kept from 34b633a) | `test_branch_without_releases_returns_none`, `test_empty_release_list_returns_none` | FAIL: `IndexError: list index out of range` | PASS | `logs/04-kernel-updater-no-match-before.log`, `logs/04-kernel-updater-no-match-after.log` |
| xen-pciback (LXV-01): `valid_request()` only accepts offsets within 0 .. `cfg_size - 1` | `tests/test_xen_backends_hardening.py::test_pciback_config_space_accesses_stay_inside_the_device` | FAIL: 13 of 22 requests outside the config space reach the device (offsets -4, -1, -2, INT_MIN, -4096, 256 on a 256-byte device, 4096 on a 4096-byte device, reads and permissive writes) | PASS: all 13 refused with `XEN_PCI_ERR_invalid_offset`, no device access; the 9 in-range requests still reach the device | `logs/05-xen-pciback-before.log`, `logs/05-xen-pciback-after.log` |
| xen-netback (LXV-02, repaired): an impossible control ring `req_prod` sets `vif->disabled`, turns the carrier off with `xenvif_carrier_off()`, and ends the IRQ handler loop | `test_netback_ctrl_ring_handles_an_impossible_producer_index` (real `xenvif_ctrl_irq_fn()` loop, real `xenvif_carrier_off()`, real ring.h/netif.h macros) | FAIL on origin/main: "the backend handled more control requests than the frontend can have queued". FAIL on the old branch hunk (39ce628): "the error path runs again and again: the IRQ handler does not return". FAIL with `xenvif_fatal_tx_err()` instead: UBSan NULL `list_head` access when the event arrives while `connect()` is still setting up the queues | PASS: 0 requests handled, vif disabled, carrier off, handler returns after one pass, later events are spurious, a well-behaved ring still works | `logs/06-xen-netback-before.log`, `logs/06-xen-netback-after.log`, `logs/old-series-39ce628-with-final-tests.log`, `logs/netback-variant-xenvif_fatal_tx_err.log` |
| xen-blkback (LXV-04): a ring is marked active only after `read_per_ring_refs()` succeeds | `test_blkback_disconnect_after_a_failed_ring_setup` | FAIL: `WARN_ON(i != XEN_BLKIF_REQS_PER_PAGE * nr_ring_pages)` in `xen_blkif_disconnect()` after a failed connect (1, 1 and 2 warnings in the 3 failure cases) | PASS: 0 warnings; rings that were set up are still unbound and freed | `logs/07-xen-blkback-before.log`, `logs/07-xen-blkback-after.log` |
| xen/evtchn (LXV-07): `IOCTL_EVTCHN_BIND_STATIC` returns -EACCES on a descriptor restricted with `IOCTL_EVTCHN_RESTRICT_DOMID` | `test_evtchn_restricted_descriptor_cannot_bind_static_ports` | FAIL: restricted descriptor binds port 9 (rc 0) | PASS: -EACCES, nothing bound; the other bind ioctls behave as before | `logs/08-xen-evtchn-before.log`, `logs/08-xen-evtchn-after.log` |
| xen/gntalloc (LXV-08): `add_grefs()` queues an entry only after its grant succeeds and frees the page and entry on failure | `test_gntalloc_failed_allocation_keeps_the_grant_count` | FAIL: after a failed grant `gref_size` is 1 instead of 2 and a page is leaked; after close `gref_size` is 4294967294 and the next allocation fails with -ENOSPC; LeakSanitizer reports the page | PASS: `gref_size` correct, no page held, the next allocation succeeds | `logs/09-xen-gntalloc-before.log`, `logs/09-xen-gntalloc-after.log` |

## Kept and dropped

Kept:
- **xen-pciback offset bounds (LXV-01).** The hunk the reviews found sound, unchanged. The test shows that out-of-range offsets no longer reach the device.
- **xen-netback control ring (LXV-02), repaired.** The old hunk called `xenvif_carrier_off()`, which never sets `vif->disabled`, so the handler looped forever. The new patch sets `vif->disabled` and turns the carrier off directly, then stops the loop.
- **xen-blkback `ring->active` ordering (LXV-04).** The hunk the reviews found sound, unchanged. Proven by the WARN_ON count.
- **xen/evtchn `BIND_STATIC` restriction check (LXV-07).** The hunk the reviews found sound, unchanged. Proven.
- **xen/gntalloc `add_grefs()` error path (LXV-08).** Both reviews called this hunk correct, and it is unchanged. Proven.
- **The content of 34b633a.** That is the pm-suspend NULL check and three kernel-updater fixes, which were already on the branch. Its code is unchanged; it is split into one commit per behaviour, and each commit is proven.

Dropped:
- **xen/privcmd (LXV-06).** `alloc_ioreq()` is not built into Qubes kernels: it needs `XEN_PRIVCMD_EVENTFD`, which depends on `XEN_VIRTIO`, and config-qubes disables that. The generated .config has no `XEN_PRIVCMD_EVENTFD` line (`logs/build-config-check.log`), so the hunk cannot be tested or compiled with the Qubes config. Its `get_page()`/`put_page()` also does not fix the munmap() use-after-free, because `privcmd_close()` returns the page to the pool whatever its reference count. A correct fix would change how `privcmd_close()` handles ioreq users, which is not a minimal change. Better reported upstream.
- **Parts of the old netback hunk.** I dropped the per-pass budget with `cond_resched()`, `READ_ONCE()` and `RING_FINAL_CHECK_FOR_REQUESTS()`. None is needed to bound the producer index.
  - The budget does not bound the handler, because `xenvif_ctrl_irq_fn()` calls the action again while requests remain.
  - With `CONFIG_PREEMPT=y`, `cond_resched()` does not reschedule.
  - `READ_ONCE()` changes nothing, because the index is read once into a local and followed by `rmb()`.
  - The event re-arm ordering change cannot be proven with a deterministic test.
- **`xenvif_fatal_tx_err()` as the netback fix.** The control ring is connected before `connect()` sets up the data queues and disconnected only after `backend_disconnect()` has freed them. Kicking `queues[0]` from the control IRQ handler can therefore wake an uninitialised or freed wait queue; the harness crashes on it (`logs/netback-variant-xenvif_fatal_tx_err.patch` is a scratch-only patch that is not in the series).
- **The `series.conf` line.** The spec applies patches with `%autopatch` from `kernel.spec.in`, and `series.conf` is not used: it lists patch files that do not exist in the repo.
- **The combined `0001-xen-backends-security-hardening.patch`** with its "From: Qubes OS Security Audit <security@qubes-os.org>" header. It is replaced by five per-driver `git format-patch` files authored by faycalbaklouti, spec `Patch64`..`Patch68`, under a `# Xen drivers:` comment.
- **The old `tests/test_xen_backends_hardening.py`.** It used a fake `xenvif_carrier_off()` that set `disabled`, used text greps instead of behaviour checks, and hardcoded a lab path.

## Tests failing only on the branch

None. `origin/main` has no `tests/` directory: pytest reports "no tests ran" (`logs/origin-main-existing-tests.log`). On the final branch, `python3 -m pytest tests` reports 30 passed (`logs/final-branch-all-tests.log`).

## Patch application and build

- **Patch application.** I ran `rpmbuild -bp --nodeps` (rpm 4.18.2) with the real spec on the signature-verified `linux-7.3.5.tar` (`logs/get-sources.log`: "Good signature from Greg Kroah-Hartman"). `%autopatch -p1` expanded to `rpmuncompress <patch> | /usr/bin/patch -p1 -s --fuzz=0 --no-backup-if-mismatch -f` for all 18 `PatchN` (13 on origin/main), with 0 failures (`logs/rpmbuild-bp-final.log`, `logs/rpmbuild-bp-main.log`). `%prep` then stopped in gen-config on both trees alike, because `CONFIG_GCC_PLUGINS`/`CONFIG_GCC_PLUGIN_LATENT_ENTROPY` need gcc plugin headers the lab host does not have.
- **What was built.** I ran the remaining `%prep` config steps (`scripts/config` LOCALVERSION, BUILD_SALT and the `setup_config` options), then `make prepare scripts`. I built the five touched objects (`drivers/xen/xen-pciback/conf_space.o`, `drivers/net/xen-netback/netback.o`, `drivers/block/xen-blkback/xenbus.o`, `drivers/xen/evtchn.o`, `drivers/xen/gntalloc.o`) at the default warning level and again at W=1. I also built the `drivers/xen/`, `drivers/net/xen-netback/` and `drivers/block/xen-blkback/` directories: 31 objects, including the module objects `xen-netback.o`, `xen-blkback.o`, `xen-pciback.o`, `xen-evtchn.o` and `xen-gntalloc.o`. Every build exits 0 with 0 warnings and 0 errors, on origin/main and on the branch alike, and both trees use an identical .config.
- **Differences from a Qubes build.** I used gcc 13.3.0 (Ubuntu 24.04), not Fedora 41's gcc 14, and GCC plugins are off. config-rust is not appended, because the host has no `%fedora` and no rustc. I did not run a full vmlinux/modpost build.
- **Linter.** Qubes CI for this repo (`.gitlab-ci.yml`: r4.2/r4.3 gitlab-base, host-build, openqa) runs only builder RPM builds, install, reprotest and openQA, so it runs no linter on these files. As an extra check, `scripts/checkpatch.pl` from 7.3.5 with `--strict` reports 0 errors, 0 warnings and 0 checks on the five kernel patches (`logs/checkpatch-strict-no-signoff.log`). The default run reports only "Missing Signed-off-by" (`logs/checkpatch-default.log`). I did not add a DCO sign-off on the author's behalf; add one with `git commit -s` before any upstream submission.
- **Other checks.** All five kernel patches also apply with fuzz 0 to 6.18.63, the line dom0 runs (dry run only; not built or tested there). Mainline (GitHub torvalds/linux, checked 2026-11-30) has no commit that fixes these five issues.

## git am proof

`GIT_MASTER=1 git -C <fresh worktree at origin/main 74975ed> am qubes-linux-kernel.patch` applied all 9 mails (`logs/git-am.log`):

```
# git am exit status: 0
# tree after am vs fix/security-hardening: 0 differing lines (0 = identical)
```

git am printed whitespace warnings for context lines inside the embedded `.patch` files; this is normal for unified-diff files.

## Final commits

`git log --format='%h %an <%ae> %s' origin/main..fix/security-hardening` (committer is also faycalbaklouti; every message ends with exactly one "Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>"):

```
61ae59d faycalbaklouti <faycalbaklouti@users.noreply.github.com> Fix the xen/gntalloc add_grefs() error path
a6a9fcf faycalbaklouti <faycalbaklouti@users.noreply.github.com> Honour the evtchn domain restriction in IOCTL_EVTCHN_BIND_STATIC
68ffa1e faycalbaklouti <faycalbaklouti@users.noreply.github.com> Mark xen-blkback rings active only once they are set up
37c9f37 faycalbaklouti <faycalbaklouti@users.noreply.github.com> Disable the xen-netback vif on an impossible control ring index
f55918d faycalbaklouti <faycalbaklouti@users.noreply.github.com> Check xen-pciback config space offsets against the device's size
2829394 faycalbaklouti <faycalbaklouti@users.noreply.github.com> kernel-updater: return None when no release matches
73c3d1c faycalbaklouti <faycalbaklouti@users.noreply.github.com> kernel-updater: match a stable-X.Y branch only against X.Y releases
9cc6ad1 faycalbaklouti <faycalbaklouti@users.noreply.github.com> kernel-updater: time out the kernel.org releases request
2b45fb4 faycalbaklouti <faycalbaklouti@users.noreply.github.com> xen-pciback-pm-suspend.patch: skip devices without driver data
```

## Notes

- The old series is kept on `backup/fix-security-hardening-39ce628`; it is needed to reproduce `logs/old-series-39ce628-with-final-tests.log`.
- Tracker documents that name `0001-xen-backends-security-hardening.patch` need updating. I did not touch the tracker.
- Follow-up (not demonstrated, source reading only): a frontend that keeps refilling the control ring within bounds can still keep the control IRQ thread busy. This series does not change that.
- Scratch worktrees and build trees under `scratch/` were removed after the runs. `logs/scripts/` holds the scripts that produced every log.

## Rebased onto QubesOS upstream (second-pass gate review)

The lab repository's `origin` was a fork 4 commits behind QubesOS main. The branch was rebased onto QubesOS upstream `3510738` (which updates to kernel 7.3.6) and re-tested on the signature-verified linux-7.3.6 source. Logs: `logs/upstream-rebase/`.

```
origin (fork) main: 74975ed; QubesOS upstream main: 3510738; commits upstream has that the fork lacks: 4
  3510738 Merge remote-tracking branch 'origin/pr/1417'
  fbc2642 Fix reinstalling kernel-qubes-vm
  35c4bb4 Run kernel-install remove in %postun
  157df89 Update to kernel-7.3.6
rebase onto upstream/main: exit=0
branch now: 331d012 59447fa 7d5ea9a 66e9624 26eeb76 1e0521d 6b89c85 fc57dac 3377869 ; trailers 9/9
kernel version in upstream: 7.3.6
downloaded linux-7.3.6.tar.xz: exit=0 size=162613036
signature check: Good signature from "Greg Kroah-Hartman <gregkh@linuxfoundation.org>"
[up] tests/ on linux-7.3.6: 11 failed, 14 passed in 10.58s
[fx] tests/ on linux-7.3.6: 30 passed in 10.52s
failing only on the branch: 0; fixed by the branch: 11
git am on fresh upstream/main 3510738: exit=0; tree equal: yes
patch: commits=9 bad=0
```

IMPROVE_COMPLETE
