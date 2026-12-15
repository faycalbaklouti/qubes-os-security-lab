# Lane GX-privcmd: Live Xen PVH Verification and RFC Patch Drafts

Base tested: `torvalds/linux` `c7e6e95444f8ce006354c276220cbcf1948d086a`.
Proof published at tracker commit `2d333738d40a0848d1321829b8b495afc2b47cb9`:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2d333738d40a0848d1321829b8b495afc2b47cb9/proofs/linux__xen-privcmd__e2e-2026-12-12/README.md

## Verdict

Both `privcmd` fixes (`11331e` and `s3/0003`) are **READY** as standalone `[RFC PATCH]` mails **without `security@` in `Cc:`**. In both cases Xen rejects foreign-domain hypercalls from an unprivileged guest (`-ESRCH`), Qubes `dom0` and device-model stubdomains are PV (where `privcmd_close()` returns immediately without allocating or freeing a `pages[]` array), and the effect is strictly confined to crashing or corrupting the calling PVH guest's own kernel.

*(Context note for reviewer: upstream Xen previously assigned XSA-482 and XSA-487 for guest-local Secure Boot / kernel-lockdown or deprivileged-DM `privcmd` bugs in non-PV domains; per the lane claim bar in Step 3, `security@` is omitted because no effect beyond the calling qube exists.)*

Rebasing `11331e` onto `c7e6e95444f8` also fixed a silent mainline breakage in the older 6.18 patch: mainline commit `4d3d4ee612e2` ("xen: Drop CONFIG_XEN_AUTO_XLATE") removed `CONFIG_XEN_AUTO_XLATE`, which would have caused `IS_ENABLED(CONFIG_XEN_AUTO_XLATE)` in the rollback path to evaluate to `0` if not updated to `!xen_pv_domain()`. For `s3/0003`, the unrelated PV-only 1-line `privcmd_ioctl_mmap()` check was omitted so the patch addresses one logical bug (same-size whole-VMA `mremap()` bypassing `24daca4fc07f`) and every hunk is exercised in PVH.

## Live PVH Before/After Results (Qubes OS 4.3.2 bare metal, Xen 4.19.6, KSM off, `slub_debug=FZPU`)

- `11331e` (`privcmd_ioctl_mmap_resource()`):
  - Stock `7.4.0-rc6-gxprivstock`:
    - Offset `addr = vma + 4K` and `num = 1` on a 16-page `privcmd` VMA both reach Xen (`rc=-1, errno=3 ESRCH`), and `munmap()` triggers `Oops: general protection fault, probably for non-canonical address 0xccccccccccccccdc` at `RIP: 0010:xen_free_unpopulated_pages+0x47/0x80` (`RDX: cccccccccccccccc`, SLUB redzone past the 1-entry `pages[]` array) via `privcmd_close+0x6d/0x80`.
    - Calling `IOCTL_PRIVCMD_MMAP_RESOURCE` (`num = 16`) twice on a 16-page VMA after `ESRCH` hits `kernel BUG at drivers/xen/privcmd.c:462!` at `RIP: 0010:alloc_empty_pages+0xbe/0xf0`.
  - Patched `7.4.0-rc6-gxprivpatched`:
    - Offset `addr` and `num = 1` on a 16-page VMA both return `-1` (`errno=22 EINVAL`), `munmap()` returns `0`.
    - Two `num = 16` calls on a 16-page VMA both return `-1` (`errno=3 ESRCH`), `munmap()` returns `0`, zero kernel warnings/Oopses.

- `s3/0003` (`privcmd` whole-VMA `mremap()`):
  - Stock `7.4.0-rc6-gxprivstock`:
    - `mremap(src, 8192, 8192, MREMAP_MAYMOVE | MREMAP_FIXED, dst)` on a populated 2-page `privcmd` VMA succeeds (`moved=0x79cfa8dc2000`), freeing `pages[]` when closing the source VMA; `munmap(moved, 8192)` then triggers `Oops: general protection fault, probably for non-canonical address 0x6b6b6b6b6b6b6b7b` at `RIP: 0010:xen_free_unpopulated_pages+0x47/0x80` (`RDX: 6b6b6b6b6b6b6b6b`, SLUB `POISON_FREE`) via `privcmd_close+0x6d/0x80`.
  - Patched `7.4.0-rc6-gxprivpatched`:
    - `mremap()` returns `MAP_FAILED` (`errno=22 EINVAL`), `munmap(src, 8192)` returns `0`, zero kernel warnings/Oopses.

- Regression on patched PVH qube: clean PVH boot (`0` `BUG`/`WARNING`/`Oops`), `qrexec` user/root round-trip ok, and `qubes-guid` mapped an `xfce4-terminal` window (`0x04e00192`, `_QUBES_VMNAME = "e2e-gxpriv-vm"`) onto `dom0` `:0`. All throwaway qubes and custom VM kernel directories were removed on both bare-metal hosts.

## Drafts

- `11331e`: `/srv/qubes-lab/runs/completion-20261212/GX-privcmd/kits/xen-privcmd-mmap-resource/0001-xen-privcmd-validate-VMA-geometry-and-roll-back-page.patch` (`recipients.txt`, `checkpatch.log`, `git-am.log` alongside)
- `s3/0003`: `/srv/qubes-lab/runs/completion-20261212/GX-privcmd/kits/xen-privcmd-mremap/0001-xen-privcmd-forbid-relocating-privcmd-VMAs-with-mrem.patch` (`recipients.txt`, `checkpatch.log`, `git-am.log` alongside)
