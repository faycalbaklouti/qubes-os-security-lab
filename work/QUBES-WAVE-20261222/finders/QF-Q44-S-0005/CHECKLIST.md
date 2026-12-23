# Second-Pass Bug-Class Sweep — Chunk Q44-S-0005

- **Chunk**: `Q44-S-0005` (`r44`, class `S`, 9 lines, 1 function)
- **File**: `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:1-9` (`<script-main>` lines 3–9, 188 bytes, mode `0755`, identical in `r43`)
- **Static checks**: `sh -n`, `bash -n`, and `shellcheck -s sh` all pass with exit code `0` and zero warnings.

## a. C memory & integer safety
- **Checked**: `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:1-9`.
- **Result**: Clean (N/A). The chunk is a 9-line POSIX `/bin/sh` script with no C/C++ code, no native memory allocations, no pointer arithmetic, no format strings, and no binary I/O.

## b. Shared memory & double-fetch
- **Checked**: Filesystem existence checks at `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:3-4` (`test -f /var/run/qubes-service/guivm` and `test -f /etc/qubes-release`), plus their producers in `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh:21,70-80` and `qubes-core-admin/qubes/ext/services.py:88-106`.
- **Result**: Clean. No Xen grant rings, X11 SHM segments, or vchan buffers are touched. Both probed paths live in root-owned `0755` directories (`/run/qubes-service` created by root in `qubes-sysinit.sh:21` and `/etc` owned by root) and are only written by root during boot or package installation. No untrusted qube or unprivileged user can modify either path in dom0 or a GuiVM, so there is no cross-boundary TOCTOU/double-fetch vector.

## c. Path, filename & filesystem safety
- **Checked**: Hardcoded paths at `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:3-4`; installation targets and modes in `qubes-core-qrexec/Makefile:36-44`, `qubes-core-qrexec/rpm_spec/qubes-qrexec.spec.in:141-152`, and `qubes-core-qrexec/debian/qubes-core-qrexec.install:6,16,25`.
- **Result**: Clean. The script uses only two hardcoded absolute paths (`/var/run/qubes-service/guivm` and `/etc/qubes-release`), creates no temporary files, writes nothing to disk, and performs no user-supplied path manipulation. Installation permissions are `0755 root:root` for `/usr/lib/qubes/qrexec-policy-agent-autostart` and `0644 root:root` for `/etc/xdg/autostart/qrexec-policy-agent.desktop`.

## d. Protocol framing & escaping
- **Checked**: `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:1-9`, `qubes-core-qrexec/Makefile:39-40`, `qubes-core-qrexec/policy-agent-extra/qrexec-policy-agent.desktop:1-7`, and `qubes-core-qrexec/qrexec/server.py:45-78`.
- **Result**: Clean. The script neither parses nor generates any IPC/qrexec/JSON/XML/X11/desktop protocol messages. The qrexec RPC entries `/etc/qubes-rpc/policy.Ask` and `/etc/qubes-rpc/policy.Notify` are symlinks directly to `/var/run/qubes/policy-agent.sock` (`Makefile:39-40`), not to this autostart wrapper.

## e. Command & option injection (Shell/C/Python)
- **Checked**: `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:1-9` (bytes verified via Python `repr`, `sh -n`, `bash -n`, `shellcheck -s sh`), caller `qubes-core-qrexec/policy-agent-extra/qrexec-policy-agent.desktop:5`, and callee `qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:673-697`.
- **Result**: Clean.
  - No unquoted variable expansions, command substitutions, `eval`, globs, or dynamic shell strings appear anywhere in lines 1–9.
  - Line 9 (`exec qrexec-policy-agent "$@"`) properly double-quotes `"$@"`, preserving argument boundaries without word splitting or pathname expansion; the desktop caller passes zero arguments (`Exec=/usr/lib/qubes/qrexec-policy-agent-autostart`).
  - Line 9 resolves `qrexec-policy-agent` via `PATH` rather than `/usr/bin/qrexec-policy-agent`. Because the script runs unprivileged as the local desktop user inside dom0 or GuiVM (never setuid, never invoked by an untrusted qube or cross-domain RPC), `PATH` is controlled exclusively by the same dom0/GuiVM desktop user; this poses no cross-boundary security issue.

## f. Policy, authorization & state machine
- **Checked**: Guard condition at `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:3-7`, QubesDB service provisioning in `qubes-core-admin/qubes/ext/services.py:88-106,237-272`, `qubes-core-admin/qubes/ext/gui.py:189-208`, and policy prompt dispatch in `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:103-163`.
- **Result**: Clean.
  - Verified all four truth-table combinations of `if ! test -f /var/run/qubes-service/guivm && ! test -f /etc/qubes-release; then` under POSIX `sh`: the script exits `0` if and only if neither marker file exists, and executes `qrexec-policy-agent` when in a GuiVM (`/var/run/qubes-service/guivm`) or dom0 (`/etc/qubes-release`).
  - `/var/run/qubes-service/guivm` is derived from dom0-only `service.guivm` features written to QubesDB `/qubes-service/guivm` (`services.py:105-106`), not from guest-requestable `supported-service.*` features.
  - Even if root inside a compromised non-GuiVM AppVM forged either marker file to let this script start `qrexec-policy-agent`, that affects only the compromised AppVM itself: dom0's `qrexec_policy_exec.py:103-107,153-163` dispatches `policy.Ask` and `policy.Notify` exclusively to the source VM's dom0-configured `guivm`.

## g. Network & firewall
- **Checked**: `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:1-9`.
- **Result**: Clean (N/A). The script performs no networking, interface, routing, firewall, DNS, or proxy operations.

## h. Error paths & resource exhaustion
- **Checked**: `qubes-core-qrexec/lib/qrexec-policy-agent-autostart:3-9`.
- **Result**: Clean. In non-GuiVM/non-dom0 domains the script prints one static line and exits `0` immediately; in dom0/GuiVM line 9 uses `exec` to replace the shell process in place (zero lingering wrapper process, no loops, no allocated resources or file descriptors held open). No untrusted qube can trigger execution of this script.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `/srv/lanes/qubeswave/r43-delta.tsv`, and direct `diff -ru` between `r43` and `r44` for `qubes-core-qrexec/lib/` and `qubes-core-qrexec/policy-agent-extra/`.
- **Result**: Clean. No historical QSB, tracker advisory, or prior submission identifies any defect in `lib/qrexec-policy-agent-autostart` (prior `policy-agent` findings `ADV:90` and `ADV:91` concern Xfce/KDE window-stacking over `qrexec_policy_agent.py` prompts, and `qubes-core-qrexec#260`/`qubes-issues#11367` concern `policy-exec` target lists). `r43` and `r44` are byte-for-byte identical.
