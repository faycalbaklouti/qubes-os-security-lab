# XV-001B summary

I verified all 14 leads raised by `XF44-0001` through `XF44-0010` from source (`r44`, `r43`, `dev-qubes` `119f9b8f47`, `stable-4.22` `59e7e39179`, `staging` `4d908c5ec8`) and compiled objects (`build-r44`, `build-r43`): **6 `needs-lab`**, **2 `confirmed-source`**, **3 `code-note`**, **3 `duplicate`** (all known XSAs: XSA-548, XSA-552, XSA-509), and **0 `refuted`**. `XF44-0001`, `XF44-0006`, and `XF44-0009` raised no leads. All 24 reproducibly sampled clean rows hold up (24/24 agree), all 10 ledgers pass `ledger_check.py`, all 10 `LEDGER.times` files span their sessions, and **0 lanes need a redo**. Five new variant locations (`V-001B-01`..`V-001B-05`) were found and documented in `VARIANTS.md`.

**Important model-family notice:** This lane started on `anthropic/claude-opus-5-5` (21 setup turns), which was declined by Anthropic safeguards on turn 22 (`stopReason=error`). Per the user's 21 Dec instruction for `XV-001B`, the refusal fallback reran the verification pass on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`), which executed all lead verifications, variant searches, clean-row spot checks, and report drafting. Because `XF44-0001`..`XF44-0010` also ran on `ai-gateway/gemini/gemini-4-neon`, this pass is a fresh independent same-family review (reading only the finder `## LEAD` header lines, not their bodies), **not** cross-family verification.

## Verdicts (14 leads)

| Verdict | Count | Leads |
|---|---:|---|
| refuted | 0 | |
| code-note | 3 | X44-0002-01, X44-0008-01, X44-0010-01 |
| needs-lab | 6 | X44-0003-01, X44-0003-02, X44-0004-01, X44-0005-01, X44-0005-03, X44-0005-04 |
| confirmed-source | 2 | X44-0005-05, X44-0007-01 |
| duplicate | 3 | X44-0002-02 (XSA-548), X44-0003-03 (XSA-552 / QSB-131 / 11327-02 / EXP-U67-N01), X44-0005-02 (XSA-509) |

| Lane | Chunk | Leads | Result |
|---|---|---:|---|
| XF44-0001 | X44-0001 | 0 | no leads |
| XF44-0002 | X44-0002 | 2 | 1 code-note, 1 duplicate (XSA-548) |
| XF44-0003 | X44-0003 | 3 | 2 needs-lab, 1 duplicate (XSA-552) |
| XF44-0004 | X44-0004 | 1 | 1 needs-lab |
| XF44-0005 | X44-0005 | 5 | 3 needs-lab, 1 confirmed-source, 1 duplicate (XSA-509) |
| XF44-0006 | X44-0006 | 0 | no leads (`arch_get_info_guest` verified dom0-only) |
| XF44-0007 | X44-0007 | 1 | 1 confirmed-source |
| XF44-0008 | X44-0008 | 1 | 1 code-note |
| XF44-0009 | X44-0009 | 0 | no leads |
| XF44-0010 | X44-0010 | 1 | 1 code-note |

## Variants (`VARIANTS.md`, 5 new locations from 37 `xenidx.py` runs)

| Variant | Location | Verdict | Summary |
|---|---|---|---|
| V-001B-01 | `xen/common/domctl.c:492` (+ `406,436`, `iommu.c:634`) | confirmed-source | Pre-XSM checks in `XEN_DOMCTL_set_target`, `iomem_permission`, `memory_mapping`, and `get_device_group` leak live domids, PV vs HVM/PVH types, and per-domain IOMMU status |
| V-001B-02 | `xen/arch/x86/physdev.c:347` (+ `370`) | confirmed-source | `PHYSDEVOP_map_pirq` and `PHYSDEVOP_unmap_pirq` return `-ESRCH` before XSM checks, leaking live domids to all HVM/PVH and PV64 guests |
| V-001B-03 | `xen/common/domctl.c:421` | needs-lab | `XEN_DOMCTL_iomem_permission(allow=0)` removes `d->iomem_caps` without unmapping active `p2m_mmio_direct` BAR mappings created by `XEN_DOMCTL_memory_mapping` |
| V-001B-04 | `xen/common/event_2l.c:37` (+ `64`) | needs-lab | `evtchn_2l_set_pending()` and `evtchn_2l_unmask()` mutate global `dummy_vcpu_info.evtchn_pending_sel` across domains for vCPUs >= 32 |
| V-001B-05 | `xen/arch/x86/lib/copy-unsafe.c:9` | code-note | `copy_from_unsafe_ll()` compiles the same `copy-guest.c:50` `.fixup` undeclared `%rax` clobber (dead `%rax` in shipped non-LTO builds; unlinked in `r44`) |

## Sample, ledger gate, and `LEDGER.times`

Clean rows were sampled reproducibly with `shuf -n 3 --random-source=<(yes 001B)` from each reviewer's `LEDGER.tsv`.

| Lane | Clean rows | Sampled | Agree | Gate (`ledger_check.py`) | `LEDGER.times` span (UTC) | `LEDGER.tsv` sha256 |
|---|---:|---|---:|---|---|---|
| XF44-0001 | 3 | `do_physdev_op_compat`, `do_sched_op_compat`, `do_event_channel_op_compat` | 3/3 | OK X44-0001 rows=3 | 23:51:29 -> 23:53:58 (3 lines, 2m29s) | `b7ae999eee71e71a8eb02d64b968a16d130310c937709b59d3b93db48554b58e` |
| XF44-0002 | 10 | `arch_domain_pause`, `idle_loop`, `arch_vcpu_destroy` | 3/3 | OK X44-0002 rows=25 | 23:50:29 -> 00:07:18 (25 lines, 16m49s) | `8786a964818620a698dd28091e466b11951666e7c95a1c0ea38de019da5d1534` |
| XF44-0003 | 19 | `relinquish_memory`, `arch_vcpu_reset`, `__sync_local_execstate` | 3/3 | OK X44-0003 rows=21 | 23:55:22 -> 00:05:13 (21 lines, 9m51s) | `c6056195c011e330a8dd1dd9730ce50e18e9189a7fc5e8b33871798eefea5d4d` |
| XF44-0004 | 3 | `domain_relinquish_resources`, `vcpu_kick`, `vcpu_kick_softirq` | 3/3 | OK X44-0004 rows=8 | 23:53:35 -> 00:01:26 (8 lines, 7m51s) | `3866210209cc0645e85e9cf1fb4ba5c97b52f7896d707905f47666fc2f7a73dd` |
| XF44-0005 | 1 | `arch_get_domain_info` | 1/1 | OK X44-0005 rows=5 | 23:50:29 -> 00:03:19 (5 lines, 12m50s) | `38bc09d561e440c03937d5a0e105c14aad7e43478b61095aa35e5853d926c40a` |
| XF44-0006 | 0 | (none; sole function `arch_get_info_guest` verified `unreachable`) | 0/0 | OK X44-0006 rows=1 | 00:11:11 (1 line, 1-function chunk) | `a36241f6b03438ffa2969000c009d30ebf81120a4eefeef9b0febd04eb2fb3a5` |
| XF44-0007 | 4 | `hvm_hypercall`, `hvm_physdev_op`, `hvm_do_multicall_call` | 3/3 | OK X44-0007 rows=5 | 23:56:29 -> 00:06:19 (5 lines, 9m50s) | `ada6cb78c2036ce9e70b66b3f61814dcc69e180567416cf05413e9c589c692a6` |
| XF44-0008 | 2 | `hypercall_xlat_continuation`, `arch_do_multicall_call` | 2/2 | OK X44-0008 rows=4 | 00:05:02 -> 00:09:51 (4 lines, 4m49s) | `0ed82ed028e9772487cdbad013405f53e71668e0e6d19b5911dceee3f6dbf742` |
| XF44-0009 | 5 | `__copy_from_guest_pv`, `clobber_regs32`, `copy_from_unsafe` | 3/3 | OK X44-0009 rows=6 | 23:52:21 -> 23:59:04 (6 lines, 6m43s) | `e17783890a59076ce4175b899f1825d405390e496d1743a1c21251a968b02385` |
| XF44-0010 | 3 | `copy_to_guest_ll`, `copy_to_guest_pv`, `copy_from_guest_pv` | 3/3 | OK X44-0010 rows=5 | 23:55:01 -> 23:59:06 (5 lines, 4m05s) | `4b7cdf872559a7f758a830fb83263e3060bfe79ce92e0ead13b0fb3b746229ea` |

Overall sample agreement: **24 of 24 (100%)**. `REDO.tsv` contains only its header line (0 redos).

## Notable refinements and packaging gaps

- **Highest-priority new Xen security candidates (all present in `staging` `4d908c5ec8`):**
  1. `X44-0003-01` (`arch_set_info_guest()` reusing partially-demoted `old_guest_table` as active CR3 without checking `old_guest_table_partial` -> host `BUG_ON` at `mm.c:2814` and writable L3 under active CR3; requires multi-vCPU PV64 guest, not default Qubes AppVM/1-vCPU stubdom, but supported PV64 in Xen `SUPPORT.md`).
  2. `X44-0005-03` (`pt_irq_create_bind()` spinning on `pt_pirq_softirq_active()` without `process_pending_softirqs()` or `-ERESTART` -> same-pCPU softirq deadlock & watchdog panic reachable by a compromised PCI-passthrough stub domain such as `sys-net-dm`/`sys-usb-dm`; upstream `d70db94288` replaced `pcidevs_lock()` with `read_lock(&d->pci_lock)` without fixing the deadlock).
  3. `X44-0005-01` + `V-001B-03` (`XEN_DOMCTL_ioport_permission(allow=0)` and `XEN_DOMCTL_iomem_permission(allow=0)` fail to revoke active `g2m_ioport_list` / `p2m_mmio_direct` mappings, and `g2m_portio_read/write` never checks `ioports_access_permitted()`, allowing retained hardware PIO/MMIO access after PCI detach if a compromised stub domain omits unmap; upstream `3845d3854d` + `fa61af950b` fixed only overlapping `ioport_mapping` entries).
  4. `X44-0003-02` (`arch_set_info_guest()` permanent page/type refcount leak & zombie domain on repeated failed `ctrlreg[1]`, multi-vCPU PV64).
  5. `X44-0004-01` + `V-001B-04` (global `dummy_vcpu_info` mutation across domains for `>= 33`-vCPU guests).
  6. `X44-0007-01` (unblocked `XENMEM_machphys_mfn_list` exposing host M2P MFNs to all 64-bit HVM/PVH guests) and `X44-0005-04`/`05` + `V-001B-01`/`02` (pre-XSM live-domid, domain-type, IOMMU-status, and IO-APIC topology oracles + un-rate-limited `KERN_ERR` on IO-APIC gaps).
- **Binary disassembly refinement on `X44-0010-01` (`copy_from_guest_ll`):** Confirmed GCC 14 actually allocated `%eax` for `[aux]` (`xchg %eax,%eax; xor %eax,%eax`), proving the inline-asm constraint defect is real, **and** proved `%rax` is dead immediately after the asm (`mov %ecx, %eax; jmp __x86_return_thunk`) in all three compiled functions (`copy_from_guest_ll`, `copy_from_guest_pv`, `copy_from_unsafe_ll`) in `build-r44` and `build-r43` -> `code-note` (harmless in current non-LTO builds).
- **Packaging gaps observed (not acted on):** `r43` (`4.19.6-9`) and `r44` (`4.22.0-1`) both lack XSA-548 (`13bb384d4a` / `c12ce0d13f`) and XSA-509 (`328a146143` / `cad43d95a2`); `r44` (`4.22.0-1`) also lacks XSA-552 (`a00279bc19` + `59e7e39179`, already applied in `r43`) and `3845d3854d` + `fa61af950b` + `d86a8d8276` + `d70db94288`.

## Model record (from session transcript)

Own session transcript (`/root/.omo/agent/sessions/--srv-lanes-XV-001B--/2026-12-21T00-41-12-655Z_01a2960b-9ace-71cb-babf-024c61f5ded7.jsonl`):
- `anthropic/claude-opus-5-5`: 21 `toolUse` turns (initial setup, skill loading, fetching reviewer dirs and XSA metadata), then 1 refused `error` turn.
- `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`, refusal fallback): all subsequent turns — 14 lead verifications, upstream/tracker/disassembly checks, 37 `xenidx.py` variant runs and hit reviews, 24 clean-row spot checks, 10 ledger/timing audits, and drafting `VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `NOTES.md`, `SUMMARY.md`, and `STATUS`.

| Step | Model |
|---|---|
| Setup, skill loading, fetching reviewer inputs | `anthropic/claude-opus-5-5` (declined on turn 22) |
| Lead verification (source, reach, upstream, disassembly, tracker) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, refusal fallback) |
| Variant search (`xenidx.py` ran `Qwen3-Embedding-0.6B`; hit review) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, refusal fallback) |
| Clean-row spot checks (24 rows) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, refusal fallback) |
| Ledger gate & `LEDGER.times` checks | `ledger_check.py` + `ai-gateway/gemini/gemini-4-neon` |
| Deliverables (`VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `NOTES.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, refusal fallback) |

Reviewed finder lanes' transcripts on `aws2` (`XF44-0001`..`XF44-0010/out.jsonl`): all 10 ran 100% on `ai-gateway/gemini/gemini-4-neon` (27, 66, 65, 58, 53, 70, 79, 121, 51, and 49 assistant messages respectively). Because this lane fell back to `ai-gateway/gemini/gemini-4-neon`, cross-family review is still required downstream for any item taken forward.

## Hosts, files, and limits

- `aws2` (`qubes-lab-aws2`, `boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`): source reads, `xenidx.py`, `ledger_check.py`, `shuf` sampling, and deliverable assembly.
- `aws` (`boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): reviewer lane inputs, `/srv/qubes-lab/tracker` (read-only), `dev-qubes` `119f9b8f47`, `xen.git` (`staging` `4d908c5ec8`, `stable-4.22` `59e7e39179`), `build-r44`/`build-r43` object disassembly, and destination lane dir `/srv/qubes-lab/runs/completion-20261212/XV-001B/`.
- Files written to `/srv/qubes-lab/runs/completion-20261212/XV-001B/`: `VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `SUMMARY.md`, `NOTES.md`, `xenidx-runs.txt`, `STATUS`.
- Nothing was published, queued, posted, or mailed; no `proof-for-publish/` folder exists; no tests or test code were written; no reviewer files were modified.
- `style-check` was not run because this lane prepared no submitted prose, advisory, or proof README.
