# Summary — Lane XF43-0067 (Chunk X43-0067)

- **Chunk:** `X43-0067` | **Tree:** `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3` rel 9, Qubes patch `1002`) | **Class:** `G`
- **Range:** `tools/libs/light/libxl_disk.c:1-1495` (1,495 lines)
- **Ledger Gate:** `OK X43-0067 rows=24` (`python3 /srv/lanes/xenwave/ledger_check.py X43-0067 LEDGER.tsv`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 24 |
| `clean` | 21 |
| `lead` | 3 (`disk_eject_xswatch_callback`, `libxl_evenable_disk_eject`, `libxl__device_disk_find_local_path`) |
| `unreachable` | 0 |
| `not-built` | 0 |
| Distinct leads in `FINDINGS.md` | 5 (`X43-0067-01` through `X43-0067-05`) |

## Leads by Confidence

All 5 leads are clear code defects (`defect: high`) present identically in `r43`, `r44`, and upstream `QubesOS/xen` `HEAD` (`119f9b8f47`), with `trigger under Qubes defaults: low` due to Qubes OS 4.3 default architecture (`libvirt`/`virtxend` does not call `libxl_evenable_disk_eject()`, HVM runs with a Linux stubdomain, `libvirt` populates `backend_domname`, and dom0 `pygrub` is not used). All 5 are already recorded in `/srv/qubes-lab/tracker/work/` (`EXP-U29-ver`, `XEN-KITS-PUBLIC`, `XF44-0219`, `XV-023`).

### High defect / Low trigger under Qubes defaults

1. **`X43-0067-01`** (`tools/libs/light/libxl_disk.c:108`, `libxl_evenable_disk_eject`): calls `libxl__domain_device_frontend_path()` instead of `libxl__domain_device_libxl_path()`, allowing a guest or stubdom to forge or delete `be_ptr_path` (`/backend`) and `configured_vdev` (`/dev`), leaving `evg->vdev == NULL` by default (NULL dereference in `libxl_cdrom_insert:911` via `xl_vmcontrol.c:1115`) and omitting `devid < 0` validation. Regresses XSA-175/XSA-178 (introduced in `43a858403e9`). Already tracked (`EXP-U29-01`, `XEN-KITS-PUBLIC`, `XF44-0219`).
2. **`X43-0067-02`** (`tools/libs/light/libxl_disk.c:55`, `disk_eject_xswatch_callback`): unchecked `sscanf()` into uninitialized stack buffer `backend_type[6]` causes UB/OOB stack reads in `strcmp()` on malformed guest-controlled `be_ptr_path`, allows `backend_domid` spoofing, and truncates `"vbd3"` to `"vbd"` under `%5[a-z]` (misclassifying `vbd3` as `PHY` under Qubes patch `1002`). Already tracked (`EXP-U29-ver` Patch 0002, `XF44-0219`).
3. **`X43-0067-03`** (`tools/libs/light/libxl_disk.c:41`, `disk_eject_xswatch_callback`): allocates `NEW_EVENT` (`NOGC` heap) before reading `evg->be_ptr_path` and returns without freeing `ev` on `rc != 0` or `!backend`, allowing unbounded dom0 memory leaks on repeated guest/stubdom `"eject"` writes. Already tracked (`EXP-U29-ver` Patch 0002, `XF44-0219`).
4. **`X43-0067-04`** (`tools/libs/light/libxl_disk.c:91`, `libxl_evenable_disk_eject`): clears `evg` with `memset(evg, 0, sizeof(*evg))` without calling `libxl__ev_xswatch_init(&evg->watch)`, leaving `watch.slotnum == 0` and `watch.path == NULL`. Any `goto out` error before watch registration completes invokes `libxl__evdisable_disk_eject()` -> `libxl__ev_xswatch_deregister()` -> `xs_unwatch(xsh, NULL, token)` (`strlen(NULL)` `SIGSEGV` at `tools/libs/store/xs.c:1185`) and corrupts `CTX->watch_slots[0]`. Already tracked on `r44` (`X44-0219-04`, `XV-023`, including note on `EXP-U29-ver` Patch 0002).
5. **`X43-0067-05`** (`tools/libs/light/libxl_disk.c:1335`, `libxl__device_disk_find_local_path`): checks `disk->backend_domname != NULL` instead of `disk->backend_domid != LIBXL_TOOLSTACK_DOMID`, allowing driver-domain disks configured by numeric `backend_domid` to resolve dom0 local paths or read unsanitized driver-domain `<be_path>/physical-device-path` into QEMU `-drive` args (`libxl_dm.c:1912`); line `1366` also omits `guest_domid != INVALID_DOMID` on the `TAP` branch. Already tracked (`EXP-U29-04`, `DOCS-PROOFS-09-A2`).

## Scope Note Audit (`scope.tsv`)

- Class `G` matches the file's exposure in `libxl` (and `libxl_device_disk_getinfo` reading guest frontend status nodes), but three specifics in `scope.tsv`'s note need qualification for `r43` lines `1-1495`:
  1. Nothing in `libxl_disk.c:1-1495` reads `/local/domain/<dm>/device-model/<id>/`.
  2. QMP callbacks in `r43` (`cdrom_insert_*`) are rejected for stubdoms at `libxl_cdrom_insert:896` (and for PVH at `890`), so stubdom QMP replies do not reach `r43`'s `libxl_disk.c` (stubdom CD-ROM changing was added in `r44` by `a18b50614d`).
  3. Under Qubes 4.3 defaults, `libvirt`/`virtxend` and `qubesd` do not call `libxl_evenable_disk_eject()`, and `libvirt` sets `backend_domname` while HVM uses stubdomains, blocking default reach to `X43-0067-01..05`.

## Non-Security Code Notes (recorded in `LEDGER.tsv` / `CHECKLIST.md`)

- `device_disk_add:512`: return value of `libxl__device_generic_add()` is unchecked before `libxl__xs_transaction_commit()` (dom0-only error path).
- `libxl__disk_from_xenstore:593-599`: `colo-port` `xs_read()` buffer `tmp` is not freed (dom0-only `/libxl` path).
- `libxl_vdev_to_device_disk:769, 775`: early error returns omit `GC_FREE` (dom0-only path).
- `libxl_device_disk_getinfo:828-830`: `out:` frees `diskinfo->backend` without nulling it and omits `GC_FREE` (dom0-only `/libxl` path).

## Model Record (from session transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF43-0067--/2026-12-21T06-01-40-777Z_01a29731-00a9-7bfb-a1a1-b82efcb7a00c.jsonl`

- Source audit (all 24 functions + `LEDGER.tsv` / `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Bug-class audit pass (`CHECKLIST.md`, XSA-403 and patch `1002` checks): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Lead investigation, duplicate search, `r44` comparison, Qubes-default verification, and `xenidx.py` variant checks (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Ledger validation and final deliverables (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- Refusal fallbacks triggered: none (`61/61` assistant messages on `ai-gateway/gemini/gemini-4-neon`)
