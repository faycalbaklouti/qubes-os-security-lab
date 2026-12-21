# Summary — XF44-0121 (`X44-0121`, `xen/arch/x86/mm/p2m-ept.c:1489-1628`)

## Scope and Reachability Check
- **Chunk:** `X44-0121` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` (`G06 memory ops`) | `xen/arch/x86/mm/p2m-ept.c:1489-1628` (140 lines, 5 compiled functions, no Qubes patches touching `p2m-ept.c`).
- **`scope.tsv` check:** `scope.tsv` states `altp2m, PoD and nested p2m are off unless configured`. Confirmed accurate for this chunk: `altp2m` (`p2m_init_altp2m_ept`, `p2m_find_altp2m_by_eptp`) is compiled (`CONFIG_ALTP2M=y` via `INTEL_VMX`) but disabled per domain under Qubes defaults (`libxl_x86.c:831-834`, `libxl_create.c:485-492`, absent in `qubes-core-admin`, `qubes-core-admin-linux`, `qubes-core-libvirt`, `qubes-vmm-xen`), and cannot be enabled by a guest or stubdom. Additionally, lines `1489-1575` of this chunk (`memory_type_to_str`, `ept_dump_p2m_table`, `setup_ept_dump`) are dom0/serial-console-only debug keyhandler `'D'` (`diagnostic = 0`) and boot-only `__init` code, unreachable by any untrusted qube, stub domain, or driver domain.

## Function Counts

| Metric | Count | Functions |
|---|---:|---|
| Total functions | 5 | `memory_type_to_str`, `ept_dump_p2m_table`, `setup_ept_dump`, `p2m_init_altp2m_ept`, `p2m_find_altp2m_by_eptp` |
| `clean` | 0 | — |
| `lead` | 1 | `p2m_init_altp2m_ept` (`1578-1590`) |
| `unreachable` | 4 | `memory_type_to_str` (`1490-1503`), `ept_dump_p2m_table` (`1505-1570`), `setup_ept_dump` (`1572-1575`), `p2m_find_altp2m_by_eptp` (`1592-1617`) |
| `not-built` | 0 | — |

`ledger_check.py X44-0121 LEDGER.tsv`: `OK X44-0121 rows=5` (exit 0).

## Leads by Confidence

### High Defect / Low Trigger under Qubes Defaults
- **LEAD X44-0121-01** (`xen/arch/x86/mm/p2m-ept.c:1588`, `p2m_init_altp2m_ept`): `defect: high`, `trigger under Qubes defaults: low`.
  - When `altp2m` is enabled on a target HVM domain (non-default on Qubes; `d->nr_altp2m == 0` by default), `hap_teardown()` (`xen/arch/x86/mm/hap/hap.c:598-601`) clears `d->arch.altp2m_active` and calls `FREE_XENHEAP_PAGE(d->arch.altp2m_eptp)` and `FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp)` without holding `altp2m_list_lock(d)` while `d` remains reachable in `domain_hash` (pinned by `stubdom->target`). Because `do_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4600`) uses `rcu_lock_domain_by_any_id(a.domain)` without checking `d->is_dying`, a stubdom (`XSM_DM_PRIV`) can race `hap_teardown()` into `p2m_init_altp2m_ept()` (`p2m-ept.c:1588-1589`) causing a Ring-0 NULL-pointer dereference or 8-byte xenheap write-after-free (and deterministically hit a Ring-0 NULL deref in caller `p2m_init_altp2m_by_id()` at `altp2m.c:413` via `HVMOP_altp2m_set_domain_state(state=1)`).
  - Present in `r44`, `r43`, and upstream `dev-qubes` `HEAD` (`119f9b8f47`).
  - **Duplicate note:** Same root cause as earlier lane `XF44-0038` (`LEAD X44-0038-02` at `xen/arch/x86/hvm/hvm.c:4600` in `/srv/qubes-lab/tracker/work/XF44-0038/FINDINGS.md`); recorded here for the write sink inside chunk `X44-0121`.

## Non-Security / Dom0-Only Notes
- `ept_dump_p2m_table` (`p2m-ept.c:1505-1570`, dom0/serial-only debug key `'D'`): walks EPT without `p2m_lock(p2m)` (racing `hap_teardown`/`ept_free_entry`) and calls `process_pending_softirqs()` only on valid entries.
- `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1608`) / `ept_set_ad_sync` (`p2m-ept.c:1316`): `ept_set_ad_sync` toggles `p2m->ept.ad` without updating `d->arch.altp2m_eptp[i]` / `d->arch.altp2m_visible_eptp[i]`, causing self `domain_crash(v->domain)` on `VMFUNC` + VMEXIT (without `#VE`) if PML is toggled with altp2m active.

## Models Used (from Session Transcript)
- Source review, caller/input tracing, 12-class checklist, duplicate/variant checks, and lane notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns; no refusal fallbacks occurred).
- No submitted patches or public prose were written (internal source-review lane only).
