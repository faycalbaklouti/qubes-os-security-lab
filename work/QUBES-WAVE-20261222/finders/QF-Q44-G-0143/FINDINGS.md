No leads

All bug-class sweeps over `qubes-core-agent-linux/app-menu/qubes-desktop-run:1-7` (`Q44-G-0143`, identical in `r43` and `r44`) came back clean:

- **Trust-boundary reachability:** `qubes-desktop-run` is a 7-line unprivileged Python 3 CLI wrapper installed only in guest VMs (`/usr/bin/qubes-desktop-run`) that forwards `sys.argv[1:]` to `qubesagent.xdg.launch()`. It is not a qrexec RPC handler, not installed in dom0, and not reachable from untrusted peer qubes under default Qubes OS policies. Its legacy appmenu caller (`qubesappmenus/receive.py:260-264`, gated behind the non-default `appmenus-legacy` feature) executes it from trusted dom0 back inside the target VM itself.
- **a. C memory & integer safety:** Clean; pure Python script with no native memory operations or integer math.
- **b. Shared memory & double-fetch:** Clean; no vchan, grant-table, X11 SHM, QubesDB, or XenStore access.
- **c. Path, filename & filesystem safety:** Clean; no path manipulation in the file, and any argument path comes from trusted dom0 or the same VM user.
- **d. Protocol framing & escaping:** Clean; no parsing, formatting, or escaping performed.
- **e. Command & option injection:** Clean; uses absolute `#!/usr/bin/python3`, spawns no shell, and forwards positional `sys.argv[1:]` directly to `launch()`.
- **f. Policy, authorization & state machine:** Clean; performs no authorization checks and is not exposed via qrexec RPC.
- **g. Network & firewall:** Clean; no network or firewall functionality.
- **h. Error paths & resource exhaustion:** Clean; unhandled exceptions on bad CLI arguments affect only the invoking VM user process.
- **i. Historical QSB & duplicate check:** Clean; no QSBs or tracker advisories implicate `app-menu/qubes-desktop-run`, and `r43` matches `r44` identically.
