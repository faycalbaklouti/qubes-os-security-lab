# Bug-Class Sweep Checklist: Q44-G-0143

Chunk: `Q44-G-0143` (`r44`, class `G`, 7 lines, 1 function)
Target file: `qubes-core-agent-linux/app-menu/qubes-desktop-run:1-7` (identical in `r43`, `r43-delta.tsv`: `+0/-0`).

## Scope & Reachability Summary

`qubes-core-agent-linux/app-menu/qubes-desktop-run` is a 7-line Python 3 wrapper installed in Linux guest VMs at `/usr/bin/qubes-desktop-run` (`app-menu/Makefile:14`, `rpm_spec/core-agent.spec.in:1030`, `debian/qubes-core-agent.install:149`) with normal non-setuid permissions (`0755`). Its entire body is:

```python
#!/usr/bin/python3

from qubesagent.xdg import launch
import sys

if __name__ == '__main__':
    launch(*sys.argv[1:])
```

Caller trace across `r44` (via `qubesidx.py` and full-tree `grep`):
- `qubes-core-agent-linux/qubes-rpc/qubes.GetAppmenus:57` emits `Exec=qubes-desktop-run <file>` for legacy appmenu sync.
- `qubes-desktop-linux-common/qubesappmenus/receive.py:259-275` only uses the `Exec` line when a VM has the non-default `appmenus-legacy` feature enabled (lines 294-295); by default it generates `Exec=qvm-run -q -a --service -- %VMNAME% qubes.StartApp+<name>`. Even with `appmenus-legacy` enabled, `dom0` runs `qvm-run` into the target VM to execute `qubes-desktop-run` inside that same VM (so any VM-supplied `Exec` value is validated by `fields_regexp["Exec"]` at `receive.py:67`, `shlex.quote`d at `receive.py:261,264`, and executed back inside the originating VM—no trust boundary is crossed into dom0 or another qube).
- `qubes-core-admin/qubes/tests/integ/vm_qrexec_gui.py:202` calls `self.testvm1.run("qubes-desktop-run ...")` from dom0 integration tests.
- No qrexec RPC handler (`qubes.StartApp`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes-open`) calls `qubes-desktop-run`; `qubes.StartApp` imports `qubesagent.xdg.launch` directly (`qubes-rpc/qubes.StartApp:7,50`), which is audited in separate chunks (`Q44-G-0152`, `Q44-G-0160`).

## Whole-Chunk Bug-Class Sweep

### a. C memory & integer safety
- Checked: `app-menu/qubes-desktop-run:1-7`.
- Findings: None. Pure Python script with no C code, buffers, pointers, or integer arithmetic.

### b. Shared memory & double-fetch
- Checked: `app-menu/qubes-desktop-run:1-7`.
- Findings: None. Does not access vchan, Xen grant tables, X11 SHM, QubesDB, or XenStore directly.

### c. Path, filename & filesystem safety
- Checked: `app-menu/qubes-desktop-run:1-7` (and checked callee `qubesagent/xdg.py:15-48,83-145` for context).
- Findings: None in this chunk. Line 7 passes `sys.argv[1:]` directly to `qubesagent.xdg.launch()`. Because `qubes-desktop-run` runs unprivileged inside the guest VM as the VM user (not setuid, not a cross-qube RPC endpoint), any file path passed on the command line comes either from trusted dom0 or from the local VM user (same trust domain).

### d. Protocol framing & escaping
- Checked: `app-menu/qubes-desktop-run:1-7`, `qubes-rpc/qubes.GetAppmenus:57`, `qubesappmenus/receive.py:67,259-275`.
- Findings: None in `qubes-desktop-run`. It does not parse or emit protocol frames or desktop-file templates; it forwards `sys.argv[1:]` verbatim to `launch()`.

### e. Command & option injection (Shell/C/Python)
- Checked: `app-menu/qubes-desktop-run:1-7`, shebang `#!/usr/bin/python3` (line 1), `launch(*sys.argv[1:])` (line 7).
- Findings: None. Uses `#!/usr/bin/python3` (absolute path, not `env`), invokes no shell (`system`/`popen`/`subprocess`), and passes `sys.argv[1:]` as positional Python arguments to `launch()`. Note: passing zero arguments raises `TypeError` (`launch()` missing required `filename_or_entry`), which is purely a local CLI usage error with no security impact. Note also that `#!/usr/bin/python3` without `-P`/`-I` allows `sys.path[0]` / `PYTHONPATH` control only by a caller already executing inside the same VM (intra-VM, no privilege boundary crossed because `qubes-desktop-run` is neither setuid nor a cross-qube RPC handler).

### f. Policy, authorization & state machine
- Checked: `app-menu/qubes-desktop-run:1-7`, `qubes-core-admin/qubes-rpc-policy/90-default.policy:59-60,81-136`.
- Findings: None. `qubes-desktop-run` is not registered under `/etc/qubes-rpc/`, does not perform policy/authorization decisions, and cannot be invoked directly by an untrusted peer qube via default qrexec policies (`qubes.VMShell`/`qubes.VMExec`/`qubes.VMExecGUI` are `deny` for `@anyvm -> @anyvm` and only `allow` for `@anyvm -> @dispvm` where the caller creates a fresh disposable for its own use).

### g. Network & firewall
- Checked: `app-menu/qubes-desktop-run:1-7`.
- Findings: None. No network, socket, DNS, firewall, or proxy interaction.

### h. Error paths & resource exhaustion
- Checked: `app-menu/qubes-desktop-run:1-7`.
- Findings: None across a trust boundary. Missing or invalid arguments raise unhandled Python exceptions (`TypeError` on 0 args, `AttributeError` in `xdg.py` if `make_launcher` returns `None`) within the caller's own VM user session without leaking locks, grants, or affecting higher-trust domains.

### i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/`, `/srv/lanes/qubeswave/ref/tracker/advisories/`, `/srv/lanes/qubeswave/ref/tracker/docs/`, and `qubesidx.py` (`similar` / `query` / `callers` / `callees`).
- Findings: No QSBs or prior tracker advisories target `app-menu/qubes-desktop-run`. Related historical items in adjacent components (`ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` on `qubes.StartApp`, `ADV:21-LOW-dom0-appicons-path-traversal` on `qubesappmenus`, `ADV:12-LOW-backup-restore-gpt-and-salt-update-error-handling` on `qubes.GetAppmenus`, and `qubes-core-agent-linux#715` on `qubes-open`) do not involve `qubes-desktop-run`. `r43` and `r44` are byte-for-byte identical.
