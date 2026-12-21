# Summary: XF44-0016 (`X44-0016` — `xen/common/domain.c:1-1477`, r44)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 43 |
| `clean` | 22 |
| `lead` | 2 |
| `unreachable` | 19 |
| `not-built` | 0 |

`ledger_check.py X44-0016 LEDGER.tsv`: `OK X44-0016 rows=43` (exit 0).

## Leads by confidence

### Medium defect / High trigger under Qubes defaults
1. **`X44-0016-01`** (`xen/common/domain.c:1281`, `rcu_lock_remote_domain_by_id`): Returns `-ESRCH` for nonexistent foreign `domid`s ahead of XSM checks in `dm_op()` (`xen/arch/x86/hvm/dm.c:355`), `acquire_resource()` (`xen/common/memory.c:1433`), and `p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1919`). Any unprivileged HVM, PVH, or PV64 guest under Qubes OS defaults can enumerate all active foreign domain IDs (`-ESRCH` vs `-EPERM`/`-EINVAL`) and, via `dm_op()`, distinguish PV domains (dom0 and stubdoms: `-EINVAL`) from HVM/PVH qubes (`-EPERM`). Parallel to the upstream `do_domctl()` fix (`a89ca7890165`, June 2026). Present in r44, r43, and newest upstream (`dev-qubes` HEAD).
2. **`X44-0016-02`** (`xen/common/domain.c:1298`, `rcu_lock_live_remote_domain_by_id`): Returns `-EINVAL` when `(*d)->is_dying` is set, ahead of `xsm_mem_access(XSM_DM_PRIV, d)` in `mem_access_memop()` (`xen/common/mem_access.c:42-52`, compiled with `CONFIG_VM_EVENT=y` under Qubes defaults and reachable without `vm_event` rings enabled). On Intel VMX Qubes hosts, any unprivileged qube can distinguish live (`-EPERM`), dying/teardown (`-EINVAL`), and nonexistent (`-ESRCH`) foreign HVM/PVH domains (and existence on AMD hosts). Present in r44, r43, and newest upstream (`dev-qubes` HEAD).

## Non-security dom0-only note

- `domain_create()` (`xen/common/domain.c:884, 887, 923`): early error exits return `ERR_PTR(...)` without calling `domid_free(domid)` after commit `656b9ca03bd3` removed `domid_free()` from `XEN_DOMCTL_createdomain` (`domctl.c`), leaking a bit in `domid_bitmap` on dom0-only failures. Not guest-reachable.

## `scope.tsv` reachability check

- `scope.tsv` labels `xen/common/domain.c` class `G` with the group note covering hypercall dispatch, `vcpu_op`, `sched_op`, `physdev_op`, `xen_version`, `multicall`, stubdom `domctl`, and guest-memory copy helpers. In chunk `X44-0016` (lines 1-1477), 24 functions are guest-reachable (domain lookup helpers, shutdown/crash/deferral, `get_domain_state` on stubdom target, and teardown/destroy paths on guest state) while 19 are boot-only or dom0-only (`__init`, `XSM_PRIV`, or `VIRQ_DOM_EXC` handler).

## Models used (from transcript)

- Source review, ledger authoring, bug-class audit pass, duplicate/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript; no refusal fallbacks; no submitted code/prose or patches produced).
