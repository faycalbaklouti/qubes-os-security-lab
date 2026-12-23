# Audit Summary: Q44-G-0007

- **Chunk:** `Q44-G-0007` (`r44`, class `G`, `qubes-gui-daemon/gui-daemon/xside.c:1-895`, 895 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0007 LEDGER.tsv` -> `OK Q44-G-0007 rows=18` (exit 0)

## Function Verdict Counts
- Total functions: 18
- `clean`: 17
- `lead`: 1
- `unreachable`: 0
- `not-built`: 0

## Leads Grouped by Confidence

### High
- None

### Medium
- `LEAD Q44-G-0007-01` (`qubes-gui-daemon/gui-daemon/xside.c:747`, `mkghandles`): Missing `O_CLOEXEC` on `g->inter_appviewer_lock_fd` (`/run/qubes/appviewer.lock`) leaks the exclusive `flock` open file description across `fork`/`exec` into `qrexec-client` / `qrexec-client-vm`, causing a guest-stalled clipboard RPC (or GuiVM policy prompt) to keep all other qubes' `qubes-guid` processes and `qui-clipboard` deadlocked even after the offending `qubes-guid` is killed or crashes. Present identically in `r43`.

### Low
- None

## Notable Non-Security Findings (Recorded in CHECKLIST.md)
- `qubes_get_all_atom_properties` (`xside.c:640-665`): reliability infinite-loop bugs on >10-atom property growth race and unchecked `act_type != XA_ATOM` / `act_fmt != 32` (not guest-triggerable under Qubes OS defaults).
- `mkwindow` (`xside.c:398-400,427-429`): 4-byte fields `&g->pid` (`pid_t`) and `&g->label_color_rgb` (`uint32_t`) passed to `XChangeProperty(..., format=32, ...)` expecting `long *` (intra-struct 4-byte overreads inside static `ghandles`; no cross-boundary security impact on little-endian x86_64).
- `update_work_area` (`xside.c:508-515`): known dom0-only crash on short `_NET_WORKAREA` (already tracked in `ADV:47` / `QubesOS/qubes-gui-daemon#196`).
