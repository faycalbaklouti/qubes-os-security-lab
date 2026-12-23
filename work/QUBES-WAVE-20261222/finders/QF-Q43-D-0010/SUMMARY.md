# Audit Summary — Chunk Q43-D-0010

- **Chunk**: `Q43-D-0010` (`tree: r43`, `class: R43D`)
- **Scope**: `qubes-gui-daemon/qubesguidaemon/mic.py:1-293` (293 lines)
- **Ledger Gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0010 LEDGER.tsv` -> `OK Q43-D-0010 rows=14` (exit code `0`)
- **Model Run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 14 |
| `clean` | 10 |
| `lead` | 4 |
| `unreachable` | 0 |
| `not-built` | 0 |

Functions marked `lead` in `LEDGER.tsv`:
- `MicDeviceExtension.on_device_list_attached_mic` (`mic.py:93-111`)
- `MicDeviceExtension.on_device_pre_attach_mic` (`mic.py:113-150`)
- `MicDeviceExtension.on_device_pre_detach_mic` (`mic.py:153-185`)
- `MicDeviceExtension.on_property_set` (`mic.py:196-233`)

## Leads Grouped by Confidence

Total leads in `FINDINGS.md`: **4** (4 `high`, 0 `medium`, 0 `low`).

### High Confidence (4)
1. **LEAD Q43-D-0010-01** (`qubes-gui-daemon/qubesguidaemon/mic.py:139`, mirrored at `174`) — Unbounded `run_service_for_stdio` without `DEVNULL` or timeout allows a compromised AudioVM (even offline `sys-audio` with `netvm=''`, self-opting in via `qubes.FeaturesRequest`) to OOM-kill or hang dom0 `qubesd`. **Status**: New (not in `history.tsv` or tracker); identical in `r44`.
2. **LEAD Q43-D-0010-02** (`qubes-gui-daemon/qubesguidaemon/mic.py:135`, mirrored at `170`) — `audiovm.features.check_with_netvm` lets a compromised NetVM of a networked AudioVM hijack microphone attach/detach into failing legacy RPCs, preventing detach. **Status**: Previously noted internally in `ref/tracker/work/LEFTOVER-XFAM-20261217/SUMMARY.md` (`bug:low`, not in `history.tsv`, not upstreamed); identical in `r44`.
3. **LEAD Q43-D-0010-03** (`qubes-gui-daemon/qubesguidaemon/mic.py:213`, plus `201-205,224`) — Untrusted AudioVM QubesDB poisoning raises `QubesVMError` in `property-set:audiovm`, aborting `audiovm`/`default_audiovm` revocation loops before `app.save()` (and interpolating unsanitized ASCII bytes into the error); additionally, a missing `return` after logging on halted `newvalue` crashes with `AttributeError` at `mic.py:224`. **Status**: New failure analysis (unsubmitted tracker patch `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch` incidentally removes both paths); identical in `r44`.
4. **LEAD Q43-D-0010-04** (`qubes-gui-daemon/qubesguidaemon/mic.py:106`, plus `196-227`) — Untrusted AudioVM QubesDB `/audio-input-config/<vm>` is trusted for attachment state and copied directly into `dom0` QubesDB on `audiovm` switch (bypassing consent and `devices_denied`), while missing `oldvalue` cleanup and missing `property-reset:audiovm` handling leave stale `"1"` in `dom0` QubesDB across unset/reset. **Status**: Known in `history.tsv` (`ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic`, `H03-04`, unsubmitted tracker patch); identical in `r44`.

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.

## Deliverables
- `LEDGER.tsv` (and `LEDGER.times`)
- `CHECKLIST.md`
- `FINDINGS.md`
- `SUMMARY.md`
- `STATUS`
