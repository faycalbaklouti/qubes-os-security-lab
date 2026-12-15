# Lane H2: public bug-fix kits for Xen, GRUB and the Windows PV drivers

Six kits are ready, none has been sent. One of them fixes a real bug that hits ordinary HVM guests (MTRR save). The other five are small fixes, labelled low priority. Five tracker patches look like they could be reached from a guest. They stay out of public kits until security@xenproject.org has triaged them, as xen.git `AGENTS.md` §1/§5 requires. Most of the remaining boot/dom0 hardening was dropped or is on hold. Every Windows PV driver hunk that fixes a real bug has already been posted or merged by the maintainers.

Bases: xen.git `staging` fd1959f8f6f5 (fetched today, nothing newer). GRUB master 3f18b9a4954a on gitlab.freedesktop.org (Savannah has been frozen since March 2026). xenbus 2c88bee, xeniface e2ae4b0, xenvif c042e3b.

## Kits (`kits/<name>/`: format-patch output, `recipients.txt`, cover letter where >1 patch)

| Kit | Verdict | What breaks, for whom | Evidence |
|---|---|---|---|
| `xen-hvm-mtrr-save` (1 patch) | SEND | After save/restore or migration, an HVM guest's variable MTRRs 1..n turn into copies of range 0. `XEN_DOMCTL_gethvmcontext` returns the same wrong record. Bug present since Xen 4.12 (`343eb57023c7`). | Built x86_64 debug+release. Live, read-only: on the lab's Xen 4.19.6-7, `xen-hvmctx` for sys-net/sys-usb shows var 0..7 all equal to `0xf0000000/0xfffff8000800`, each with the valid bit set (`logs/live-mtrr.log`). The fixed Xen was not booted. |
| `xen-vtd-fault-regs-rmrr` (2 patches) | SEND_LOW | 1: `clear_fault_bits()` clears only the first fault recording register (`80589800ae62`). 2: `for_each_rmrr_device()` reads one element past the scope array (`7d621b2b1205`). Boot/resume only. | Built (each patch alone and stacked) |
| `xen-hypfs-path-buffer` (1) | SEND_LOW | Concurrent dom0 `XEN_HYPFS_OP_read` calls share a static path buffer under a read lock (`5b5ccafb0c42`). | Built; race not reproduced |
| `xen-libxl-qmp-early-reply` (1) | SEND_LOW | A device model that replies before libxl has sent the command aborts libxl via `assert(!ev->tx_buf)`, or completes the caller's command with stale data (`a40e753fa1fe`). Public defence-in-depth bug under AGENTS.md 5.1. | Harness on staging libxl (ASan/UBSan): before, SIGABRT and a forged reply accepted; after, 3/3 pass, including a normal exchange (`logs/qmp-harness.out`) |
| `xen-vchan-socket-proxy-eagain` (1) | SEND_LOW | `read()` returning EAGAIN subtracts 1 from `insiz`, which leads to a negative-size `memmove()` (`14fe3ace50c3`). | Harness with the real staging file, EAGAIN injected: ASan error before, pass after (`logs/vchan-harness.out`) |
| `grub-xen-cmdline-alloc-checks` (1) | SEND_LOW | When an allocation fails while the Xen PV/PVH GRUB parses its command line, GRUB writes through NULL (`587db89af`). | Harness with the real `cmdline.c`, each of 33 allocations failed in turn: 16 crashes before, 0 after (`logs/grub-harness.out`). GRUB not built. |

All Xen builds are x86_64 defconfig with `CONFIG_DEBUG=y` and `=n`, gcc 13.3, zero warnings (`logs/build-*`). arm64 was not built because no cross toolchain was available; this matters only for the common-code hypfs patch. Each Xen kit passes `git am` on a clean staging tree. Every patch carries the no-Signed-off-by RFC note and the AI-assistant note below `---`. The tracker patches were trimmed where hunks were dead or redundant (details in `verdicts.json`).

The GRUB route has changed. Since March 2026, GRUB takes code only as merge requests on gitlab.freedesktop.org, and its CI rejects commits without a Signed-off-by. The mailing list is now for questions only. The kit therefore carries `ISSUE.md`, an issue asking a maintainer to carry the patch, in place of a mail. The earlier Multiboot RFC (`<179704986062.2642324.8451939378434902331@proton.me>`) is not in the lists.gnu.org grub-devel December archive. That index was last modified on 10 Dec 10:35 −0500. The RFC went to a list that no longer takes patches, though maintainers still answer there.

## Held for security@ triage (not kitted, already public in the tracker)

These are `s1/0001` (AMD-Vi MSI IRTE allocated with bdf instead of req_id), `s1/0002` (INVEPT skipped when VPID is off), the fault-index half of `s1/0003`, `p1/0002` (unthrottled guest-triggerable printk) and `p1/0004` (`vpic[]` indexed with a GSI). Each can plausibly be reached from a guest or a passed-through device. I did not establish impact for any of them. Reasons and Fixes tags are in `verdicts.json`.

## Other holds and drops

Holds:
- `s1/0007` needs an x86_emulator test case before it is worth sending.
- The boot-decompressor patches (`p1/0006`–`0009`, `0019`) are best sent as a Linux-sync series. Linux already has `b822ad8d702d`, `d4dba3b9c03a`, and `69919be2b93e`. By reading, Xen also has the off-by-one that `69919be2b93e` fixes, which makes Xen reject lbzip2 full blocks.

Dropped: `s1/0005`, `0008`, `0009`, `0011`, `0013`, `0014`, `0015` and `p1/0011`. They cover dom0-trusted input, dead code, or hardware cases that cannot happen.

Fixed upstream: the tools half of `s1/0010` (system liblz4 since `38492dc098`).

## Windows PV drivers

Nothing to send.
- **qwt-09 and the xeniface patch:** every real fix is merged as Césaire Mounah's series (`9a029c7`..`e2ae4b0`, 11 Dec). The remaining unique hunks fix nothing reachable.
- **xenbus:** 1/2 is upstream `b1ca5ca`. 2/2 is covered by Rafał Wojdyła's v3 1/2 (msg00036).
- **xenvif:** covered by Tu Dinh's v2 01/02/03/07 of 26 (posted 11 Dec, not merged yet).

## Process notes

- At about 07:58 UTC I ran `pkill -f build.sh` on AWS to stop my own mis-flagged build. It matches any process whose command line contains `build.sh`, so another lane's script could have been killed. Nothing was running under that name a minute later.
- `git config user.*` in my worktree briefly wrote `faycalbaklouti` into the shared config `/srv/qubes-lab/runs/expansion-20261209/xen-upstream-opus/xen/.git/config` (the H lane repo's main checkout). I removed it again. My commits in that window show that committer name.
- My branches `h2-staging` and `h2/*`, plus the worktrees `H2-public-fixes/xen` and `xen-tools`, live in that repository.
- Disk use in the lane dir is about 1 GB.
