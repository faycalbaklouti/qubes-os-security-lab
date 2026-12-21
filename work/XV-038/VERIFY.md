# XV-038: second-family check of the leads from XF44-0284 to XF44-0295

VERDICT X44-0284-01: duplicate X43-0098-01 (XF43-0098: the same read in the r43 copy of this function; no verifier has ruled on it yet)
VERDICT X44-0287-01: code-note
VERDICT X44-0287-02: code-note
VERDICT X44-0288-01: duplicate X44-0287-01 (the same NULL psr_cos_ids, seen from the allocation that leaves it NULL)
VERDICT X44-0288-02: duplicate X44-0287-02 (the same CPU_DEAD race; its CPU_UP_CANCELED part is latent, see below)
VERDICT X44-0288-03: code-note
VERDICT X44-0289-01: duplicate X44-0280-01 (XF44-0280, monitor.h:54, including the partial-allocation path; no verifier has ruled on it yet)
VERDICT X44-0289-02: duplicate X44-0299-02 (XF44-0299, the vm_event_disable() vs monitor_notification() race, item 4 covers v->arch.vm_event; no verifier has ruled on it yet)
VERDICT X44-0289-03: code-note
VERDICT X44-0291-01: code-note
VERDICT X44-0292-01: duplicate XF43-0090 (FINDINGS.md, "Non-Lead Defensive Observations" items 1 and 3: the same code in r43)
VERDICT X44-0293-01: duplicate XKe2e2-xen-xen-hypfs-path-buffer (tracker work/XK-e2e2/kits/xen-hypfs-path-buffer/, judged "not security: control domain only", held, in work/XEN-KITS-PUBLIC/VERDICTS.md:53)
VERDICT X44-0293-02: code-note
VERDICT X44-0294-01: code-note
VERDICT X44-0294-02: code-note
VERDICT X44-0294-03: code-note
VERDICT X44-0294-04: code-note
VERDICT X44-0294-05: duplicate XF44-0023 (FINDINGS.md, "Non-security / dom0-only bugs noted", item 1: the same free on CPU_DOWN_FAILED)
VERDICT X44-0295-01: code-note
VERDICT X44-0295-02: code-note
VERDICT X44-0295-03: code-note
VERDICT X44-0295-04: code-note
VERDICT X44-0295-05: duplicate V-020-04 (XV-020 VARIANTS.md; fixed in dev-qubes by f38e8cb85a, not in r44)

## What was checked, and how

Every lead was read against the r44 tree (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 plus the qubes-vmm-xen `main` queue). Line numbers below are r44 unless marked. I read the code at each lead, its callers, the checks before it and the locks each side holds. For newer code I compared each file with QubesOS/xen `dev-qubes` HEAD `119f9b8f47a2` (`4.23-dev-636-g119f9b8f47`, clone on the lab host, boot_id `01ef7bf1`). All the leads' files are either byte-identical there, or differ only in hunks away from the lead locations. The one exception is X44-0295-05, which commit `f38e8cb85a` fixes. For earlier reports I searched the tracker and every lane record under R/ (FINDINGS.md, VARIANTS.md, VERIFY.md) for the functions and fields involved. `xsa-history.tsv` lists no XSA for any of the leads' code.

These facts about the build decide the reach of most leads:

| Fact | Where |
|---|---|
| XSM is off, so the dummy policy decides: domctls default to `XSM_PRIV` (dom0 only), and sysctl, platform_op and hypfs are `XSM_PRIV` | `xen/.config` (`# CONFIG_XSM is not set`), `xen/include/xsm/dummy.h:80-102`, `domctl.c:550` |
| `XEN_DOMCTL_getdomaininfo` runs without the domctl lock, and its `XSM_XS_PRIV` check lets a device-model stub domain query its own target | `domctl.c:379-388`, `dummy.h:88-95,137-141` |
| Release build: `ASSERT()` is compiled out | `# CONFIG_DEBUG is not set` |
| PSR allocation is off unless Xen boots with `psr=cat`, `psr=cdp` or `psr=mba`: `opt_psr` is 0, `socket_info` stays NULL and PSR's CPU notifier is not registered | `psr.c:183,1694-1713` |
| The default scheduler is credit2; the null scheduler is built but used only with `sched=null` or a dom0-created null pool | `CONFIG_SCHED_DEFAULT="credit2"`, `CONFIG_SCHED_NULL=y` |
| `psr.o`, both `vm_event.o`, both `sysctl.o`, `hypfs.o`, `keyhandler.o`, `cpupool.o`, `null.o` and the EFI runtime are built | `meta/r44/build/objects.tsv` |
| Qubes never enables vm_event or monitor rings, never uses extra cpupools by default, and does not boot with `watchdog`, `psr=`, `sched=null` or `sched-gran=` | Qubes defaults |

## X44-0284-01: `x86_cpu_policy_lookup_deep_deps()` reads past `deep_features[]`

Defect. `deep_features[]` is `INIT_DEEP_FEATURES`, which `xen/tools/gen-cpuid.py` emits with `state.nr_entries` words, that is `FEATURESET_NR_ENTRIES` (`= FSCAPINTS`, `cpufeatures.h:7`). `test_bit(feature, deep_features)` at `cpuid.c:306` has no upper bound. `setup_clear_cpu_cap()` (`cpu/common.c:54-80`) passes every capability it clears to this lookup at `common.c:67`, including synthetic ones, which start at `FSCAPINTS * 32` (`cpufeatures.h:10`). `setup_force_cpu_cap()` checks `cap < FSCAPINTS * 32` before recalculating (`common.c:101`); the clear path has no such check.

Reach. `setup_clear_cpu_cap()` is `__init` and is called with constants (the CPUID-faulting probe, the TSC checks, the `tsc=` option). The runtime callers of the lookup (`sanitise_featureset()` and the toolstack's `xc_cpuid_apply_policy()`) stay below `FSCAPINTS * 32`. No guest or dom0 value reaches it after boot.

Effect. It reads a 32-bit word just past a static `.rodata` array. No `deep_deps[]` entry exists for a bit at or above `FSCAPINTS * 32`, so the binary search returns NULL whatever that word holds. The result is always correct and the read cannot fault.

Newer code: `cpuid.c` is identical in dev-qubes, and the dev-qubes diff of `cpu/common.c` does not touch `setup_clear_cpu_cap()`. r43 has the same code in `xen/lib/x86/cpuid.c`.

Earlier report: X43-0098-01 (XF43-0098) reports exactly this in r43, with the same boot callers. XF44-0323 marked `setup_clear_cpu_cap()` unreachable without noting it. Taken on its own it would be a code-note: boot-only, with no effect.

## X44-0287-01: `psr_get_val()` and `psr_set_val()` index a NULL `psr_cos_ids`

Defect. `psr_alloc_cos()` (`psr.c:1512-1517`) only logs when `xzalloc_array(unsigned int, nr_sockets)` fails. `psr_domain_init()` returns `void` (`psr.c:1519`), so the domain is created with `d->arch.psr_cos_ids == NULL`. `psr_ctxt_switch_to()` allows for that (`psr.c:802-803`, with a comment saying so), and so does `psr_free_cos()` (`psr.c:1485`). `psr_get_val()` writes and reads `d->arch.psr_cos_ids[socket]` at `psr.c:892,894` without a check, and `psr_set_val()` does the same at `psr.c:1382,1384,1468`.

Reach. `XEN_DOMCTL_psr_alloc` passes `xsm_domctl(XSM_PRIV)` (`domctl.c:550`), so only dom0 can make the call. It also needs PSR enabled at boot on Intel RDT hardware, and the small allocation must fail at domain creation.

Effect. A page fault in Xen near address 0, which crashes the host. Only dom0 can trigger it.

Newer code: `psr.c` is byte-identical in dev-qubes, and r43 has the same code. Earlier reports: none found.

## X44-0287-02: CPU_DEAD frees per-socket PSR data while PSR hypercalls use it

Defect. When the last CPU of a socket goes offline, `psr_cpu_fini()` (`psr.c:1646-1659`) calls `free_socket_resources()` (`psr.c:225-248`). That function `xfree()`s each `info->features[i]` (`psr.c:239`) before it clears `feat_init` (`psr.c:243`), then zeroes `cos_ref` and `dom_set` (`psr.c:245-247`), holding no lock. `cpu_down()` holds only `cpu_add_remove_lock`. For `XEN_SYSCTL_cpu_hotplug` it runs from `continue_hypercall_on_cpu()` after `sysctl_lock` was dropped.

The PSR readers take neither `get_cpu_maps()` nor any lock that path holds: `psr_get_info()` (sysctl), `psr_get_val()` and `psr_set_val()` (domctl), and their helpers. There is no `get_cpu_maps()` call in `psr.c`, `x86/sysctl.c` or `x86/domctl.c`. `write_psr_msrs()` calls `get_socket_info()` again and dereferences `info->features[feat_type]` with no `IS_ERR()` or NULL check (`psr.c:1321,1329`). `get_socket_cpu()` reads `socket_cpumask[socket]` (`psr.c:1260`), which `cpu_smpboot_free()` frees and sets to NULL (`smpboot.c:988-991`).

Reach. Both sides are dom0 hypercalls (`XSM_PRIV`). It also needs PSR enabled, a multi-socket RDT host, and a socket offline at the same moment as a PSR call.

Effect. A use-after-free of `struct feat_node`, including the write to `feat->cos_reg_val[]` in `do_write_psr_msrs()`. Other outcomes are a dereference of `ERR_PTR(-ENOENT)` or NULL, or `on_selected_cpus()` waiting forever for a CPU that went away (`psr.c:1340`). The result is a host crash or hang, and only dom0 can trigger it.

Newer code: unchanged in dev-qubes and in r43. Earlier reports: none.

## X44-0288-01: duplicate of X44-0287-01

This is the allocation in `psr_alloc_cos()` that leaves `psr_cos_ids` NULL for the dereferences in X44-0287-01. It is the same defect, and one fix (fail `psr_domain_init()`, or check in the two accessors) closes both.

## X44-0288-02: duplicate of X44-0287-02, plus a latent part

The race between `free_socket_resources()` and the PSR hypercalls is X44-0287-02.

The second part says `psr_cpu_fini()` indexes `socket_cpumask[]` with an unchecked socket number on `CPU_UP_CANCELED`. That is true of the code, but it cannot run today. PSR's notifier is the only one with a negative priority (`psr.c:1691`), so when it is registered it is always last in `cpu_chain`. Because of the cursor behaviour in X44-0291-01, the last notifier never receives `CPU_UP_CANCELED`:

- If an earlier callback fails, PSR was never called.
- If PSR's own `CPU_UP_PREPARE` fails, the reverse walk starts before it.
- If `__cpu_up()` fails, the cursor points at PSR, and the walk again starts before it.

A fix for X44-0291-01 should therefore add the bound here too, like the `BAD_APICID` guard in `cpu_smpboot_free()` (`smpboot.c:988`).

## X44-0288-03: `psr_free_cos()` decrements counters that a socket reset already cleared

Defect. `free_socket_resources()` zeroes `cos_ref[]` and `dom_set` (`psr.c:245-247`) but leaves every domain's `psr_cos_ids[socket]` as it was. `psr_ctxt_switch_to()`, `psr_get_val()` and `psr_set_val()` treat a clear `dom_set` bit as "COS 0" (`psr.c:801-803,891-892,1381-1382`). `psr_free_cos()` instead uses `clear_bit()` (`psr.c:1495`) and decrements `cos_ref[psr_cos_ids[socket]]` (`psr.c:1498-1504`) whatever the bit was. Separately, `psr_cpu_init()` re-initialises `ref_lock` with `spin_lock_init()` when a socket comes back (`psr.c:1591`), with nothing excluding a `psr_free_cos()` running from the domain-destroy RCU callback.

Reach. Dom0 sets a COS for a domain on socket S, takes socket S offline, and later destroys the domain. All three steps are dom0-only, and PSR must be enabled.

Effect. In a release build `cos_ref[cos]` wraps to `UINT_MAX`, so that COS can never be reused. Alternatively, if the socket came back and another domain got the same COS, that domain's count drops to 0 and `pick_avail_cos()` can hand the COS, with other values, to a third domain. The result is wrong cache partitioning, not memory corruption. A debug build stops at `ASSERT(info->cos_ref[cos])`.

Newer code: unchanged. Earlier reports: none.

## X44-0289-01: duplicate of X44-0280-01

The code matches the lead. `vm_event_init_domain()` returns `-ENOMEM` part way through the vCPU loop (`vm_event.c:38`), and the `err:` path of `vm_event_enable()` (`common/vm_event.c:101-105`) does not undo it. `arch_monitor_domctl_op()` then takes `d->vcpu[0]->arch.vm_event` as proof that every vCPU has one (`monitor.h:54`) and enables `mem_access_emulate_each_rep`. `hvmemul_virtual_to_linear()` reads `current->arch.vm_event->emulate_flags` without a check (`emulate.c:970-971`), which is a NULL dereference that crashes the host on a later vCPU.

Both domctls are `XSM_PRIV` (dom0 only), and Qubes never enables vm_event. X44-0280-01 reports exactly this, including the partial-allocation path, and XF44-0299's checklist notes the missing rollback. On its own it would be a code-note.

## X44-0289-02: duplicate of X44-0299-02

The code matches the lead. `monitor_notification()` calls `vm_event_resume()` (`common/vm_event.c:551-554`) from `evtchn_send()` after the channel lock has been dropped, holding only an RCU reference to the domain. `vm_event_get_response()` takes `ved->lock` for one response at a time (`common/vm_event.c:314-347`). Between responses, `vm_event_disable()` can free `v->arch.vm_event` through `vm_event_cleanup_domain()` (`common/vm_event.c:215`, `vm_event.c:48-59`) and then free `ved`.

The notifying side is the dom0 tool that enabled the ring, and disable or destroy is a dom0 domctl. X44-0299-02 describes this race, with `v->arch.vm_event` as its item 4. On its own it would be a code-note.

## X44-0289-03: `emul.read.size` from the ring is never bounded

Defect. `vm_event_emulate_check()` copies `rsp->data.emul.read`, `size` included, into `v->arch.vm_event->emul.read` (`vm_event.c:282,298`). Neither consumer bounds `size` by `sizeof(emul.read.data)`. `set_context_data()` copies `min(size, emul.read.size)` bytes (`emulate.c:111`), and `hvmemul_rep_outs_set_context()` walks its pointer through `avail = emul.read.size` bytes (`emulate.c:1880-1895`).

In the `SOFTWARE_BREAKPOINT` branch (`vm_event.c:291`), the response writes `emul.insn`, which shares a union with `emul.read` (`asm/vm_event.h`). `emulate_flags = rsp->flags` may still carry `SET_EMUL_READ_DATA`, and `hvm_vm_event_do_resume()` checks that flag first (`hvm/vm_event.c:82-83`), so the first four instruction bytes are then used as the size.

Reach. The response is written by the ring consumer. Under the dummy XSM policy the ring can only be enabled by dom0, so the consumer is dom0. With FLASK an introspection domain could be delegated, but Qubes does not do that, and Qubes never enables vm_event.

Effect. Xen copies heap bytes from past `struct arch_vm_event` into guest memory (REP MOVS), or out through emulated port writes (REP OUTS), or faults if the walk reaches an unmapped page. Only a buggy or hostile dom0 tool can cause it.

Newer code: dev-qubes changes only a segment-name rename in `vm_event.c` and unrelated hunks in `emulate.c`.

Earlier reports: XF44-0031 and XF43-0014 each wrote one CHECKLIST.md line saying `set_context_data()` does not clamp the size, dismissed as dom0-only. No lead or tracker item covers the size field or the union.

## X44-0291-01: CPU_UP_CANCELED skips the last notifier

Defect. `notifier_call_chain()` (`notifier.c:68-91`) stores the last notifier it called in `*pcursor` (`notifier.c:88`). When the walk runs off the end of the chain, `nb` is still the last notifier. `cpu_up()` passes the same cursor to `CPU_UP_CANCELED` (`cpu.c:166,182`), a `NOTIFY_REVERSE` walk that starts at `cursor->prev` (`notifier.c:77-80`). So when every `CPU_UP_PREPARE` callback succeeded and `__cpu_up()` then failed (`cpu.c:170-172`), the last notifier in the chain gets no `CPU_UP_CANCELED`. (When a `CPU_UP_PREPARE` callback itself fails, leaving that callback out is the intended behaviour.) `cpu_down()` has the same pattern for `CPU_DOWN_FAILED` after `stop_machine_run()` fails (`cpu.c:145`), where it skips the first notifier. That is the percpu one (priority 100), which has no `CPU_DOWN_FAILED` case.

Which notifier is last:

- With `psr=`: PSR's notifier (priority -1).
- Otherwise, priority-0 notifiers are kept in registration order (`notifier_chain_register()`, `notifier.c:21-36`), so the last is the last one registered.
- With `watchdog`: `cpu_nmi_nfb`, registered by `watchdog_setup()` after the initcalls (`setup.c:2175-2176`, `nmi.c:480`).
- Without it: the passthrough dpci notifier from `setup_dpci_softirq()`, an `__initcall` in `drivers/`, which links after `common/` (`xen/Makefile:460-464`, `passthrough/x86/hvm.c:1160`). Its `CPU_UP_CANCELED` case only asserts that a list is empty (`passthrough/x86/hvm.c:1128`).

Reach. `cpu_up()` runs at boot, on dom0 CPU-online requests (`XEN_SYSCTL_cpu_hotplug`, `XENPF_cpu_online` and core parking, all `XSM_PRIV`), and on S3 resume. The defect needs an AP that fails to come up.

Effect.

- Under Qubes defaults: none, because the skipped dpci callback has nothing to undo.
- With `watchdog`: the failed CPU's `nmi_timer` stays armed (`nmi.c:432-433`; the `kill_timer()` at `nmi.c:437` is skipped). The timer is moved to another CPU when timer.c handles `CPU_UP_CANCELED`, but it lives in the failed CPU's per-CPU data. That data is freed when CPUs are not parked, which is a use-after-free, and `init_timer()` on a retry re-initialises it while it is still linked, which corrupts the timer list.
- With `psr=`: PSR's callback is skipped, which is harmless, and is what keeps the latent part of X44-0288-02 latent.

Newer code: `notifier.c` and `cpu.c` are byte-identical in dev-qubes and in r43. Earlier reports: none (XF44-0189 marked `notifier_call_chain()` unreachable).

## X44-0292-01: duplicate of the XF43-0090 notes

The code matches the lead (`efi/runtime.c:576-620`). With `size == 0`, `xvzalloc_array()` ends in `_xmalloc(0)`, which returns `ZERO_BLOCK_PTR` (`xmalloc_tlsf.c:614`; `0xBAD0BAD0BAD0BAD0` on x86). That value passes the NULL check and goes to `GetNextVariableName()` as the name pointer (`efi/runtime.c:601-603`). The buffer is also never checked for a NUL terminator, unlike the `get_variable` and `set_variable` cases (`efi/runtime.c:494,547`).

Only dom0 can make the call (`XENPF_efi_runtime_call`, `XSM_PRIV`), and normal dom0 kernels pass a valid buffer. The effect depends on firmware: firmware that reads the name without bounding it by `*VariableNameSize` reads past the buffer, or faults on the non-canonical pointer and crashes the host.

`efi/runtime.c` is byte-identical in dev-qubes. XF43-0090 records both points for the same code in r43 (items 1 and 3 of its non-lead observations). On its own it would be a code-note.

## X44-0293-01: duplicate of the held hypfs path-buffer kit

The code matches the lead. `static char path[XEN_HYPFS_MAX_PATHLEN]` (`hypfs.c:685`) is filled by `copy_from_guest()` under `hypfs_read_lock()` (`hypfs.c:702-704`). That lock is shared, so two readers at once overwrite each other's path. `xsm_hypfs_op(XSM_PRIV)` runs first, so only dom0 can reach it. The code is unchanged in dev-qubes.

The tracker already has the fix as kit XKe2e2-xen-xen-hypfs-path-buffer (`work/XK-e2e2/kits/xen-hypfs-path-buffer/0001-hypfs-don-t-share-the-path-buffer-between-concurrent.patch`), judged "not security: control domain only" and held (`work/XEN-KITS-PUBLIC/VERDICTS.md:53`). `work/B-submissions/submission-ledger.json` also lists a per-call path buffer patch for 4.19 (`0015-hypfs-allocate-per-call-path-buffer-in-do_hypfs_op.patch`).

## X44-0293-02: `dump_domains()` reads `vcpu_info` through a mapping that teardown removes

Defect. `dump_domains()` holds only `rcu_read_lock(&domlist_read_lock)` (`keyhandler.c:269`). It reads `vcpu_info(v, evtchn_upcall_pending)` and the upcall mask through `v->vcpu_info_area.map` (`keyhandler.c:338-339`). `unmap_guest_area()` (`domain.c:1965-1989`), called from `domain_kill()` and `domain_soft_reset()`, resets that pointer under `domain_lock` and then unmaps and releases the page at once (`domain.c:1977,1986`). `dump_domains()` never takes `domain_lock`.

Reach. Someone must press the debug key `q` or `*` (`XEN_SYSCTL_debug_keys` is `XSM_PRIV`; the serial console also works) at the moment dom0 destroys or soft-resets a domain that registered its own `vcpu_info` page. A guest cannot re-register `vcpu_info` (`map_guest_area()` refuses), so it cannot drive the unmap itself. The most it can do is request a soft reset, which dom0 then carries out.

Effect. On a release build, for a page inside the directmap, `map_domain_page_global()` returned a directmap address (`domain_page.c:304-307`) and the unmap does nothing (`domain_page.c:316-317`). The race then prints one stale byte of a released page. A debug build, or a page above the directmap, uses `vmap()` and can fault after `vunmap()` (`domain_page.c:321`), which crashes the host.

Newer code: `dump_domains()` is unchanged in dev-qubes (only the version printout moved to a new key), and r43 has the same code. Earlier reports: none. XF44-0028 reported a different race in `dump_domains()`, through `vpmu_dump()`.

## X44-0294-01: `cpupool_get_id()` reads `d->cpupool` without protection

Defect. `getdomaininfo()` calls `cpupool_get_id(d)` (`domctl.c:109`), which reads `d->cpupool` and then `->cpupool_id` with no lock (`cpupool.c:986-989`). A pool's memory is freed by `cpupool_put()` through `free_cpupool_struct()` (`cpupool.c:250-256`) straight away, with no RCU grace period.

Reach. The read side can be reached by a stub domain: `XEN_DOMCTL_getdomaininfo` is handled before the domctl lock (`domctl.c:379-388`), and its `XSM_XS_PRIV` check falls through to the device-model check (`dummy.h:88-95`). The free needs dom0 to do three things between the stub domain's load of `d->cpupool` and its next instruction:

1. move the target out of a non-default pool (`XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN`, `cpupool.c:389-403`);
2. remove all of that pool's CPUs;
3. destroy the pool (`cpupool.c:364-384`).

Domain destruction cannot cause the free: `d->cpupool` is cleared in `complete_domain_destroy()`, an RCU callback, and the stub domain holds the domain under RCU for the whole call.

Effect. At most, a stale 32-bit value is returned to the stub domain in `info->cpupool`: the first word of a freed or reused heap block. Nothing is written, and a release build does not fault because freed xenheap memory stays mapped.

Why code-note. Only dom0's pool teardown can create the window. Qubes keeps every qube in Pool-0, which is never destroyed. Newer code: unchanged in dev-qubes (cpupool.c differs only in the scheduler-ops refactor) and in r43. Earlier reports: none.

## X44-0294-02: the `/cpupool` directory size uses the wrong name template

Defect. `cpupool_dir_getsize()` adds up `hypfs_dynid_entry_size(entry, id)` with `entry` being the `cpupool` directory itself (`cpupool.c:1130,1274`), so every pool counts as a 7-character name. `cpupool_dir_read()` writes each entry from `cpupool_pooldir`, whose name template is `"%u"` (`cpupool.c:1097,1113`). `DIRENTRY_SIZE(n)` is `16 + ROUNDUP(n + 1, 4)` (`hypfs.c:23-25`). The size therefore counts 24 bytes per pool, while the data takes 20 bytes for IDs of up to 3 digits, 24 for 4 to 7 digits, and 28 for 8 to 10 digits.

`hypfs_read()` checks only `ulen < size + sizeof(e)` (`hypfs.c:552`) before calling the read function. The read function writes past the caller's `ulen` when the extra 4 bytes of each large-ID pool outweigh the 4 bytes of slack from each small-ID pool.

Reach. `do_hypfs_op()` is `XSM_PRIV`, so only dom0 can read it, and pools with IDs of 10,000,000 or more must have been created by dom0 on purpose.

Effect. Xen writes a few bytes past the end of dom0's buffer (into dom0's own memory, or the copy fails with `-EFAULT`), and the dom0 library may then misparse the directory. The effect stays in dom0.

Newer code: unchanged in dev-qubes and r43. Earlier reports: none. The fix is to pass `&cpupool_pooldir.e`, as `cpupool_dir_read()` does.

## X44-0294-03: ADDCPU accepts a partial core

Defect. `cpupool_cpu_add()` only adds a CPU when `cpumask_weight(cpus) == cpupool_get_granularity(cpupool0)` (`cpupool.c:717-718`). The `XEN_SYSCTL_CPUPOOL_OP_ADDCPU` path only checks that the sibling mask is free and not locked (`cpupool.c:906-909`), then calls `schedule_cpu_add()`. That function sets `sr->granularity` from the pool (`core.c:3204`) whatever the weight of the mask.

With `sched-gran=core` or `socket` and one sibling offline, the mask has fewer CPUs than the granularity. `sched_set_res()` then gives the extra vCPUs of a unit `v->processor = nr_cpu_ids` (`private.h:151-158`; the `ASSERT` at line 156 exists only in debug builds).

Reach. Only dom0 can do this (sysctl and CPU offline), and it needs the non-default `sched-gran=` boot option with SMT on.

Effect. `per_cpu()` accesses with an out-of-range CPU number, which crash the host.

Newer code: unchanged. Earlier reports: none.

## X44-0294-04: repairing a failed RMCPU with ADDCPU runs `schedule_cpu_add()` on a live resource

Defect. When `cpu_disable_scheduler()` returns an error (`-EAGAIN` at `core.c:1285`), `cpupool_unassign_cpu_finish()` still adds the CPUs to `cpupool_free_cpus` (`cpupool.c:496`) but skips `schedule_cpu_rm()` (`cpupool.c:507`). The resource therefore keeps the pool's scheduler, private data and lock. The comment at `cpupool.c:498-503` says to repair this by adding the CPU again. ADDCPU then passes its checks (free, not locked), and `cpupool_assign_cpu_locked()` calls `schedule_cpu_add()` (`cpupool.c:456`):

- With granularity above 1, the sibling loop finds the same live resource for every sibling (`core.c:3189`) and queues it for freeing with `call_rcu()` (`core.c:3196`), once per extra sibling.
- With granularity 1, new private data replaces the old without freeing it. credit2's switch then takes `prv->lock` while holding the runqueue lock, which its own comment allows only for a free CPU (`credit2.c:4032`).

Each retry of RMCPU on the same CPU also takes another pool reference (`cpupool.c:561`).

Reach. Only dom0 can do this (`XEN_SYSCTL_cpupool_op`). It needs a non-default pool setup and a temporary `-EAGAIN`.

Effect. A use-after-free of a live `sched_resource` once the grace period ends (a corrupt RCU list with granularity above 2), or leaked and doubly initialised scheduler data. The result is a host crash or hang.

Newer code: unchanged. Earlier reports: none.

## X44-0294-05: duplicate of XF44-0023 note 1

The code matches the lead. cpupool's `CPU_DOWN_PREPARE` callback records the live scheduler data in `mem` (`cpupool.c:1060`, `alloc_cpu_rm_data()` at `core.c:3262-3263`). The scheduler core's notifier and cpupool's both have priority 0. `scheduler_init()` registers the core one first (`core.c:3059`, called early from `__start_xen()`), and `cpupool_init()` registers cpupool's later (`__initcall`, `cpupool.c:1338`). So the reverse `CPU_DOWN_PREPARE` walk runs cpupool's callback before `cpu_schedule_callback()`.

If the core callback then fails (`-EADDRINUSE` from `cpu_disable_scheduler_check()`, `core.c:1308`), the forward `CPU_DOWN_FAILED` walk reaches cpupool's callback. That callback calls `free_cpu_rm_data()` (`cpupool.c:1040`), which frees `vpriv_old` and `ppriv_old` while they are still in use (`core.c:3302-3303`). It then re-adds the CPU over the live state with `cpupool_cpu_add()` (`cpupool.c:1043`).

It needs dom0 to take a CPU offline while a Pool-0 vCPU has `affinity_broken` set, or a `stop_machine` failure, so only dom0 can trigger it. XF44-0023 records the same free on `CPU_DOWN_FAILED`. This lead adds the notifier order and the re-add, which are part of the same defect. The code is unchanged in dev-qubes. On its own it would be a code-note.

## X44-0295-01: `unit_deassign()` moves a waiting unit without that unit's lock

Defect. Each null-scheduler pCPU has its own lock (`null_switch_sched()` returns `&sr->_lock`, `null.c:455`). A waiting unit's state is guarded by the lock of the pCPU its `res` points to. `unit_deassign()` holds only the lock of the pCPU being freed and `waitq_lock`. Even so, it takes a unit off the wait queue and calls `unit_assign()` on it (`null.c:421-422`), which rewrites `unit->res` and `v->processor`. `null_unit_wake()` says in a comment that changing `res` needs the unit's own lock (`null.c:618-623`), and `null_schedule()` takes that lock with a trylock before doing the same thing (`null.c:902`).

`null_unit_remove()` tests `waitq_elem` under the unit's lock but without `waitq_lock` (`null.c:547`). If `unit_deassign()` assigns the unit in between, remove skips the deassign, and the unit is freed while `npc->unit` still points to it.

Reach. Only with the null scheduler, which Qubes does not use, and only when there are more vCPUs than pCPUs, so that units wait.

Effect. A use-after-free of the unit on the pCPU it was given, which crashes the host.

Newer code: unchanged in dev-qubes (only the debug-check macros changed) and in r43. Earlier reports: none.

## X44-0295-02: `null_schedule()` trylocks a CPU that may be stale

Defect. `null_schedule()` reads `sched_unit_master(wvc->unit)` and passes it to `pcpu_schedule_trylock()` (`null.c:902`). That function only re-checks that this CPU's lock pointer did not change (`private.h:285-295`). It does not check that the unit is still on that CPU. `null_unit_migrate()` puts the unit on the wait queue under `waitq_lock` (`null.c:765-773`) but sets `unit->res` later (`null.c:785`), holding only the old and new CPUs' locks. If the migration finishes between the read and the trylock, `null_schedule()` holds the old CPU's lock and assigns the unit (`null.c:912-913`), while the unit's real lock is the new CPU's.

Reach, effect, newer code and earlier reports are as for X44-0295-01: null scheduler only, which Qubes does not use.

## X44-0295-03: `null_unit_insert()` reuses `cpu` and `npc` after re-locking

Defect. `cpu` and `npc` are taken (`null.c:479-480`) before the lock is dropped and `unit_schedule_lock(unit)` is taken again (`null.c:482-484`). If `unit->res` changed in between, the function:

- writes the old CPU's `cpumask_scratch`;
- may assign the unit to the old CPU without that CPU's lock (`null.c:496`);
- may add `waitq_elem` without checking whether the unit is already queued (`null.c:514`).

credit, credit2 and rt work out the CPU again after re-locking.

Reach. The inserted unit's `res` must change at the same moment, which means dom0 sets vCPU affinity while dom0 moves the domain into a null pool (`sched_move_domain()`). Null scheduler only.

Effect. The unit is assigned to two pCPUs or queued twice, giving a use-after-free or list corruption.

## X44-0295-04: `null_dump()` walks unit lists that vCPU creation and destruction change

Defect. `null_dump()` holds `prv->lock` and walks `for_each_sched_unit(ndom->dom, unit)` (`null.c:1006-1018`). `sched_alloc_unit()` links a new unit into the domain's list (`core.c:515`) before `sched_init_vcpu()` sets its `res` and `priv` (`core.c:582,584`). `sched_destroy_vcpu()` frees `priv` and the unit (`core.c:868-869`; the `xfree()` is at `core.c:419`) while the domain is still on `prv->ndom`. Neither path takes `prv->lock`. `unit_schedule_lock()` then dereferences a NULL `res`, or `dump_unit()` a NULL or freed `priv`.

The domain-destroy side is an RCU callback, but the domain is still reachable through `prv->ndom`, so the dump's RCU read section does not keep it away.

Reach. Someone must press the debug key `r` (dom0 or the serial console) while dom0 creates vCPUs (`XEN_DOMCTL_max_vcpus`, `domctl.c:699-718`) or a domain is being destroyed, and the null scheduler must be in use.

Effect. A NULL dereference or use-after-free in the dump, which crashes the host.

The default credit2 scheduler has the same pattern; see V-038-01 in VARIANTS.md. The RTDS case is X44-0296-03.

## X44-0295-05: duplicate of V-020-04

The code matches the lead. `schedule_dump(NULL)` uses `&operations` for the free CPUs (`core.c:3455`). With `sched=null`, `null_dump_pcpu()` reads `sched_priv`, which is NULL for a free CPU, and dereferences it (`null.c:959,969`).

dev-qubes has the fix, `f38e8cb85a` ("xen/sched: fix schedule_dump() handling of free cpus", 2026-07-29), which switches to `sched_idle_ops`; r44 does not. XV-020 gives a stable-4.22 backport id, `fe13e27783`. I could not check it, because the dev-qubes clone has no stable branch. V-020-04 (XV-020) records this case; X44-0193-07 is the credit scheduler's.
