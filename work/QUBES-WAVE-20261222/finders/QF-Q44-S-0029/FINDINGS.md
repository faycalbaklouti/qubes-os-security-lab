No leads

All 13 lines (1 function: `<script-main>`, lines 3-13) of `qubes-core-agent-linux/network/show-hide-nm-applet.sh` were reviewed in source order together with its autostart caller (`network/show-hide-nm-applet.desktop`, `app-menu/qubes-session-autostart`, `qubesagent/xdg.py`), sourced helper (`init/functions:qsvc`), and service-flag producer (`vm-systemd/qubes-sysinit.sh`). The script is an in-VM desktop autostart wrapper that takes no untrusted cross-boundary input.

Why each bug-class sweep came back clean:
- **a. C memory & integer safety:** Pure POSIX `/bin/sh` script; no C memory operations or untrusted length/allocation math.
- **b. Shared memory & double-fetch:** No vchan, Xen grant, X11 SHM, or guest-controlled QubesDB reads; `qsvc network-manager` reads only root-owned `/var/run/qubes-service-environment` and `/var/run/qubes-service/network-manager` populated from trusted dom0 QubesDB state.
- **c. Path, filename & filesystem safety:** Uses only hardcoded root-owned paths (`/usr/lib/qubes/init/functions`, `/var/run/qubes-service/network-manager`), quotes `"$1"` in `qsvc`, and creates no temporary files.
- **d. Protocol framing & escaping:** Performs no parsing, escaping, or framing; `show-hide-nm-applet.desktop` passes no arguments and `gsettings` takes static literals.
- **e. Command & option injection:** All commands and arguments are static literals; `argv` and `stdin` are ignored; `PATH` and session environment belong to the same local VM desktop user. Both `show-hide-nm-applet.sh` and `init/functions` pass `dash -n` and `sh -n`.
- **f. Policy, authorization & state machine:** Not a cross-boundary policy or authorization component; `qsvc network-manager` fails closed when the service flag is absent, and `autostart-dropins/nm-applet.desktop` disables the stock `nm-applet.desktop` under `X-QUBES`.
- **g. Network & firewall:** Configures no firewall, routing, interface, or DNS state and accepts no input from downstream or upstream qubes.
- **h. Error paths & resource exhaustion:** Exits `0` if `nm-applet` is absent, bounds `qsvc` waiting to 10 seconds, and cannot be triggered repeatedly across a trust boundary. (Calling `nm-applet` without `exec` on line 12 keeps one idle `/bin/sh` process per NetVM, which is purely intra-VM overhead with no security impact.)
- **i. Historical QSB & duplicate check:** No QSB or prior tracker finding involves `show-hide-nm-applet.sh`, `qubesidx.py` shows no cross-repo callers, and `r43` and `r44` are byte-identical.
