# Summary — Chunk X44-0299 (`xen/common/vm_event.c:1-825`, tree `r44`)

## Counts

- **Chunk:** `X44-0299` (`xen/common/vm_event.c:1-825`, tree `r44`, setup class `D0`)
- **Total functions reviewed:** `24`
  - `clean`: `1` (`vm_event_check_ring`)
  - `lead`: `6` (`vm_event_enable`, `vm_event_disable`, `vm_event_get_response`, `vm_event_resume`, `monitor_notification`, `vm_event_domctl`)
  - `unreachable`: `15` (`vm_event_ring_available`, `vm_event_wake_blocked`, `vm_event_wake_queued`, `vm_event_wake`, `vm_event_release_slot`, `vm_event_mark_and_pause`, `vm_event_put_request`, `vm_event_cancel_slot`, `vm_event_grab_slot`, `vm_event_wait_try_grab`, `vm_event_wait_slot`, `__vm_event_claim_slot`, `vm_event_cleanup`, `vm_event_vcpu_pause`, `vm_event_vcpu_unpause`)
  - `not-built`: `2` (`mem_paging_notification`, `mem_sharing_notification`)
- **Class changes (`CLASS.md`):** `2`
  - `vm_event_check_ring` (`513-516`): `D0 -> G` (reached by PV64 stub domains via `XENMEM_access_op` -> `mem_access_memop()` under `XSM_DM_PRIV`)
  - `vm_event_domctl` (`595-782`): `D0 -> G` (reached by any unprivileged guest via `do_domctl()` `XEN_DOMCTL_vm_event_op` + `XEN_VM_EVENT_GET_VERSION` with no XSM check)
- **Leads (`FINDINGS.md`):** `3`
  1. `X44-0299-01` (`xen/common/vm_event.c:53`, `code-note`, `defect: high`, `trigger under Qubes defaults: low`): missing `is_hvm_domain(d)` check in `XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE` causes union type confusion and a deterministic NULL-pointer dereference (`d->arch.hvm.params[28]` at `0x0 + 0xe0`) when targeting any PV domain (verified in compiled `r44` `xen-syms`).
  2. `X44-0299-02` (`xen/common/vm_event.c:220`, `code-note`, `defect: high`, `trigger under Qubes defaults: low`): unsynchronized teardown in `vm_event_disable()` against concurrent `evtchn_send()` -> `monitor_notification()` -> `vm_event_resume()` -> `vm_event_get_response()` (which drops `evtchn_read_unlock(lchn)` before invoking `monitor_notification()`) causes heap UAF read/write on `ved` and `ved->lock`, unmapped VMAP dereference of `front_ring->sring->rsp_prod` (missing `ved->ring_page` re-check under `ved->lock`), and heap UAF write / NULL-pointer dereference on `v->arch.vm_event` (also shares `xfree(ved); *p_ved = NULL;` root cause with stubdom-reachable `X44-0131-02`).
  3. `X44-0299-03` (`xen/common/vm_event.c:599`, security, `defect: low`, `trigger under Qubes defaults: high`): `XEN_VM_EVENT_GET_VERSION` returns `0` for any existing `op->domain` without XSM while `do_domctl()` returns `-EPERM` for absent domids, exposing an active `domid` enumeration oracle to any unprivileged guest (cross-reference to existing `XF44-0018` / `XF43-0012` / `V-017-05`; do not submit separately).
- **Non-lead notes recorded in `CHECKLIST.md`:** dom0-only 6 KiB `d->arch.monitor.msr_bitmap` heap resource leak on `vm_event_enable()` error and in `vm_event_cleanup()` (`domain_kill`), unconditional `arch_monitor_cleanup_domain(d)` call at line 715 even when `vm_event_disable()` returns `-EBUSY`, `vm_event_enable()` `err:` not rolling back `vm_event_init_domain(d)`, and unchecked `sring->rsp_prod` against `req_prod_pvt` in `vm_event_get_response()` / unbounded loop in `vm_event_resume()`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0299 LEDGER.tsv`: `OK X44-0299 rows=24` (exit 0).
- All 3 `## LEAD` lines in `FINDINGS.md` validated against `wave_status.py`'s `LEAD_RE`.
- Compiled `r44` hypervisor (`xen-syms` and `vm_event.o`) checked on `aws` for exact struct sizes/offsets and inlined machine code of `vm_event_enable` and `vm_event_disable`.

## Model Record

- **Session transcript:** `/root/.omo/agent/sessions/--srv-lanes-XF44-0299--/2026-12-21T06-42-29-685Z_01a29756-5eb5-72f6-b402-e3ffe7861f7f.jsonl`
- **Model used for all steps** (class check, source review, DWARF/disassembly checks, duplicate and variant search, ledger and deliverable writing): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant messages in transcript, no refusal fallbacks). No submitted patch or public prose was written.
