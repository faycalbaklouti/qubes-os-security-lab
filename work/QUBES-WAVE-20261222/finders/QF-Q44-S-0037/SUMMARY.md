# Audit Summary — Chunk Q44-S-0037

- **Chunk:** `Q44-S-0037`
- **Tree:** `r44` (compared against `r43`: byte-for-byte identical)
- **Class:** `S` (`S12 qubes-desktop-linux-common`)
- **Scope:** `qubes-desktop-linux-common/tools/qvm-xkill:1-10` (10 lines, 1 function)
- **Model run:** `ai-gateway/gemini/gemini-4-carbon` (`thinking=high`; fallback after initial failure on `ai-gateway/gemini/gemini-4-neon` `thinking=xhigh`)

## Function Verdict Counts

| Metric | Count |
| --- | --- |
| Total functions | 1 |
| `clean` | 1 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **high:** 0 (none)
- **medium:** 0 (none)
- **low:** 0 (none)

## Key Audit Notes

- `<script-main>` (`qubes-desktop-linux-common/tools/qvm-xkill:3-10`) is an interactive dom0/GuiVM desktop utility (bound by default to `<Control><Alt>Escape` in `qubes-desktop-linux-xfce4`) with no qrexec RPC, `qubesd`, or untrusted VM entry point.
- It selects a window via `xdotool selectwindow`, verifies via `xprop -id "$ID" _QUBES_VMNAME | grep -q ' = '` that the window carries the `_QUBES_VMNAME` X11 property (set solely by `qubes-gui-daemon` `mkwindow()` in `qubes-gui-daemon/gui-daemon/xside.c:432-435` from trusted `-N <vmname>`), and only then invokes `xdotool windowkill "$ID"` (`XKillClient`) to terminate the offending VM's `qubes-guid` X11 client connection.
- Non-security packaging note (outside chunk file): `rpm_spec/desktop-linux-common.spec.in:22-23` declares `Requires: xdotool` and `Requires: xprop`, while `debian/control:19-26` omits `xdotool` and `x11-utils`; under `set -e`, missing helpers fail closed (exit 127) without risking dom0/GuiVM windows.
