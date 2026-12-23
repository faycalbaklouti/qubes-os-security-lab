# Audit Summary: Chunk Q43-D-0040

- **Chunk:** `Q43-D-0040` (`r43`, class `R43D`, `qubes-core-admin/qubes/app.py:1603-1853`, 251 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts
- **Total functions:** 10
- **clean:** 9
- **lead:** 1
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high (0):** none
- **medium (0):** none
- **low (1):**
  - `LEAD Q43-D-0040-01` (`qubes-core-admin/qubes/app.py:1836`, `Qubes.on_property_pre_set_default_kernel` -> `validate_kernel` at `qubes/app.py:711-735`): `Qubes.default_kernel` omits `_setter_kernel`'s `'/'` rejection and `validate_kernel` joins `kernel` directly into `os.path.join` / `os.path.exists`, exposing a dom0 path-existence oracle and `/var/lib/qubes/vm-kernels` escape to any non-dom0 qube granted `admin.property.Set +default_kernel` (non-default delegated policy precondition; also present in `r44`).

## Non-Security Functional / Reliability Observations (dom0-only, not leads)
- `Qubes.on_property_pre_set_default_netvm` (`qubes/app.py:1732-1751`): matches `TemplateVM` (whose `netvm` defaults to `None`, not `app.default_netvm`), which can spuriously fail with `QubesVMNotStartedError` if a `TemplateVM` is running and `newvalue` is halted; also detaches networks inside the pre-set loop without rollback if a later VM raises.
- `Qubes.on_property_set_default_dispvm` (`qubes/app.py:1768-1834`): calls `get_feat_global_preload_max()` without checking for `DVMTemplateMixin`, raising `AttributeError` after in-memory mutation if dom0 sets `default_dispvm` to a `TemplateVM`, `DispVM`, or `AdminVM`.
- `Qubes._domain_event_callback` (`qubes/app.py:1633-1640`): `try/except` around `asyncio.ensure_future(vm.fire_event_async("domain-unpaused"))` cannot catch exceptions raised inside the scheduled coroutine; `skip_unpause_event` is not cleared if `libvirt_domain.resume()` fails in `qubes/vm/qubesvm.py:1566,1830`.
- `Qubes.on_domain_pre_deleted` (`qubes/app.py:1666`): omits `management_dispvm` from the preloaded-disposable exemption (present in `r44:1038`; fails closed in `r43`).
