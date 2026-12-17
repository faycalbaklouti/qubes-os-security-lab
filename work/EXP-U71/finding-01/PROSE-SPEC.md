# PROSE-SPEC for EXP-U71-F01 (for Claude writer lane)

Target route (per 17 Dec user decision): `security@xenproject.org` alone (no Cc), stating near the top that there is no embargo and that the finding, proof, and tracker are public, with the public proof URL. No attached or inline patch (per 15 Dec Xen DCO steer).

## Verified facts to include

- **Summary (lead, no code names in sentence 1):** Under FRED on Intel CPUs, a 64-bit PV guest that executes `SYSENTER` returns from Xen to Ring 3 with hardware interrupts (`RFLAGS.IF`) disabled.
- **Four security grounds (opening paragraph):** Any unprivileged 64-bit PV guest (even a Ring-3 user process inside a PV guest or dom0) can execute `SYSENTER`; on a release hypervisor, a PV guest handler that loops with `RFLAGS.IF == 0` permanently masks timer, scheduler, and cross-CPU TLB shootdown IPIs on that physical CPU, hanging the host; on a debug hypervisor, the first emulated privileged instruction in that handler triggers `ASSERT(regs->eflags & X86_EFLAGS_IF)` in `pv_emulate_privileged_op()` and panics the host. Precondition: Intel FRED CPU (`fred=1`, currently tech preview and not security supported in Xen 4.22; AMD CPUs raise `#UD` on `SYSENTER` in Long Mode). Shown on emulated FRED (`Bochs`, `wildcat_lake`) across stock `RELEASE-4.22.0` (release and debug) and `staging` `bc0508cfb9`.
- **Root cause (in words + exact pointers):** `entry_from_pv()` in `xen/arch/x86/traps.c` (`case X86_ET_OTHER` / `case 2: /* SYSENTER */`, introduced in `76193ef47d91`) clears `X86_EFLAGS_IF` in `regs->eflags`, unlike IDT `sysenter_entry` (`entry.S:399`) which restores `X86_EFLAGS_IF`. Neither `create_bounce_frame()` nor `eretu_exit_to_guest` (which `restore_all_guest` jumps to before IDT's `orb $X86_EFLAGS_IF`) re-sets `IF`, and `ERETU` accepts `RFLAGS.IF == 0`.
- **What the fix has to do (in words, no diff):** Do not clear `X86_EFLAGS_IF` in `entry_from_pv()` `case 2` (clear only `X86_EFLAGS_VM`).
- **Affected versions:** Xen 4.21.1+, 4.22.0, 4.22.1, `stable-4.22` (`59e7e39179`), `staging` (`bc0508cfb9`). Workaround: `fred=0`.
- **Untested scope:** Not run on physical Intel FRED hardware (Panther Lake / Diamond Rapids); tested on Bochs `wildcat_lake` emulated FRED.
- **Disclosure & models:** Fill from `EXP-U71` (Gemini 4 Neon finder/Bochs baseline), `EXP-U71-ver` (Claude Opus 5.5 verifier/three-arm runs), and writer/council models.
