# Summary — XF43-0066 (`X43-0066`: `tools/libs/light/libxl_device.c:1491-2217`, tree `r43`)

## Counts
- Total functions: 17 (`ledger_check.py`: `OK X43-0066 rows=17`)
- `clean`: 11
- `lead`: 6 (`add_device`, `remove_device`, `backend_watch_callback`, `libxl_device_events_handler`, `libxl__device_add_async`, `libxl__device_add`), producing 6 leads in `FINDINGS.md`
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence / Qubes Triggerability

### High defect / High trigger under Qubes defaults
- `X43-0066-01` (`tools/libs/light/libxl_device.c:1856`, `backend_watch_callback`) — Missing `else { free_ao = true; }` (plus `rc < 0` failing `if (rc > 0)` at `1853`) permanently leaks `nested_ao` (`libxl__ao` + `nested_ao->gc` allocations) and increments `nested_progeny` on every backend `state`/`online` watch event for an already-tracked device while `online == 1`. Triggerable by any attached unprivileged AppVM toggling its writable frontend `vif`/`vbd` `state` against Qubes driver domains (`sys-firewall`, `sys-net`, `sys-whonix`, `sys-usb` running `xendriverdomain.service` / `xl devd`), exhausting `xl devd` memory. (Matches `r44` lead `X44-0218-01`; unfixed in upstream `QubesOS/xen` HEAD `119f9b8f47`.)

### High defect / Medium trigger under Qubes defaults
- `X43-0066-02` (`tools/libs/light/libxl_device.c:1771`, `remove_device` & `backend_watch_callback:1855,1865`) — Heap use-after-free of `nested_ao->gc` whenever `libxl__initiate_device_generic_remove()` (`1758`) takes its synchronous `out:` completion path (`1109-1112, 1148-1153`) -> `device_hotplug_done()` -> `device_complete()` (`1572`) -> `libxl__nested_ao_free(ao)` before `remove_device:1771-1772` and `backend_watch_callback:1855` dereference `gc`. Also frees `nested_ao` before `check_and_maybe_remove_guest(gc, ...)` at `skip:` (`1864-1865`). Triggerable in Qubes driver domains during teardown races. (Matches `r44` lead `X44-0218-02`; unfixed upstream.)

### High or Medium defect / Low trigger under Qubes defaults (dom0-only / non-default)
- `X43-0066-03` (`tools/libs/light/libxl_device.c:1698`, `add_device`) — `defect: high`, `trigger: low`. Missing `else { rc = 1; }` when `dguest->pvqemu_refcnt > 0` leaks `nested_ao` on multi-`QDISK`/`9PFS` driver-domain attach (not used in Qubes defaults). (Matches `X44-0218-03`.)
- `X43-0066-04` (`tools/libs/light/libxl_device.c:1738`, `remove_device`) — `defect: medium`, `trigger: low`. Decrements `pvqemu_refcnt` before `libxl__destroy_qemu_xenpv_backend()` succeeds, underflowing to `-1` on retry and leaking `nested_ao` on `rc < 0` (`QDISK`/`9PFS` only). (Matches `X44-0218-04`.)
- `X43-0066-05` (`tools/libs/light/libxl_device.c:1876`, `libxl_device_events_handler`) — `defect: high`, `trigger: low`. Registers stack-allocated `&ddomain.watch` before `return AO_INPROGRESS`, causing stack use-after-return for any async (`ao_how != NULL`) caller (`xl devd` calls synchronously with `ao_how = 0`). (Matches `X44-0218-05`.)
- `X43-0066-06` (`tools/libs/light/libxl_device.c:2055`, `libxl__device_add_async` & `libxl__device_add:2117`) — `defect: medium`, `trigger: low`. Ignores `int` return values of `dt->set_xenstore_config()` (`2035`, `2117`) and `libxl__device_generic_add()` (`2055`) before committing transaction `t` (dom0-only; same error-handling class as commit `531d3bea5e`). (Matches `X44-0218-06`.)

## Scope Note Verification (`scope.tsv`)
`scope.tsv` describes `tools/libs/light/libxl_device.c` as reading guest `/local/domain/<id>/`, stub-domain `device-model/<id>/`, driver-domain backend nodes, or QMP replies. For lines `1491-2217`, that note is incomplete: none of these 17 functions read QMP replies, `device-model/<id>/`, or guest trees directly (all `/libxl/<domid>` reads are dom0-only `noperm`, and only `libxl__wait_for_backend` reads a driver-domain backend `state` node via `local_device_attach_cb`). The actual threat-model reachability in this chunk runs inside Qubes driver domains (`sys-firewall`, `sys-net`, `sys-whonix`, `sys-usb` running `xendriverdomain.service` = `/usr/sbin/xl devd`), where unprivileged AppVMs reach `backend_watch_callback` and `remove_device` indirectly by driving `xen-netback`/`xen-blkback` backend `state` updates via their writable frontend `state` node.

## Model Record
- Finding, source review, duplicate/variant checks, and lane deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks).
