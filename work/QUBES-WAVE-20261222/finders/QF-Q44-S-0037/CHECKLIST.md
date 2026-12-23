# Whole-Chunk Bug-Class Sweep — Q44-S-0037 (`qubes-desktop-linux-common/tools/qvm-xkill:1-10`)

## a. C memory & integer safety
- **Checked:** `qubes-desktop-linux-common/tools/qvm-xkill:1-10` is a 10-line POSIX `/bin/sh` script with no C code, pointer arithmetic, manual buffer allocations, or length math. Checked how the X11 `Window` ID (`XID`) is formatted and consumed by helper binaries at `tools/qvm-xkill:5` (`xdotool selectwindow`), `tools/qvm-xkill:7` (`xprop -id "$ID" _QUBES_VMNAME`), and `tools/qvm-xkill:10` (`xdotool windowkill "$ID"`).
- **Findings:** Clean. `xdotool selectwindow` formats the 32-bit X11 `XID` (`unsigned long` in Xlib) as a decimal integer string, which `xprop -id` and `xdotool windowkill` parse back cleanly without cross-boundary truncation or memory safety risk.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked:** `qubes-desktop-linux-common/tools/qvm-xkill:5-10` performs three sequential X11 operations across separate helper invocations:
  1. `ID=$(xdotool selectwindow)` (`tools/qvm-xkill:5`),
  2. `xprop -id "$ID" _QUBES_VMNAME | grep -q ' = '` (`tools/qvm-xkill:7`),
  3. `xdotool windowkill "$ID"` (`tools/qvm-xkill:10`).
  Evaluated whether an untrusted VM performing rapid window create/destroy churn (the exact GUI DoS scenario described in `doc/tools/qvm-xkill.rst:18-20`) can exploit the race window between `selectwindow`, `xprop`, and `windowkill` to cause `XKillClient` to terminate a dom0/GuiVM X11 client instead of the VM's `qubes-guid`.
- **Findings:** Clean.
  - If the VM destroys `$ID` before `xprop` runs (`tools/qvm-xkill:7`), `xprop` encounters `BadWindow` on stderr and produces no `' = '` line on stdout, so `grep -q ' = '` exits 1 and `tools/qvm-xkill:8` aborts cleanly (`exit 1`).
  - In X11, high bits of every `XID` encode the X server's per-connection `resource-id-base` (client slot). All windows of a VM share its `qubes-guid` X11 client connection, while persistent dom0 X11 clients (`xfwm4`, `xfce4-panel`, `xfdesktop`, `xfce4-notifyd`, `qubes-qube-manager`) hold distinct persistent X11 client connections whose XID ranges are disjoint from `qubes-guid`'s XID base.
  - If the VM destroys `$ID` between `xprop` (`tools/qvm-xkill:7`) and `xdotool windowkill` (`tools/qvm-xkill:10`), Xorg either rejects the `KillClient` request with `BadValue` (if `$ID` is unallocated) or kills the owner of that XID range (`qubes-guid` itself if `qubes-guid` reused the sub-ID). Even if `qubes-guid` disconnects completely right after `xprop` (which already terminates `qubes-guid`), persistent dom0 desktop components do not reconnect onto `qubes-guid`'s freed client slot and allocate the exact 21-bit resource sub-ID within milliseconds (in fact `xdotool windowkill` itself is the next X11 client opening a display connection). No vchan, Xen grant, QubesDB, or XenStore double-fetch exists in this chunk.

## c. Path, filename & filesystem safety
- **Checked:** `qubes-desktop-linux-common/tools/qvm-xkill:1-10`, installation rules in `qubes-desktop-linux-common/Makefile:9` (`install -D -m755 tools/qvm-xkill $(DESTDIR)/usr/bin/qvm-xkill`), and `rpm_spec/desktop-linux-common.spec.in:93-94` (`%defattr(-,root,root,-)`, `%{_bindir}/qvm-xkill`).
- **Findings:** Clean. `qvm-xkill` does not open, read, write, or unlink any files or temporary paths, and `${0##*/}` (`tools/qvm-xkill:8`) is used strictly as a diagnostic prefix written to `stderr`. Installed permissions are `0755` `root:root`.

## d. Protocol framing & escaping
- **Checked:** Output parsing in `xprop -id "$ID" _QUBES_VMNAME | grep -q ' = '` (`tools/qvm-xkill:7`) and X11 property population in `qubes-gui-daemon/gui-daemon/xside.c:431-435,613,4809-4817`.
- **Findings:** Clean.
  - In `qubes-gui-daemon/gui-daemon/xside.c:432-435`, `mkwindow()` sets `_QUBES_VMNAME` (`XA_STRING`) on every VM window it creates from `g->vmname` (passed by dom0/GuiVM via `-N <vmname>`, validated non-empty at `xside.c:4917`, and restricted to valid VM name characters `[a-zA-Z0-9_-]+` by `qubes-core-admin`). No GUI protocol `MSG_*` handler lets a VM delete or alter `_QUBES_VMNAME` on its own windows or set `_QUBES_VMNAME` on any dom0 window.
  - When `_QUBES_VMNAME` exists on `$ID`, `xprop` prints `_QUBES_VMNAME(STRING) = "<vmname>"`, matching `grep -q ' = '`.
  - When `_QUBES_VMNAME` is absent (any native dom0/GuiVM window or root window), `xprop` prints `_QUBES_VMNAME:  not found.` (or `_QUBES_VMNAME:  no such atom on any window.`), neither of which contains `' = '`, so `grep -q ' = '` returns 1 and `qvm-xkill` refuses to kill the window (`tools/qvm-xkill:8`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every variable expansion and command invocation in `qubes-desktop-linux-common/tools/qvm-xkill:1-10`:
  - `#!/bin/sh` and `set -e` (`tools/qvm-xkill:1,3`),
  - `ID=$(xdotool selectwindow)` (`tools/qvm-xkill:5`),
  - `xprop -id "$ID" _QUBES_VMNAME | grep -q ' = '` (`tools/qvm-xkill:7`),
  - `{ echo "${0##*/}: Not killing dom0 window $ID" >&2; exit 1; }` (`tools/qvm-xkill:8`),
  - `xdotool windowkill "$ID"` (`tools/qvm-xkill:10`).
- **Findings:** Clean.
  - No `eval`, unquoted command arguments, or untrusted environment variables (`QREXEC_*` is unused because `qvm-xkill` is an interactive dom0/GuiVM user utility, not a qrexec handler; `PATH` and `$0` belong to the local dom0/GuiVM user session).
  - `$ID` comes from `xdotool selectwindow`, which emits only an unsigned decimal integer (never leading `-` or shell metacharacters), and `"$ID"` is quoted at `tools/qvm-xkill:7`, `tools/qvm-xkill:8`, and `tools/qvm-xkill:10`.

## f. Policy, authorization & state machine
- **Checked:** Cross-boundary reachability across all 7 Qubes OS threat-model boundaries (`guest -> dom0`, `guest -> GuiVM`, `guest -> VaultVM`, `USBVM -> dom0`, `AppVM -> NetVM`, `guest -> stubdom`, `cross-qube RPC`), including GuiVM and DispVM handling.
- **Findings:** Clean.
  - `qvm-xkill` is never exposed via `/etc/qubes-rpc/` or `qubesd`; it runs only when explicitly triggered by the interactive desktop user in dom0 or a GuiVM.
  - Works identically for AppVMs, ServiceVMs, TemplateVMs, and DispVMs (including unnamed/preloaded DispVMs and borderless/override-redirect VM windows) because `qubes-guid` sets `_QUBES_VMNAME` on all `mkwindow()` windows (`xside.c:372,432`), and `qubes-guid` never executes `XGrabPointer`/`XGrabKeyboard`/`XGrabServer` on behalf of a guest, so a misbehaving VM cannot block `xdotool selectwindow`'s pointer grab.

## g. Network & firewall
- **Checked:** `qubes-desktop-linux-common/tools/qvm-xkill:1-10`.
- **Findings:** Clean (no network sockets, interfaces, routing, DNS, conntrack, or firewall rules in this chunk).

## h. Error paths & resource exhaustion
- **Checked:** Failure modes at `tools/qvm-xkill:3-10` and packaging metadata (`rpm_spec/desktop-linux-common.spec.in:22-23` vs `debian/control:19-26`).
- **Findings:** Clean for security.
  - With `set -e` (`tools/qvm-xkill:3`), if `xdotool selectwindow` fails or is cancelled (e.g., pointer already grabbed by a dom0 menu/lockscreen or non-zero exit), the script exits immediately before reaching `xprop` or `xdotool windowkill`.
  - In `xprop -id "$ID" _QUBES_VMNAME | grep -q ' = ' || { ...; exit 1; }` (`tools/qvm-xkill:7-8`), POSIX `sh` suppresses `set -e` on the left side of `||` and enters the `{ ...; exit 1; }` block on any non-matching or failed `xprop` output, failing closed without calling `xdotool windowkill`.
  - Note (non-security packaging observation outside this chunk file): `rpm_spec/desktop-linux-common.spec.in:22-23` declares `Requires: xdotool` and `Requires: xprop`, whereas `debian/control:19-26` omits `xdotool` and `x11-utils`; if run in a minimal Debian environment lacking `xdotool` or `xprop`, `set -e` fails closed with exit code 127.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/r43-delta.tsv`, `/srv/lanes/qubeswave/trees/r43/qubes-desktop-linux-common/tools/qvm-xkill`, `/srv/lanes/qubeswave/ref/tracker/`, and `qubesidx.py similar`/`query`.
- **Findings:** Clean.
  - `history.tsv` entries for `qubes-desktop-linux-common` all concern `qubesappmenus` icon/desktop-file handling (`QubesOS/qubes-issues#11324`, `QubesOS/qubes-desktop-linux-common#83`, `QubesOS/qubes-desktop-linux-common#84`, `ADV:21-LOW-dom0-appicons-path-traversal`, `ADV:03-LOW-qubes-mcp-menu-items-dom0-png-retint`).
  - `r43` and `r44` versions of `tools/qvm-xkill` are byte-for-byte identical (10 lines). No historical QSBs or unaddressed variants exist in `qvm-xkill`.
