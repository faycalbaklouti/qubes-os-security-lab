# Audit Summary: Q44-G-0011

- **Chunk:** `Q44-G-0011` (`r44`, class `G`, `qubes-gui-daemon/gui-daemon/xside.c:3447-4274`, 828 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0011 LEDGER.tsv` -> `OK Q44-G-0011 rows=20` (exit 0)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 20
- **clean:** 14
- **lead:** 6 (`should_keep_on_top`, `restack_windows`, `handle_map`, `qubes_xcb_send_xen_fd`, `handle_mfndump`, `handle_window_dump`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md` — 4 distinct leads)

### High Confidence (4)
- **LEAD Q44-G-0011-01** (`qubes-gui-daemon/gui-daemon/xside.c:3973`, **NEW**, also in `r43`): Unbounded per-qube `MSG_WINDOW_DUMP` grant mappings (`handle_window_dump` + `qubes_xcb_send_xen_fd`) exhaust dom0/GuiVM global `xen-gntdev`/Xen maptrack capacity (crashing peer qubes' `qubes-guid` at `xside.c:4020-4021` and breaking dom0 vchan/qrexec/blkback/netback), exhaust shared dom0 Xorg `vm.max_map_count`, and starve global `inter_appviewer_lock`.
- **LEAD Q44-G-0011-02** (`qubes-gui-daemon/gui-daemon/xside.c:4092`, **NEW**, also in `r43`): Deprecated `MSG_MFNDUMP` (`handle_mfndump` + `qubes_xcb_send_xen_fd`) remains enabled unconditionally in dom0 without per-qube limits, allowing any untrusted qube to bypass `gntdev`/maptrack via `xc_map_foreign_pages` (`/dev/xen/privcmd`) to OOM dom0 kernel page tables or exhaust dom0 Xorg `vm.max_map_count`.
- **LEAD Q44-G-0011-03** (`qubes-gui-daemon/gui-daemon/xside.c:3780`, **ALREADY REPORTED — unmerged PR `QubesOS/qubes-gui-daemon#201` / `ADV:43`**, also in `r43`): `restack_windows()` breaks upon seeing `vm_window` before checking lockers above it, causing `handle_map()` to call `XRaiseWindow()` above active screen lockers on remapped popups, and maps/draws popups before restacking.
- **LEAD Q44-G-0011-04** (`qubes-gui-daemon/gui-daemon/xside.c:3746`, **ALREADY REPORTED — unfixed in `QubesOS/qubes-gui-daemon#201` / `ADV:43` / `ADV:90` / `ADV:91` / `qubes-issues#6768`**, also in `r43`): `should_keep_on_top()` defaults solely to `xscreensaver` (omitting default `xfce4-screensaver`) and ignores non-override-redirect dom0 security prompts such as `qrexec-policy-agent`.

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.

## Notes on Verified Clean / Non-Security Items
- QSB-128 (`handle_map` post-map `do_shm_update`) and QSB-132 (`handle_unmap` calling `XWithdrawWindow` and preserving `map_request_pending` fail-closed) are intact in `r44`.
- Non-security hardening / minor functional items noted in `CHECKLIST.md`: `handle_wmname:3473,3499` (uninitialized `text_prop` / unchecked `Xutf8TextListToTextProperty`), `handle_wmhints:3584` (`width_inc`/`height_inc` allows `0`), `handle_wmflags:3730` (mapped `WINDOW_FLAG_DEMANDS_ATTENTION` unset ignored), and `restack_windows:3784,3790` (uninitialized `children_list` if `XQueryTree` fails).
