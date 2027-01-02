VERDICT: PASS

I found no blocking code or shape issue in the three Xen trees. The grant path can wait for the selected CPUs without holding a rangeset lock. The running and lazy vCPU paths both pick up the new flag.

Independent reviewer: `openai/gpt-6.3-astra`. Scope: the supplied patch and local evidence, not submission approval.

| Worktree | Commit | Tree |
|---|---|---|
| `wt-staging-fix` | `345a7661f43bff34a9a4f2d53799ea797ea57217` | `3d35898dfcc8adf61b551628cf44ba6d35db3fef` |
| `wt-4.19.6-fix` | `5dc75078e6a0bfc0a4c5df24827812bea61f3c22` | `8249bab81ef291ba323d6fa9d9f86037f7e803d6` |
| `wt-4.22.1-fix` | `160183381579c7433d7be768a2113c8c0b5a363b` | `49f5df861279f349865a0a481f629e3ff6a8c8dc` |

All three worktrees were clean. Their parents match the recorded base refs. The diffs and mail exports match Git byte for byte. The top-level patch is for 4.19.6. No commit or patch has a `Signed-off-by:` trailer.

## Locking and state

Line references here are to staging, under `xen/`.

- `common/domctl.c:288-315,406-435`: the domctl holds the target's `caps_lock` for writing and a distinct caller's for reading, in domain-ID order. A self-grant takes one write lock. These ordinary rwlocks disable preemption, not IRQs. The range check releases its read lock before the hook. Insertion takes its write lock afterwards (`common/rangeset.c:115-181,253-270`).
- `common/smp.c:36-106`: this is a synchronous spin wait, not wait-free. The actual assertions require IRQs enabled and a subset of online CPUs. Calling with IRQs disabled or waiting for a callback that needs a held lock would be unsafe. I found neither here. The receiver doesn't acquire the caps locks or re-enter `call_lock`. VMX reload uses the local load path, not the remote VMCS clear. A selected local CPU runs the callback inline (`arch/x86/smp.c:314-323`). With `wait=1`, acknowledgement follows the callback.
- `arch/x86/spec_ctrl.c:1910-1939`: the domain flag is set once under the target lock, before the barrier and mask snapshot. A CPU entering the domain publishes its dirty bit with a locked operation before reading the flag. A same-domain switch retains that bit. The callback ignores unrelated state, ORs `SCF_verw` into a running CPU's `scf`, or flushes lazy state through `sync_local_execstate()`.
- `arch/x86/domain.c:2152-2331`: the flush switches to idle without rewriting the idle loop's flag byte. Resuming the guest then requires a full switch. The full switch merges the same domain mask before enabling IRQs, preserving shadow and IST bits. PV segment restore, CPU levelling and IBPB remain after IRQ enable. I found no PV, HVM or idle regression in the source. The supplied GCC objects for all three trees and Clang objects for staging and 4.19.6 show the store before `sti`.

Two corrections to `FIX_REPORT.md`: at line 290, IRQs must be enabled for delivery, but the callback runs with IRQs masked. At line 258, the intervening C helpers don't need the outgoing flags, but interrupt and IST entry can read `scf` (`arch/x86/include/asm/spec_ctrl_asm.h:311-342,367-450`).

Permission denial and revoke skip the hook. A later `-ENOMEM` from range insertion can leave VERW enabled without granting the range. This conservative extra work is distinct from the tested `-EPERM` case.

## Shape and builds

Shape: **ship**. Staging `style-check --kind commit-msg` returned 0 failures and 0 warnings. `--kind shape` against `HEAD^` returned 0 failures and one size warning (+54/-5). The 54 additions include 17 comment lines, nine blanks and three moved code lines. A flag-only change misses loaded vCPUs. The existing flush helper alone skips running vCPUs. Keep both callback branches, the explicit ordering barrier, the moved merge and the architecture split. No unrelated hunk to remove.

All 33 supplied build logs end in `exit=0`. Both Qubes builds have the same three linker orphan warnings. The ARM64, RISC-V and PPC64 builds use the generic no-op, with no unused warnings or external hook reference. Both stable trees have ARM64 evidence; RISC-V and PPC64 builds cover staging and master.

I ran syntax-only checks with `-Wall -Werror`. GCC 13.3 passed all nine x86 units, including `-Wmissing-prototypes` on `spec_ctrl.c`, and ARM64 `domctl.c` on all three trees. Clang 18 passed staging PPC64. Its RISC-V check failed identically on staging and its parent at `arch/riscv/include/asm/time.h:30` (`-Wignored-attributes`). The supplied RISC-V GCC build passed.

## Boot evidence

`out/logs/RT-INDEX.txt` lists 34 MMIO runs, seven on the final fix. `rt/example-boot.log` is a separate Hello World boot. I matched the seven final serial build IDs to the EFI images and debugger ELFs. The 4.19.6 test sources differ from the respective base and final trees only by the forced option under TCG.

XTF `SUCCESS` alone doesn't test the flags. I checked the serial return codes and all 48 final GDB probes. In `out/logs/`:

| Evidence | Observation |
|---|---|
| `rt-v3-fix-on.gdb.log:4-9` | First grant changed `0x40` to `0x48`. Revoke retained the bit. Revoke-only and refused grants left it clear. Stock and option-off controls stayed clear. |
| `rt-v3-smp-fix.gdb.log:4-5` | Both CPUs changed from `0x4` to `0xc` with vCPU1 running. The flag-only control left both at `0x4`. |
| `rt-v3-smp2-fix.gdb.log:5-8` | CPU1 went from dirty to clean while idle. Its flag byte stayed `0x4` until resume, then became `0xc`. The debug run was already clean before the grant. |

I did not rebuild or reboot Xen. These are PV dom0 flag observations under QEMU/TCG, not proof of VERW execution or hardware effectiveness. No live PCI stubdomain, HVM, Viridian, AMD/SVM, concurrency stress or performance result is established here.

`FIX_REPORT.md:464` recommends mailing the patch. `/srv/lanes/AGENTS.md` section 7 says “Xen: bug reports, not patches.” Keep the draft unsent. Nothing was posted or mailed.
