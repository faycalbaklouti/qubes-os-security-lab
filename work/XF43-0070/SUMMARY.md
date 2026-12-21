# Summary: XF43-0070 (Chunk X43-0070)

- **Chunk:** `X43-0070` | tree `r43` | class `G` | `tools/libs/light/libxl_dm.c:1168-2634` (1,467 lines)
- **Counts:**
  - Functions: `12`
  - Clean: `11`
  - Lead: `1`
  - Unreachable: `0`
  - Not-built: `0`

## Leads by Confidence

- **Low trigger / Medium defect (1):**
  - `X43-0070-01` (`tools/libs/light/libxl_dm.c:1912`, `libxl__build_device_model_args_new`): calls `libxl__device_disk_find_local_path` without checking `backend_domid == LIBXL_TOOLSTACK_DOMID`, allowing a driver-domain-writable `physical-device-path` xenstore value to be interpolated unvalidated and unescaped into dom0 QEMU `-drive` arguments when `!is_stubdom`, `backend_domid != 0`, and `backend_domname == NULL`. Unreachable under default Qubes OS 4.3 (HVM uses Linux stubdom and libvirt populates `backend_domname`). **Duplicate of tracker `EXP-U29-04` (`work/EXP-U29-ver/SUMMARY.md`, `proofs/QubesOS__qubes-vmm-xen__libxl-detach-desync-and-parsers/README.md`) and `X44-0220-02` (`work/XV-023/VERIFY.md`).**

## Scope Reachability Verification

`scope.tsv` classifies `tools/libs/light/libxl_dm.c` as `G` (guest, stubdom, driver-domain xenstore reads, or QMP replies). Within lines `1168-2634` specifically, no function reads QMP replies, stubdom `device-model/<id>/` nodes, or guest-writable `/local/domain/<id>/` nodes (`/vm` and `/name` are dom0-owned read-only). Only the driver-domain `physical-device-path` read via `libxl_dm.c:1912 -> libxl_disk.c:1384` reaches untrusted data from this chunk.

## Model Record (from session transcript)

- **Source review, bug-class checklist, duplicate checks, and report authoring:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in `PI_SESSION_FILE`, no refusal fallbacks). No code or public prose was written or queued.
