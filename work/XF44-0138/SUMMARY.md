# Summary — Lane XF44-0138 (Chunk X44-0138)

- **Chunk:** `X44-0138` | tree `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` patch queue) | class `G` (`G07 ioreq and dm_op`) | `1041` lines | `31` functions
- **Files reviewed:** `xen/arch/x86/hvm/dm.c:1-705` (10 functions) and `xen/arch/x86/hvm/ioreq.c:1-336` (21 functions)
- **Gate check (`ledger_check.py`):** `OK X44-0138 rows=31`

## Function Verdict Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 31 |
| `clean` | 21 |
| `lead` | 9 |
| `unreachable` | 1 |
| `not-built` | 0 |

Notes:
- `hvm_map_ioreq_gfn` (`ioreq.c:138-172`) and `hvm_add_ioreq_gfn` (`ioreq.c:187-203`) are both marked `lead` in `LEDGER.tsv` as the two halves of the single P2M re-insertion use-after-free defect (`LEAD X44-0138-08`), while `track_dirty_vram` (`dm.c:47-66`), `inject_event` (`dm.c:302-323`), and `dm_op` (`dm.c:325-634`) each contain two distinct defects, yielding **11 single-defect leads** in `FINDINGS.md` across **9 lead functions**.
- `arch_ioreq_domain_init` (`ioreq.c:323-326`) is `unreachable` by any untrusted qube, stub domain, or driver domain because it is invoked solely during domain creation (`boot` or `XEN_DOMCTL_createdomain` gated by `xsm_domctl(XSM_PRIV)` to `dom0`).

## Verification of `scope.tsv` Reachability Note

`scope.tsv` states for both files: `ioreq servers and dm_op: the stub domain of an HVM qube drives them for its target (XSM_DM_PRIV); emulation requests carry guest-controlled data`.
- For `xen/arch/x86/hvm/dm.c`, any 32-bit HVM guest can enter `compat_dm_op` (`dm.c:657`) and any 64-bit guest can enter `do_dm_op` (`xen/common/dm.c:22`), but `dm_op` lines `355-365` reject self-targeting (`rcu_lock_remote_domain_by_id`), non-HVM/PVH targets (`!is_hvm_domain(d)`), and callers lacking `XSM_DM_PRIV` (`dom0` or a stub domain with `current->domain->target == d`). Because Qubes disables `CONFIG_PV32`, Qubes' PV64 stub domains only use `do_dm_op`, never `compat_dm_op`.
- For `xen/arch/x86/hvm/ioreq.c`, the note omits direct guest entry points: an **HVM qube** directly executes `arch_ioreq_complete_mmio` (`ioreq.c:28`), `arch_vcpu_ioreq_completion` (`ioreq.c:34`), `arch_ioreq_server_get_type_addr` (`ioreq.c:265`), and `hvm_access_cf8` (`ioreq.c:311`) via its own MMIO/PIO traps; a **PVH qube** (Qubes' default AppVM mode, which satisfies `is_hvm_domain(d)`) also directly executes `hvm_access_cf8` on 32-bit port `0xcf8` writes and `arch_ioreq_server_destroy_all` (`ioreq.c:260`) on teardown; and `arch_ioreq_domain_init` (`ioreq.c:323`) is `dom0`/boot-only.

## Leads by Confidence (`FINDINGS.md`)

### High defect / High trigger under Qubes defaults
1. **`LEAD X44-0138-10`** (`xen/arch/x86/hvm/ioreq.c:249`, `arch_ioreq_server_map_mem_type`) — `defect: high`, `trigger under Qubes defaults: high`. Binds `s` as `p2m->ioreq.server` without requiring `s->ioreq.va != NULL` or `s->enabled`; because `hvmemul_do_io` (`emulate.c:359, 440`) dispatches `p2m_ioreq_server` writes directly to `ioreq_send(s, &p, 0)` without checking `s->enabled`, a target HVM write dereferences `NULL` (`p->state` at `xen/common/ioreq.c:1277`, or `ASSERT(p != NULL)` at `ioreq.c:101`) and panics the physical host without ever enabling `s`. Related to retracted `#11327` tracker patch `11327-07`, which guarded `ioreq_server_set_state` and `ioreq_send`; verified that `r44`, `r43`, and upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47`) all still lack any `!s->ioreq.va` guard in `ioreq_send` and `arch_ioreq_server_map_mem_type`.
2. **`LEAD X44-0138-09`** (`xen/arch/x86/hvm/ioreq.c:241`, `arch_ioreq_server_destroy`) — `defect: high`, `trigger under Qubes defaults: high`. Destroying an ioreq server via `XEN_DMOP_destroy_ioreq_server` clears `p2m->ioreq.server` via `p2m_set_ioreq_server(s->target, 0, s)` without calling `p2m_change_entry_type_global` or `p2m_finish_type_change`, deterministically leaving orphaned `p2m_ioreq_server` entries (`recalc = 0`, `entry_count > 0`) on 1-vCPU stub domains; target guest writes spin forever in `X86EMUL_RETRY` (`emulate.c:361-365`) and `hap_enable_log_dirty` / future `p2m_set_ioreq_server` fail with `-EBUSY`. Present in `r43`, `r44`, and `4.23-unstable`.
3. **`LEAD X44-0138-07`** (`xen/arch/x86/hvm/dm.c:564`, `dm_op` `XEN_DMOP_relocate_memory`) — `defect: high`, `trigger under Qubes defaults: high`. Truncates 32-bit `data->size` into 16-bit `xatp.size` (silently relocating `0` pages and returning `0` whenever `data->size` is a multiple of `65536`, in both `r43` and `r44`), and in `r44` / `4.23-unstable` (commit `7acc7dd36b9e`) adds `xatp.idx += rc; xatp.gpfn += rc;` after `xenmem_add_to_physmap` already advanced `xatp.idx` and `xatp.gpfn`, double-advancing GFN pointers across 64K-page continuations (impact confined to target HVM physmap corruption).
4. **`LEAD X44-0138-08`** (`xen/arch/x86/hvm/ioreq.c:198`, `hvm_add_ioreq_gfn` + `hvm_map_ioreq_gfn`) — `defect: high`, `trigger under Qubes defaults: high`. **duplicate of https://github.com/QubesOS/qubes-issues/issues/11325** (tracker `00a-HIGH-xen-ioreq-p2m-host-page-uaf.md`): mapping a guest ioreq GFN onto an already-enabled server followed by `XENMEM_decrease_reservation` and server disable/destroy re-inserts the unallocated frame into the target P2M as `p2m_ram_rw` and frees it back to Xen's domheap. Confirmed still unfixed in `r43`, `r44`, and `QubesOS/xen` `dev-qubes` (`119f9b8f47`).
5. **`LEAD X44-0138-05`** (`xen/arch/x86/hvm/dm.c:315`, `inject_event`) — `defect: high`, `trigger under Qubes defaults: high` (release-build `vmcs_dump_vcpu` console dump + SVM `ext_int`/`nmi` coerced to `X86_ET_HW_EXC` + target `domain_crash`) / `low` (host `ASSERT` panic requires `CONFIG_DEBUG=y`, off by default in Qubes). Previously recorded in internal review `EXP-U19` (`EXP-U19-05`); still unfixed in `r43`, `r44`, and `4.23-unstable`.

### Medium defect / High trigger under Qubes defaults
6. **`LEAD X44-0138-01`** (`xen/arch/x86/hvm/dm.c:51`, `track_dirty_vram`) — `defect: medium`, `trigger under Qubes defaults: high`. Allows up to `262,144` frames (`1 GiB`) into `p2m_log_dirty_range` (`p2m.c:2209-2215`) in a single unpreempted loop under `p2m_lock(p2m)` (with per-page `p2m_change_type_one` and `ept_sync_domain`), and omits wraparound checking on `first_pfn + nr_frames`. Present in `r43`, `r44`, and `4.23-unstable`.
7. **`LEAD X44-0138-04`** (`xen/arch/x86/hvm/dm.c:307`, `inject_event`) — `defect: medium`, `trigger under Qubes defaults: high`. Indexes `d->vcpu[data->vcpuid]` with guest-supplied `data->vcpuid` without `domain_vcpu()` or `array_index_nospec()` despite `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Present in `r43`, `r44`, and `4.23-unstable`.
8. **`LEAD X44-0138-06`** (`xen/arch/x86/hvm/dm.c:409`, `dm_op` `XEN_DMOP_map_mem_type_to_ioreq_server`) — `defect: medium`, `trigger under Qubes defaults: high`. Trusts caller-supplied non-zero `data->opaque` on initial hypercalls to skip `ioreq_server_map_mem_type` validation (`id`, `type`, `flags`, `s->emulator == current->domain`). Present in `r43`, `r44`, and `4.23-unstable`.
9. **`LEAD X44-0138-11`** (`xen/arch/x86/hvm/ioreq.c:276`, `arch_ioreq_server_get_type_addr`) — `defect: medium`, `trigger under Qubes defaults: high`. Classifies PIO with `(p->addr & ~3) == 0xcfc` as `XEN_DMOP_IO_RANGE_PCI` without checking `(p->addr & 3) + p->size <= 4` or natural alignment (unlike `vpci_access_allowed` in `xen/arch/x86/hvm/io.c:314,345`), forwarding boundary-straddling 4-byte PIOs at `0xcfd..0xcff` as cross-dword/out-of-window `IOREQ_TYPE_PCI_CONFIG` accesses to the device model. Present in `r43`, `r44`, and `4.23-unstable`.

### Medium defect / Low trigger under Qubes defaults
10. **`LEAD X44-0138-02`** (`xen/arch/x86/hvm/dm.c:54`, `track_dirty_vram`) — `defect: medium`, `trigger under Qubes defaults: low`. Unlocked `d->is_dying` check before `vzalloc` and `paging_lock(d)` in `hap_track_dirty_vram` races `hap_teardown`, leaking `16`-byte `struct hap_dirty_vram` on Xen heap if won during target HVM destruction. Present in `r43`, `r44`, and `4.23-unstable`.
11. **`LEAD X44-0138-03`** (`xen/arch/x86/hvm/dm.c:253`, `set_mem_type`) — `defect: medium`, `trigger under Qubes defaults: low`. Unlocked `p2m_get_ioreq_server` check before `p2m_change_type_one(..., p2m_ioreq_server)` races concurrent unmap to orphan `p2m_ioreq_server` entries; requires `>= 2` emulator vCPUs whereas Qubes `libxl_dm.c:2085` hardcodes `max_vcpus = 1` for stub domains (the same broken state is reachable on 1-vCPU stub domains via `LEAD X44-0138-09`). Present in `r43`, `r44`, and `4.23-unstable`.

## Model Record (from Session Transcripts)

- **Attempt 1 (`/srv/lanes/XF44-0138/attempt-1/out.jsonl`, audited functions 1–8 of `dm.c` into `LEDGER.tsv` / `LEDGER.times`):** `ai-gateway/gemini/gemini-4-neon` (141 assistant messages) and retry-fallback `ai-gateway/gemini/gemini-4-carbon` (30 assistant messages).
- **Resumed session (`PI_SESSION_FILE`, audited functions 9–31 in source order, verified functions 1–8, completed 12-class bug pass, duplicate/history/r43/variant checks, and wrote `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`, 59 assistant events) and retry-fallback `ai-gateway/gemini/gemini-4-carbon` (57+ assistant events).
- **Constraint check:** Source review only. Zero VMs started, zero patches or public items queued, zero GitHub/mail/Matrix calls made.
