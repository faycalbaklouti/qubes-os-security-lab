# XEN-WAVE-TRIAGE-B1-20261221: triage of the first ten confirmed leads

None of the ten leads is a security issue, under either the Qubes threat model or Xen's own rule, and all ten are `bug:low`. I agree with every verifier on the defect and its effect. An independent review then found two errors in my reach. X44-0053-01's trigger doesn't reach Intel hosts booted with `apicv=0`. X44-0216-03 can be started by an HVM qube's kernel, not only by a compromised stub domain. Both rows are corrected, and no route or tag changed ("Review answers" at the end). Two leads are duplicates of items we already have. Two pairs share a root cause and are merged. The two leads that let a qube flood the hypervisor log get one Minor qubes-issue, filed only after a lab run. Everything else becomes a tracker note.

| Lead | Decision | Kind | Route |
|---|---|---|---|
| X44-0021-02 + V-003-01 | agree, merged | bug:low | tracker-note |
| X44-0053-01 | agree | bug:low | tracker-note + qubes-issue (with X44-0130-02, after the lab) |
| X44-0130-02 | agree, duplicate of tracker patch `p1-xen-419/0002` (advisory 45) | bug:low | qubes-issue, merged into the X44-0053-01 issue |
| X44-0216-03 | agree | bug:low | tracker-note |
| X44-0202-01 | agree | bug:low | tracker-note |
| X44-0159-01 | agree, duplicate of V-001B-01 | bug:low | follows V-001B-01 |
| X44-0133-01 + X44-0159-02 | agree, merged | bug:low | tracker-note |
| X44-0212-05 | agree | bug:low | tracker-note |

Fact sheet: `FACTS-X44-0053-01.md` (the combined log-flood issue). No lead goes to security@xenproject.org, and none is in a Qubes patch.

## How I checked

- Code: the r44 tree (Xen 4.22.0 plus qubes-vmm-xen `main` `9b0525df4bcc`) and the r43 tree (Xen 4.19.6 plus `release4.3` `60777e871b5a`, rel 9) under `/srv/lanes/xenwave/trees/` on aws2. I read every cited line and the callers and callees the verdicts depend on.
- Upstream: my own blobless clone of `https://xenbits.xen.org/git-http/xen.git` in the lane scratch folder, with `staging` `4d908c5ec8` (18 Dec), `stable-4.22` `59e7e39179` (15 Dec), `stable-4.19` `f671f965a5` (15 Dec) and the tags `RELEASE-4.22.0` (`d45d5687f1`) and `RELEASE-4.19.6` (`54ee7c511a`). For each function a lead depends on, I extracted the body on all seven trees and compared it with r44 (table below). `git log -L` prints nothing in a blobless bare clone, so I compared the bodies directly.
- Qubes patches: `meta/r44/patches.tsv` and `meta/r43/patches.tsv`. In every function the leads depend on, the r44 body equals upstream 4.22.0, so none of the defects is in a Qubes patch. Qubes patch 1004 matters for two leads because it turns on `xenconsoled` logging with timestamps.
- Duplicates: `xsa-history.tsv`; the tracker (`advisories/`, `proofs/`, `docs/`, `patches/`, `work/`) at `5d6126390bf4` (21 Dec, on `origin/main`); `ops/completion-2026-12-12/ACTIONS.md`; `docs/submissions.md`; `XEN-RECHECK-20261221/RECHECK.md` and its `REVIEW.md`; the JUDGE-QUEUE `items`, `claimed`, `done` and `held` dirs; xen-devel patch subjects on Patchwork; QubesOS/qubes-issues, open and closed. The search log is at the end.
- Xen's own security rule: section 5 of `AGENTS.md` in xen.git `staging` (added 4 Dec 2026, `16f1eff127`). It names who must be able to trigger a defect (5.1 step 1), whether the feature is security supported (step 2) and which effects count (step 3). It also lists "messages a guest can cause without rate limiting, when they are printed in a context that stalls the host" among the patterns that have led to advisories (5.2).

### Function bodies compared with r44

All functions below are identical to r44 on every tree unless the column says otherwise.

| Function (file) | Upstream 4.22.0 | stable-4.22 | staging | r43 / 4.19.6 / stable-4.19 |
|---|---|---|---|---|
| `sched_unit_move_locked`, `vcpu_urgent_count_update`, `sched_unit_migrate_finish` (sched/core.c) | same | same | same | same |
| `migrate`, `csched2_unit_migrate`, `csched2_res_pick`, `balance_load`, `unit_is_migrateable` (sched/credit2.c), `sched_set_res` (sched/private.h) | same | same | same | same |
| `vlapic_ipi` (hvm/vlapic.c) | same | same | same | differs only in the vector-validity check of the LOWEST and FIXED modes |
| `vlapic_mmio_write`, `vlapic_init_sipi_action` (hvm/vlapic.c), `hvm_process_io_intercept` (hvm/intercept.c) | same | same | same | same |
| `hvmemul_rep_stos`, `hvmemul_rep_movs` (hvm/emulate.c) | same | same | same | differ only in the buffer allocator (`xmalloc_bytes` against `xvmalloc_array`) |
| `hvmemul_do_io` (hvm/emulate.c) | same | differs | differs | differs | 
| `do_domain_soft_reset`, `do_domain_create`, `domcreate_complete` (libxl_create.c), `libxl__save_emulator_xenstore_data` (libxl_dom_save.c) | same | same | same | same |
| `printk_prefix_check`, `vprintk_common`, `guest_printk` (char/console.c), `hvm_print_line` (hvm/hvm.c) | same | same | `vprintk_common` differs | differ |
| `iommu_do_domctl`, `iommu_get_reserved_device_memory` (passthrough/iommu.c), `get_reserved_device_memory` (memory.c and compat/memory.c) | same | same | same | `iommu_do_domctl` differs |
| `write_with_timestamp`, `buffer_append`, `create_console_log` (console/daemon/io.c) | same | same | same | same |
| `compat_memory_op` (compat/memory.c) | same | differs | differs | differs |

I read each difference. None touches a lead:
- `hvmemul_do_io` on staging and stable-4.22 adds `X86EMUL_RETRY` handling and an `s->enabled` check. The rep-count limit at the page boundary (emulate.c:283-293) is unchanged.
- `vprintk_common` on staging only switches to `rspin_lock_irqsave()`.
- r43's `printk_prefix_check` differs by whitespace, and its `hvm_print_line` uses `cd->pbuf` instead of `cons->buf`, with the same `XENLOG_G_DEBUG "%s\n"` format.
- `iommu_do_domctl` in r43 differs in an `#ifdef` name.
- `compat_memory_op` on staging and the stable branches changes the `XENMEM_increase_reservation` path. The exchange message is still there at line 202.

## X44-0021-02 and V-003-01: a polling vCPU's urgent count lands on the wrong CPU

**Verdict: agree with XV-003 on both, merged into one note.** The code does what the verdicts say:
- `sched_unit_move_locked()` moves one count of `per_cpu(sched_urgent_count)` from `unit->res->master_cpu` to `new_cpu` (sched/core.c:1054-1061), then calls the migrate hook (1067).
- On a move across credit2 runqueues, `csched2_unit_migrate()` calls `migrate()` (credit2.c:2905-2906). For a unit that isn't running, `migrate()` places it on `cpumask_cycle(trqd->pick_bias, ...)` (2664-2666). `csched2_res_pick()` has just stored `new_cpu` in `pick_bias` (2419-2422), so the unit lands on the next CPU whenever the target runqueue has two or more CPUs in its affinity.
- V-003-01: `balance_load()` walks every unit on the runqueue (2834-2860), blocked ones included. `csched2_unit_sleep()` only removes a unit from the run queue, never from `rqd->svc` (2226-2245). `migrate()` then moves a blocked polling vCPU with `sched_set_res()` and never moves its count.
- The count is read only by `sched_has_urgent_vcpu()` (sched.h:1110-1113), which limits the CPU to C1 when non-zero, negative values included (acpi/cpu_idle.c:704, cpu/mwait-idle.c:1053). It is reset only when the CPU is brought up again (sched/core.c:2828).

**New?** Yes. No XSA touches credit2.c, and the core.c XSAs are unrelated. All eleven functions are unchanged on staging and both stable branches. The only xen-devel patch on this counter is "xen/sched: refactor urgent count update" (Patchwork 14848340, 25 Sep 2026, state new). It is a no-functional-change cleanup of `vcpu_urgent_count_update()` and leaves the migration paths alone. The tracker has the counter only in this wave's own `work/` records, and qubes-issues has nothing.

**Where.** r44 and r43, upstream code.

**Security grounds.**
- Who: any guest kernel that polls with `SCHEDOP_poll`, as Linux PV spinlocks do. It controls only when its vCPU polls; the scheduler chooses the moves.
- Boundary: none. No data crosses a domain, and no memory is corrupted.
- Precondition: two or more credit2 runqueues, which means 17 or more online CPUs on one socket, or two sockets. `min_rqs = ((num_online_cpus() - 1) / 16) + 1` at credit2.c:954 sets this. With Qubes' `smt=off` most laptops have one runqueue; some desktops and workstations have two or more.
- Effect: two CPUs per event stay limited to C1 when idle, until they go offline and online again. That costs power and wake latency, with no crash.

**Kind and priority:** `bug:low`. It is an availability-only nuisance on less common hardware.

**Xen's policy: no.** Step 3 of `AGENTS.md` 5.1 lists no such effect. A guest that polls already holds its own CPU at C1 by design.

**Lab: not needed** for a tracker note. A qubes-issue would need "verified" impact, which means a bare-metal host with two credit2 runqueues showing C1-only residency in `xenpm get-cpuidle-states` on CPUs that host no polling vCPU. Nested VMs expose no deep C-states, and perf2bm, perf3bm and amd1bm have 6, 6 and 8 CPUs (`xl info`, read only), so each has one runqueue.

**Route: tracker-note.** No qubes-issue, because the impact can't be verified on any host we have.

Tracker note content: what breaks (above); the fix direction in words: move the count with the vCPU wherever `v->processor` changes (`sched_set_res()` paths in credit2 `migrate()` and `sched_move_domain()`), and charge each vCPU of a multi-vCPU unit to its own CPU. V-003-02 (cpupool moves, dom0 only) is the same drift.

## X44-0053-01: a sub-dword string write to the ICR makes Xen WARN with a full register dump

**Verdict: agree with XV-006.** Checked in r44:
- `hvmemul_rep_stos()` sends a string store to a `p2m_mmio_dm` page as one multi-element request (emulate.c:2234-2237).
- `hvmemul_do_io()` limits the count only at the page boundary (283-293).
- `hvm_process_io_intercept()` calls the handler once per element (intercept.c:156-194).
- `vlapic_mmio_write()` accepts 1- and 2-byte writes inside a register, read-modify-writes the ICR (vlapic.c:938-960) and stores the new value (853) after calling `vlapic_ipi()` (852).
- The first element with the INIT or STARTUP delivery mode pauses the sender, sets `init_sipi.icr` and schedules a normal tasklet (514-517). It initialises at 1710 with `tasklet_init()`, so it runs only in the idle vCPU after this exit.
- The second element of the same batch therefore reaches `WARN()` at 511.
- In release builds a WARN prints `Xen WARN at ...` and `show_execution_state()` (common/bug.c:68-72) under the console lock (traps.c:905-908). These lines have no log level, so they take `XENLOG_DEFAULT` 2, and the release-build lower threshold 3 (console.c:151-167, 907-909) prints them always, without the rate limit.
- On Intel CPUs with VMX APIC-access virtualisation, Xen maps the page as `p2m_mmio_direct` for every domain with a virtual LAPIC (vmx/vmx.c:3551, 605-620), which `hvmemul_rep_stos()` and `hvmemul_rep_movs()` refuse to batch (2231-2232, 2019-2021). `apicv=0` leaves that feature on (vmx/vmcs.c:326, 353-357), and a guest can't move its xAPIC window elsewhere (vlapic.c:1157-1164). So the reach is every AMD host (Xen has no AVIC), and on Intel only CPUs without APIC-access virtualisation, whatever `apicv=` says.

**New?** Yes. None of XSA-45, 108 and 462 on vlapic.c covers it, and the code is unchanged on staging and the stable branches. No Patchwork subject names it, and the 2026 vLAPIC patches are about other paths. The tracker has it only in this wave's records. qubes-issues has no `vlapic` match, and the one "Xen WARN at" report, #7751, is about `msi.c:433`.

**Where.** r44 and r43 (WARN at vlapic.c:511 on both), upstream code.

**Security grounds.**
- Who: the kernel of any PVH or HVM qube. It controls the store's target, width, repeat count and value.
- Boundary: none for data. The shared hypervisor log and dom0's copy of it get the output.
- Precondition: an emulated xAPIC page, which every AMD host has. On Intel only a CPU without APIC-access virtualisation has one. Qubes OS requires EPT, and as far as I know every Intel CPU with EPT has that feature, so supported Intel hosts are probably not affected.
- Effect: one WARN with a register dump per instruction, with no rate limit. Xen keeps running, and the guest loses only its own second INIT or SIPI.

**Kind and priority:** `bug:low`. This is log noise. In Qubes the lines also land in `/var/log/xen/console/hypervisor.log`, because patch 1004 sets `XENCONSOLED_TRACE=all` and `--timestamp=all`, and `handle_hv_logs()` copies every new ring byte (io.c:1165-1198). Qubes' `xen.logrotate` has no size limit. That disk path is not new: a qube's own console log already grows without limit at up to about 6.7 MiB/s (advisory 60, RECHECK item 28), and the maintainer closed the log-cap PR qubes-vmm-xen#230 on 11 Dec ("This is not wanted, may cause loosing important logs").

**Xen's policy: no.** `AGENTS.md` 5.2 counts unrate-limited guest messages only "when they are printed in a context that stalls the host". The asynchronous serial driver drops characters when its buffer is full (serial.c:121-160), and Qubes boots with `console=none`. The driver spins only in log-everything mode, which only debug-key handlers turn on (keyhandler.c:92, 465). The WARN path doesn't (bug.c:68-72, traps.c:905-915). The 2015 advisories for console floods (XSA-141 `afc13fe5e2`, XSA-152 `95e7415843`) came before that rule, and no XSA since 2016 was about log spam.

**Lab: needed** before the issue. From a PVH or HVM test guest in xAPIC mode, one 2-element 16-bit string store of the INIT delivery mode to the xAPIC ICR prints exactly one `Xen WARN at arch/x86/hvm/vlapic.c:511` with a register dump in `xl dmesg`. Repeating it adds one per instruction, and the guest keeps running. Where: a throwaway qube on amd1bm runs the shipped 4.19.6 package on AMD. The lab host aws is Intel, so its nested Xen needs APIC-access virtualisation hidden from it by QEMU (`-cpu host,-vmx-apicv-xapic`), and its boot log must then not list `APIC MMIO access virtualisation`. `apicv=0` is not enough. The lab should also watch for a stall of another domain while several vCPUs repeat the trigger (item 4 of the fact sheet's lab gate).

**Route: tracker-note + qubes-issue**, one issue together with X44-0130-02 (below). The Qubes-visible problem is the same, a qube flooding the hypervisor log, although the two code defects are separate. The user's 21 Dec request asks for an issue for each verified unpatched Xen problem, and the Minor template is the channel marmarek added for minor issues from AI agents. If the lab can't show the WARN, drop this trigger from the issue and keep only the tracker note.

Tracker note content: as above; the fix direction in words: don't batch writes to the ICR, or treat a second INIT or SIPI in the same batch as a guest error with a rate-limited guest message instead of `WARN()`.

## X44-0130-02: one unrate-limited line per 32-bit XENMEM_exchange call

**Verdict: agree with XV-014.** Checked in r44:
- `hvm_hypercall()` takes the compat path for every non-64-bit mode (hypercall.c:113-119, 174) and refuses only CPL > 0 (126-131), so the caller is the guest kernel.
- `hvm_memory_op()` filters only `XENMEM_machphys_mapping` (22-38).
- In `compat_memory_op()`, an exchange whose two extent orders differ by 10 or more and that has no extents passes every check (compat/memory.c:165-185). It then reaches the plain `printk()` at 193, because `end_extent` is 0 with `COMPAT_ARG_XLAT_SIZE` at 8 KiB.
- The line is printed always, as above, and the call returns `-E2BIG`.

**New? No: duplicate of our tracker patch `patches/verified/post-saturation/p1-xen-419/0002-compat-memory-rate-limit-the-XENMEM_exchange-transla.patch`.** Advisory 45 lists it as "The kernel of any PVH or HVM qube can flood the Xen console, and with it dom0's `hypervisor.log`". In nested Xen, 2,000 calls gave 2,000 lines before the fix and 0 after, with the test machine's 32-bit PVH dom0 as the caller. It is "Held: impact unconfirmed" and was never reported. RECHECK.md didn't include it. The message is still at compat/memory.c:202 on staging and both stable branches. No Patchwork subject covers it; the 2025 exchange patches fix shifts and PVH dom0 access. qubes-issues has no match.

**Where.** r44 and r43 (line 193 on both), upstream code.

**Security grounds.**
- Who: the kernel of any PVH or HVM qube in 32-bit mode. It controls the two orders and the empty extent lists.
- Boundary: none, as for X44-0053-01.
- Precondition: none beyond 32-bit mode, on any host.
- Effect: one log line per hypercall, with no rate limit.

**Kind and priority:** `bug:low`. **Xen's policy: no**, for the same reasons as X44-0053-01. This is the XSA-152 pattern, but `AGENTS.md` 5.2 now asks for a context that stalls the host.

**Lab: needed.** Repeat advisory 45's check from an unprivileged PVH or HVM test domain, not dom0. N calls in 32-bit mode with orders 0 and 10 and no extents give N `Cannot translate compatibility mode XENMEM_exchange extents (0,10)` lines.

**Route: duplicate + qubes-issue, merged into the X44-0053-01 issue** as its second and wider trigger. No new tracker note, because the item exists. The existing hold can be lifted with the lab result.

## X44-0216-03: a failed soft reset leaks the saved domain config in the libvirt daemon

**Verdict: agree with XV-023 on the defect. The reach is wider than its verdict and my first pass said.**
- `do_domain_soft_reset()` copies the config into `srs->cdcs.dcs.guest_config_saved` with `libxl_domain_config_copy()` (libxl_create.c:2296-2298). That copy allocates outside the gc.
- Six early exits jump to `out` and return `AO_CREATE_FAIL(rc)` (2365-2366) without `libxl_domain_config_dispose()`; only `domcreate_complete()` disposes it.
- The least privileged trigger is the HVM guest itself, at the sixth exit. `libxl__domain_make()` creates `device/suspend/event-channel` writable by the domain (libxl_create.c:893-900). `libxl__domain_suspend_init()` reads it with `xs_suspend_evtchn_port()`, which takes any non-empty value through `atoi()` (xs.c:1447-1473). A port that doesn't bind returns `ERROR_FAIL` (libxl_dom_suspend.c:48-62), and `do_domain_soft_reset()` leaves through `out` (2357-2359).
- A stub domain can also force the fifth exit (2347-2352) with a `device-model/<domid>/physmap` entry that lacks `start_addr`, `size` or `name`, but no compromise is needed.
- Only HVM domains get this far. `libxl_domain_soft_reset()`, the only caller, returns `ERROR_INVAL` for any other type before the copy is made (2480). So PVH and PV qubes can't cause the leak.
- libvirt calls `libxl_domain_soft_reset()` for every soft-reset shutdown and destroys the qube when it fails. That is `src/libxl/libxl_domain.c:495-519` in libvirt 10.5.0, which Qubes OS 4.3 ships, and 566-590 in 12.8.0 on qubes-core-libvirt `main`. None of the Qubes libvirt patches touches soft reset.

**New?** Yes. XSA-46, 160, 175, 368, 409 and 443 on libxl_create.c are other bugs, and the code is unchanged upstream. The Patchwork soft-reset patches (2016, 2017, 2022) fix other things. The tracker's RECHECK hit is item 3, an `xenstored` use after free after soft reset, which is a different root cause. qubes-issues has no match.

**Where.** r44 (2270-2367) and r43 (2292-2389), upstream code. Qubes patches on libxl_create.c don't touch this function.

**Security grounds.**
- Who: the kernel of any HVM qube, which in a default installation means sys-net and sys-usb. It controls its own `device/suspend/event-channel` node and asks Xen for a soft reset (`SHUTDOWN_soft_reset`).
- Boundary: none. It is a memory leak in the dom0 libvirt daemon, and no data crosses domains.
- Precondition: an HVM qube. Each leak ends that qube's run, because libvirt destroys it after the failed reset. Another leak needs dom0 to start the qube again.
- Effect: one copy of the domain configuration per qube start (small; not measured).

**Kind and priority:** `bug:low`. **Xen's policy: no.** Under `AGENTS.md` 5.1, step 1 is met (the kernel of an unprivileged HVM guest), but step 3 is not. The guest can't repeat the leak or exhaust dom0 memory, because the toolstack destroys it after each failure and only dom0 can start it again. Under `xl` the per-domain process exits on the failure (xl_vmcontrol.c:981-990, `error_out` at 1182), so the leak lasts only in the libvirt daemon. Xen's SUPPORT.md lists that driver as "Supported, Security support external". **Lab: not needed.** **Route: tracker-note.** No issue, because the effect is negligible, like item 12 of XEN-QI-PRIO-20261221.

Tracker note content: the HVM-only trigger through the suspend node, the six exits and the missing dispose. The same leak exists in the `do_domain_create()` restore error path (V-023-02, dom0 only). The same failed init also leaves the suspend lock file and event channel open (X44-0226-04, needs-lab in XV-024), and the note should link it.

## X44-0202-01: a qube's port 0xE9 output can carry its own log level

**Verdict: agree with XV-021.**
- `hvm_print_line()` prints each line with `guest_printk(cd, XENLOG_G_DEBUG "%s\n", cons->buf)` (hvm.c:593), and `is_console_printable()` lets `<`, `>` and digits through.
- `vprintk_common()` formats first (console.c:1017) and parses the tags afterwards (1025). `printk_prefix_check()` accepts any number of `<x>` tags, so a line starting with `<0>` or `<1>` replaces level 3 (879-910).
- Release guest thresholds are 0 and 2 (154-155), so such lines reach the ring under the shared rate limit, prefixed `(dN)`.

**New?** Yes. No XSA touches console.c, and the code is unchanged upstream. The one Patchwork hit, the 2025 port E9 read fix, is another bug, and qubes-issues has no match. The tracker shows `hvm_print_line` only in scope lists and in an unrelated MMIO patch.

**Where.** r44 and r43, upstream code.

**Security grounds.**
- Who: the kernel of any PVH or HVM qube. It controls the text of its own debug-port lines.
- Boundary: none. The text stays attributed to the domain.
- Precondition: none.
- Effect: debug lines that release builds drop appear in `xl dmesg` and `hypervisor.log`, rate-limited. Guests can already use up the shared rate-limit budget through other guest messages.

**Kind and priority:** `bug:low`. **Xen's policy: no.** **Lab: not needed.** **Route: tracker-note.** Xen parses tags after formatting on purpose elsewhere (vtd/iommu.c:2882-2885), so the fix belongs where guest text is printed: print it with `"%s"` behind a fixed level that a guest string can't override.

## X44-0159-01: XEN_DOMCTL_get_device_group answers before its XSM check

**Verdict: agree with XV-017.** `do_domctl()` sends the sub-op to `iommu_do_domctl()` without the generic XSM check (domctl.c:531-533). `iommu_do_domctl()` returns `-EOPNOTSUPP` for a domain without an IOMMU context (iommu.c:634-635) before `xsm_get_device_group()` (pci.c:1776). Absent domains give `-EPERM` (domctl.c:370-372).

**Duplicate of V-001B-01** (`R/XV-001B/VARIANTS.md:7`, confirmed-source). That lead names this exact sub-op among the `do_domctl()` pre-XSM checks that leak live domain IDs, domain types and IOMMU status. It is a variant of X44-0005-05 (`R/XV-001B/VERIFY.md`, confirmed-source), and X44-0018-01 (code-note) describes the same oracle. These belong to one item.

**Where.** r44 and r43 (r43 also answers `-ESRCH` for absent domains, so only the IOMMU bit is extra there), upstream code.

**Security grounds.**
- Who: any guest kernel.
- Boundary: none for data. It learns which domain IDs exist and which have an IOMMU context, which in Qubes means which qubes hold PCI devices.
- Precondition: none.
- Effect: metadata only.

**Kind and priority:** `bug:low`. **Xen's policy: no.** Xen hid domain existence from error codes as a public hardening change (`a89ca78901`, 16 Jun 2026). **Lab: not needed.** **Route: duplicate.** It follows the V-001B-01 item, for which I'd recommend a tracker note.

## X44-0133-01 and X44-0159-02: XENMEM_reserved_device_memory_map answers any domain

**Verdict: agree with XV-014 and XV-017, merged.**
- The native handler (memory.c:1995-2020) and the compat handler (compat/memory.c:382-407) call `iommu_get_reserved_device_memory()` (iommu.c:678-690) with no privilege or XSM check.
- The public header puts the call in the toolstack block, and only libxc and libxl use it. Other toolstack memory ops check `XSM_PRIV`, for example `XENMEM_claim_pages` (memory.c:1837).
- Any qube therefore reads the host's RMRR (VT-d) or IVMD and exclusion (AMD) ranges as host frame numbers, and can probe one host device at a time.
- A smaller functional bug sits behind it: the compat callback lacks the native `if ( !nr ) return 1;` (compat/memory.c:27-54 against memory.c:1237-1238). 32-bit callers on AMD therefore get extra empty entries in their own buffer.

**New?** Yes as a finding. EXP-U19 (`work/EXP-U19/covered-clean.md:73`) and XF44-0007 (`work/XF44-0007/CHECKLIST.md:79`) noted the missing check and judged the data non-secret. No item was made. X44-0162-02 is its duplicate per XV-017. Related leads in other batches:
- X44-0157-02 (needs-lab) is the AMD per-call walk of up to `ivrs_bdf_entries` BDFs under `pcidevs_lock`.
- X44-0162-01 is a one-element read past `rmrr->scope.devices` behind the same call. XV-017 found that it discards the value with no crash or disclosure, and tracker patch `s1-xen-boot/0004` fixes it.

None changes the weight here unless X44-0157-02's lab shows a host stall. In that case, report the stall there: one privilege check on the sub-op closes both.

**Where.** r44 and r43, upstream code.

**Security grounds.**
- Who: any guest kernel.
- Boundary: none for data. The ranges are static firmware data, not hypervisor or other-domain secrets.
- Precondition: an IOMMU, which Qubes requires.
- Effect: host firmware layout disclosure. That could help fingerprint a machine, but not demonstrated.

**Kind and priority:** `bug:low`. **Xen's policy: no** for the disclosure. **Lab: not needed.** **Route: tracker-note** (one note).

## X44-0212-05: one static flag decides timestamps for every guest console log

**Verdict: agree with XV-022.** `log_time_guest_needts` is a single static (io.c:73). `buffer_append()` (348-351) and `create_console_log()` (471-474) pass it for every console to `write_with_timestamp()`, which sets it from the last chunk written (287). Qubes patch 1004 turns on `--timestamp=all` with `--log=all`.

**New?** Yes. No XSA touches io.c, and the code is unchanged upstream. The tracker's `xenconsoled` log-cap patches (`ecosystem-xenstored-20261211/10` and `11`) keep the shared flag, and RECHECK item 28 is about log size. qubes-issues has no match.

**Where.** r44 and r43. It is upstream code, reached because of qubes-vmm-xen patch 1004.

**Security grounds.**
- Who: any qube writing to its console.
- Boundary: none. No bytes move between log files, only the timestamp prefix of another qube's next line changes.
- Precondition: the Qubes default `xenconsoled` options.
- Effect: dom0 log formatting.

**Kind and priority:** `bug:low`. **Xen's policy: no.** **Lab: not needed.** **Route: tracker-note.** Fix in words: keep the flag per console (in `struct console`), like the separate hypervisor flag.

## Search log

| Where | What I searched | Result |
|---|---|---|
| `xsa-history.tsv` | rows for sched/core.c, credit2.c, vlapic.c, emulate.c, intercept.c, libxl_create.c, console.c, hvm.c, iommu.c, memory.c, compat/memory.c, console/daemon/io.c | No XSA covers any lead. credit2.c, console.c and daemon/io.c have none at all. |
| xen.git staging, stable-4.22, stable-4.19 | function bodies (table above); `git log --grep=XSA-152/141` | All unfixed. XSA-141 (`afc13fe5e2`) and XSA-152 (`95e7415843`) were 2015 console-flood fixes. |
| xen-devel | lore.kernel.org full-text search | Blocked: lore now serves an Anubis proof-of-work page (HTTP 403), and aws2 has no Chrome for a headless browser. |
| xen-devel | Patchwork API subject search, 22 queries (`urgent`, `sched_unit_move`, `credit2: migrate`, `vlapic`, `init_sipi`, `SIPI`, `soft_reset`, `soft reset`, `0xe9`, `hvm_print_line`, `printk_prefix`, `loglvl`, `get_device_group`, `iommu_do_domctl`, `reserved_device_memory`, `XENMEM_reserved`, `RDM`, `xenconsoled`, `timestamp`, `XENMEM_exchange`, `compat/memory`, `compat memory`) | No patch fixes any lead. Nearest: the no-change urgent-count refactor (14848340), the 11 Dec RFC log cap (ours) and the 2025 port E9 read fix. |
| tracker at `5d6126390bf4` | 22 terms (function names, `vlapic.c:511`, `Cannot translate compatibility`, `hypervisor.log`, `XENCONSOLED_TRACE`) in advisories, proofs, docs, patches and work | Matches: p1-xen-419/0002 (X44-0130-02, duplicate), the log-cap patches (not covering X44-0212-05) and wave `work/` records (V-001B-01 for X44-0159-01). The rest are scope lists or unrelated patches. |
| ACTIONS.md, submissions.md | the same terms | No post or submission for any lead. The only related submission is the log-cap PR qubes-vmm-xen#230 (closed). |
| RECHECK.md, REVIEW.md | the same terms, plus advisory 45 and 60 names | Item 3 (soft reset, other root cause) and item 28 (guest console log growth). Nothing for the leads themselves. |
| JUDGE-QUEUE items, claimed, done, held | the same terms | No match. |
| QubesOS/qubes-issues, open and closed | 15 searches (`sched_urgent_count`, `"C-state" credit2`, `"vlapic.c"`, `vlapic_ipi`, `do_domain_soft_reset`, `hvm_print_line`, `0xe9`, `get_device_group`, `reserved_device_memory`, `xenconsoled timestamp`, `XENMEM_exchange`, `"hypervisor.log" flood`, `"Xen WARN at"`, `"hypervisor.log" dmesg flooded`, `"xl dmesg" flooded`), all HTTP 200 | No duplicate. Hits were unrelated (frequency scaling, S0ix, boot hangs). #7751's WARN is `msi.c:433`. |

## Notes for the orchestrator

- The combined issue needs a lab lane first (`FACTS-X44-0053-01.md`, "Before filing"). Its tag stays `bug:low` unless the lab also measures a fast growth of `hypervisor.log`. Even then, the console-log path of advisory 60 grows as fast, and the maintainer declined a cap. So I'd keep it low and not propose a cap in the issue.
- Tracker notes: six, listed above. Their content is in each section, and none needs a fact sheet, because nothing goes out.
- X44-0216-03 and X44-0226-04 (another batch) share their trigger, a failed suspend-channel init during a soft reset, but leak different things. If XV-024's lab confirms X44-0226-04, one tracker note can cover both.
- X44-0159-01 should be decided with V-001B-01, X44-0005-05 and X44-0018-01 in their batch. X44-0133-01 and X44-0159-02 should be re-judged if X44-0157-02's lab shows a long non-preemptible stall.

## Review answers

The Gemini 4 Neon review (`XEN-WAVE-TRIAGE-B1-REV-20261221/REVIEW.md`; all 40 answered messages of that lane ran on `ai-gateway/gemini/gemini-4-neon`) agreed with eight rows and asked for changes on two. I checked each point again in r44 and r43, and both rows changed. No route, kind, priority or Xen policy answer changed.

### X44-0053-01: `apicv=0` and the lab gate (accepted; row and fact sheet changed)

The review is right: `apicv=0` doesn't make an Intel host emulate the xAPIC page.
- `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES` is in the unconditional `opt` list (vmx/vmcs.c:326 in r44, 329 in r43). `opt_apicv_enabled` adds only APIC-register virtualisation, virtual-interrupt delivery and x2APIC virtualisation (353-357 in r44, 356-360 in r43).
- `vmx_alloc_vlapic_mapping()` allocates the APIC-access page for every domain with a virtual LAPIC when the CPU has the feature (vmx/vmx.c:3551 in r44, 3446 in r43). `domain_creation_finished()` then maps GFN 0xfee00 to it with `set_mmio_p2m_entry()` (605-620 in r44, 592-607 in r43).
- `hvmemul_rep_stos()` and `hvmemul_rep_movs()` refuse to batch a `p2m_mmio_direct` page (emulate.c:2231-2232 and 2019-2021 in r44, 2225-2226 and 2013-2015 in r43). Each element is then a separate exit, and the tasklet clears `init_sipi.icr` before the next one.
- Neither tree has a per-domain switch for the feature: `assisted_xapic` appears nowhere in `xen/` or `tools/libs/light/`.
- I also checked the one path neither lane covered, a guest moving its xAPIC window off the mapped page. `guest_wrmsr_apic_base()` answers any xAPIC-mode base other than 0xfee00000 with #GP (vlapic.c:1157-1164 in r44, 1165-1172 in r43), so that path is closed.

So the reach is every AMD host (no AVIC code under `hvm/svm/` in either tree) and, on Intel, only CPUs without VMX APIC-access virtualisation. Qubes OS requires EPT, and as far as I know every Intel CPU with EPT has that feature, so supported Intel hosts are probably not affected. I didn't check this per CPU model.

Lab gate: replaced. Trigger B now runs on amd1bm, or in nested Xen on the Intel lab host with the feature hidden from it. The lab host's QEMU 8.2.2 lists the property `vmx-apicv-xapic`, and both `xenlab/build/mkimage.sh` and `scripts/boot-qubes-vm.sh` start VMs with `-cpu host,...`, so the lab adds `-vmx-apicv-xapic`. The nested Xen's boot log must then not list `APIC MMIO access virtualisation` (vmcs.c:182 in r44, 188 in r43). If it does, the run proves nothing about trigger B.

The review's caution about `show_execution_state()` holding the console lock with interrupts off is now item 4 of the fact sheet's lab gate: a multi-vCPU run that watches another domain. I kept Xen's policy at `no` on this code evidence:
- The WARN path (bug.c:68-72, traps.c:905-915) calls neither `console_start_log_everything()` nor `console_start_sync()`.
- Only debug-key handlers switch the serial console to its spin-when-full mode (keyhandler.c:92 and 465 in r44, 90 and 458 in r43). Otherwise a full async buffer drops characters (serial.c:135-159).
- `sync_console` makes all output synchronous, but Xen documents it as a debugging option (xen-command-line.pandoc:2650-2656). Xen's rule 5.1 step 1 excludes debug options.

Minor points, both done: the alternative title is gone. The disclosure table now names both routes XV-006 ran on (`anthropic` and `ai-gateway-anthropic`, both Claude Opus 5.5).

### X44-0216-03: who can trigger the leak (accepted in part; row changed)

The review is right that no stub-domain compromise is needed, but a PVH guest can't trigger the leak.
- The sixth exit is guest-controlled. `libxl__domain_make()` creates `device/suspend/event-channel` writable by the domain (libxl_create.c:893-900 in r44, 915-922 in r43). `xs_suspend_evtchn_port()` takes any non-empty value through `atoi()` (xs.c:1447-1473). A port that doesn't bind makes `libxl__domain_suspend_init()` return `ERROR_FAIL` (libxl_dom_suspend.c:48-62 in both trees). `do_domain_soft_reset()` then leaves through `out` without disposing of the copy (libxl_create.c:2357-2359 and 2365-2366 in r44, 2379-2381 and 2387-2388 in r43).
- But `libxl_domain_soft_reset()`, the only caller, returns `ERROR_INVAL` for any domain that isn't HVM, before the copy is made (libxl_create.c:2480 in r44, 2502 in r43). PVH and PV qubes never reach the leak.
- libvirt calls `libxl_domain_soft_reset()` for every soft-reset shutdown and destroys the qube when it fails. That is `src/libxl/libxl_domain.c:495-519` in libvirt 10.5.0, which Qubes OS 4.3 ships (qubes-core-libvirt `release4.3`, rel 3), and 566-590 in 12.8.0 (`main`, the R4.4 line). The review cited only 12.8.0. `git grep` finds no soft-reset change among the Qubes patches on `release4.3`.

So the attacker is the kernel of an HVM qube, which in a default installation means sys-net and sys-usb. Under Xen's rule, step 1 is now yes (an unprivileged HVM guest), and step 3 is the reason for `no`. Each leak is one config copy, the toolstack destroys the guest after the failed reset, and only dom0 can start it again, so a guest can't exhaust dom0 memory. Under `xl` the per-domain process exits on the failure (xl_vmcontrol.c:981-990, `error_out` at 1182), so the leak lasts only in the libvirt daemon, whose Xen driver SUPPORT.md lists as "Supported, Security support external". The kind, priority, lab answer and route stay.

Related, in another batch: X44-0226-04 (needs-lab in XV-024) is the suspend lock file and event channel that the same failed init leaves open. The trigger is the same, but the leaked object differs. The tracker note for X44-0216-03 should link it.

### Rows the review agreed with

No change. The review's extra wave references exist as cited:
- for X44-0159-01: XV-002B/VERIFY.md:113, XV-017/VERIFY.md:231 and XV-028/VERIFY.md:74;
- for the reserved-memory note: XV-014/VERIFY.md:133, XV-031/VERIFY.md:212 and XV-032/VERIFY.md:49.

The merged tracker notes should list them. Its remark on XV-001B matters for the V-001B-01 item in the other batch. By my count of its transcript, XV-001B answered 43 messages on `anthropic/claude-opus-5-5` and 44 on `ai-gateway/gemini/gemini-4-neon`, while XV-017 answered all 176 on `anthropic/claude-opus-5-5`. So XV-017's verification is the clean cross-family one to attach.
