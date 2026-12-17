# Lane notes: EXP-U71-N02 and EXP-U71-D01 (internal, no tracker page needed)

## N02: FRED bounce frames carry the event metadata in the SS slot; `fatal_trap()` and CR2

Confirmed by source at staging bc0508cfb96d. `create_bounce_frame()` copies the whole 64-bit SS slot of the frame to the
guest stack (`xen/arch/x86/x86_64/entry.S` 581-584: `movq UREGS_ss+8(%rsp),%rax` then `STORE_GUEST_STACK(rax,6)`).
Under FRED the upper 48 bits of that slot hold the event metadata, and `entry_from_pv()` rewrites `ssx` only in the
SYSCALL, SYSENTER and INT-n paths (`traps.c` 2386 and 2430), not for hardware exceptions. So a PV guest's exception frame
shows its own event's type, vector and similar bits above the selector. The finder observed it live
(`EXP-U71/finding-01/poc/bochs-runs/*-fred1/serial.log`: `frame_ss=0x020300060000e02b` on a user #UD, `0xe02b` with
`fred=0`); I didn't re-run that. The data is the guest's own event, not another domain's, and `do_iret()` uses only the
low 16 bits, so this is an ABI inconsistency without security impact. `bug:low`, no upstream item.

The `fatal_trap()` part (`traps.c` 1119-1120 walks `read_cr2()` for a fatal #PF) matters only for the panic message, and
whether it is wrong depends on whether FRED event delivery still writes CR2. Not checked. Non-security either way.

## D01: dev-qubes domid patch and the domctl_lock leak

Duplicate. Our open PR [QubesOS/qubes-vmm-xen#226](https://github.com/QubesOS/qubes-vmm-xen/pull/226) ("Fix domctl lock
leak in sequential domid patch [bug:low]", base `release4.3`, author faycalbaklouti) and the tracker record
`N1-xen-fresh/dev-qubes-review.md` cover the same leak in patch 1011 / dev-qubes `0bc9cd4722`. Nothing queued; if the
dev-qubes branch is rebased, #226's fix needs to land there too, which #226's review covers.
