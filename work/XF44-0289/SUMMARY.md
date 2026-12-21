# Summary: XF44-0289 (Chunk X44-0289)

- **Chunk:** `X44-0289` | tree `r44` | setup class `D0` | 1,407 lines | 24 functions
- **Files covered:**
  - `xen/arch/x86/shutdown.c:1-655` (9 functions)
  - `xen/arch/x86/sysctl.c:1-430` (4 functions)
  - `xen/arch/x86/vm_event.c:1-322` (11 functions)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 24 |
| `unreachable` | 21 |
| `lead` (all `code-note`, dom0-only) | 3 |
| `clean` | 0 |
| `not-built` | 0 |
| Class changes (moved to `G`) | 0 |
| Guest-reachable security leads | 0 |

## Scope and class verification

- All 24 compiled functions remain non-`G` under Qubes OS defaults (`CONFIG_XSM` disabled so dummy XSM governs access, PVH AppVMs, HVM qubes with PV64 Linux stub domains, PCI-passthrough driver domains). See `CLASS.md` for every function's reachability gate.
- `xen/arch/x86/shutdown.c`: 3 `__init` boot-only functions (`set_reboot_type`, `override_reboot`, `reboot_init`) and 6 dom0/host-shutdown/panic functions; no defects found.
- `xen/arch/x86/sysctl.c`: 4 functions behind `do_sysctl()`'s `xsm_sysctl(XSM_PRIV, op)` check (`xen/common/sysctl.c:45`, dom0 only); checked `XSA-499` (`0501e1dc0477`), `on_selected_cpus()` under `stop_machine_run()`, and all sub-ops; no defects found.
- `xen/arch/x86/vm_event.c`: 11 functions reachable only after dom0 enables a `vm_event` ring via `XEN_DOMCTL_vm_event_op` (`xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:544`; Qubes never enables `vm_event`). Three dom0-only memory-safety defects were recorded as `code-note` leads.

## Leads (`code-note`, non-security under Qubes defaults)

1. **`X44-0289-01`** (`xen/arch/x86/vm_event.c:37`, `vm_event_init_domain`): partial `v->arch.vm_event` allocations are not unwound on `-ENOMEM`, leaving `d->vcpu[0]->arch.vm_event != NULL` while `d->vcpu[k]->arch.vm_event == NULL`; `XEN_DOMCTL_MONITOR_OP_EMULATE_EACH_REP` checks only `d->vcpu[0]->arch.vm_event`, causing a NULL pointer dereference in `hvmemul_virtual_to_linear()` (`xen/arch/x86/hvm/emulate.c:971`) on `vcpu[k]`. Ratings: `defect: medium`, `trigger under Qubes defaults: low`.
2. **`X44-0289-02`** (`xen/arch/x86/vm_event.c:54`, `vm_event_cleanup_domain`): frees and clears `v->arch.vm_event` without synchronizing with concurrent `evtchn_send()` -> `monitor_notification()` -> `vm_event_resume()` (which drops the evtchn lock before calling the callback and accesses `v->arch.vm_event` outside `domctl_lock` and `ved->lock`), causing heap UAF write / NULL dereference on `v->arch.vm_event` (and UAF on `ved`). Ratings: `defect: high`, `trigger under Qubes defaults: low`.
3. **`X44-0289-03`** (`xen/arch/x86/vm_event.c:282`, `vm_event_emulate_check`): copies `rsp->data.emul.read` without clamping `emul.read.size` to `sizeof(emul.read.data)` (340 bytes), causing a heap out-of-bounds read past `struct arch_vm_event` in `set_context_data()` (`emulate.c:110-113`, up to 4096 bytes via `hvmemul_rep_movs`) and `hvmemul_rep_outs_set_context()` (`emulate.c:1878-1901`, unbounded walk); also `VM_EVENT_REASON_SOFTWARE_BREAKPOINT` retains `VM_EVENT_FLAG_SET_EMUL_READ_DATA` in `emulate_flags`, causing `hvm_vm_event_do_resume()` to type-confuse `emul.insn.data` as `emul.read.size`. Ratings: `defect: high`, `trigger under Qubes defaults: low`.

All three defects are present in both `r43` and `r44` and remain unfixed in newest upstream Xen (`119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0289 LEDGER.tsv`: `OK X44-0289 rows=24` (exit code 0).

## Model record

- From session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0289--/2026-12-21T06-41-58-524Z_01a29755-e4fc-79d9-b617-68020bb31591.jsonl`):
  - Class check, source review, upstream/XSA/variant cross-checks, and lane deliverables (`LEDGER.tsv`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
