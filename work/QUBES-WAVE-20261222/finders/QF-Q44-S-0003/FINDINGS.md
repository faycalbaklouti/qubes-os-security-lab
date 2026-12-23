No leads

All bug-class sweeps for chunk `Q44-S-0003` (`qubes-gui-daemon/gui-daemon/qubes-localgroup.sh:1-3`, 1 function `<script-main>`) came back clean with respect to the Qubes OS cross-boundary threat model:

- **a. C memory & integer safety**: Clean (no C code in chunk; 3-line shell script).
- **b. Shared memory & double-fetch**: Clean (no vchan, Xen grant, X11 SHM, QubesDB, or XenStore reads; no guest-accessible TOCTOU).
- **c. Path, filename & filesystem safety**: Clean (hardcoded `/usr/bin/xhost` and `/dev/null` only; installed `0755 root:root`).
- **d. Protocol framing & escaping**: Clean (single static literal argument `+si:localgroup:qubes`).
- **e. Command & option injection**: Clean across trust boundaries (no variables, argv, stdin, globs, or guest-controlled environment reach `qubes-localgroup.sh:3`).
- **f. Policy, authorization & state machine**: Clean (runs locally during dom0/GuiVM X11 login; `si:localgroup:qubes` grants X11 Unix-socket access only to local processes in the already-trusted `qubes` group via `SO_PEERCRED`, unreachable from any guest qube, stubdom, USBVM, NetVM, or peer qube).
- **g. Network & firewall**: Clean (local X11 Unix socket ACL only; no network or firewall surface).
- **h. Error paths & resource exhaustion**: Clean (single login-time command; missing/failing `xhost` fails closed without weakening access control).
- **i. Historical QSB & duplicate check**: Clean (no matching QSBs or advisories in `history.tsv` or `ref/tracker/`; identical in `r43` and `r44`; `qubesidx.py callers` returned 0 hits).

### Non-security functional / portability note (out of threat model)

- `qubes-gui-daemon/gui-daemon/qubes-localgroup.sh:3` uses the bash redirection `>& /dev/null` under `#!/bin/sh` (previously flagged as ShellCheck `SC3021` in `ref/tracker/work/LHF-SWEEP-SH-RUST-20261217/raw/shellcheck/repos__qubes-gui-daemon.json:6`). While Fedora dom0 (`/bin/sh` -> `bash`) accepts it, POSIX `sh`/`dash` fails at runtime with `Syntax error: Bad fd number` (`>/dev/null 2>&1` is portable). Line 3 also checks `[ -x /usr/bin/xhost ]` but invokes unqualified `xhost` instead of `/usr/bin/xhost`. Neither issue is reachable from an untrusted qube or weakens isolation (a failed `xhost` call is fail-closed).
