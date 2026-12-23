# Bug-Class Sweep Checklist: Q44-S-0029

Chunk: `Q44-S-0029` (`r44`, class `S`, 13 lines, 1 function)
Target file: `qubes-core-agent-linux/network/show-hide-nm-applet.sh:1-13`
Comparison (`r43`): byte-identical (`r43-delta.tsv:297`, verified with `diff -u`).
Scope classification (`scope.tsv:474`): `S11` in-VM desktop convenience wrapper.

## a. C memory & integer safety
- Checked: `qubes-core-agent-linux/network/show-hide-nm-applet.sh:1-13`.
- Findings: Clean (not applicable). The chunk is a 13-line POSIX `/bin/sh` script with no C code, buffer handling, or allocation/length math. The only arithmetic reached via sourced code is `count=$(( count - 1 ))` in `qubes-core-agent-linux/init/functions:20`, bounded from `100` down to `0`.

## b. Shared memory & double-fetch
- Checked: `show-hide-nm-applet.sh:7,10`, `qubes-core-agent-linux/init/functions:7-23`, `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh:66-85`.
- Findings: Clean. No Xen grant rings, vchan rings, X11 SHM, or direct QubesDB double-fetches occur. `qsvc network-manager` (`init/functions:13-22`) polls root-owned `/var/run/qubes-service-environment` and checks `[ -e /var/run/qubes-service/"$1" ]` against root-owned `/var/run/qubes-service/network-manager`, created by `qubes-sysinit.sh` from trusted dom0 QubesDB entries (`/qubes-vm-type` and `/qubes-service/*`). No untrusted qube or remote peer can modify these files.

## c. Path, filename & filesystem safety
- Checked: `show-hide-nm-applet.sh:7,10`, `init/functions:14,22`, `qubes-core-agent-linux/Makefile:276-278`, `rpm_spec/core-agent.spec.in:1195,1200`, `debian/qubes-core-agent-network-manager.install:3,8`.
- Findings: Clean. Line 7 sources the hardcoded root-owned path `/usr/lib/qubes/init/functions`. Line 10 passes the hardcoded literal `network-manager` to `qsvc`, which quotes `"$1"` in `[ -e /var/run/qubes-service/"$1" ]` (`init/functions:22`). The script creates no temporary files, follows no attacker-controlled paths or symlinks, and is installed root-owned with mode `0755` (`0644` for its `/etc/xdg/autostart/00-qubes-show-hide-nm-applet.desktop` entry).

## d. Protocol framing & escaping
- Checked: `show-hide-nm-applet.sh:1-13`, `qubes-core-agent-linux/network/show-hide-nm-applet.desktop:1-8`, `qubes-core-agent-linux/app-menu/qubes-session-autostart:69-107`, `qubes-core-agent-linux/qubesagent/xdg.py:86-143`.
- Findings: Clean. The script performs no protocol framing, escaping, XML/desktop-file generation, regex matching, or glob expansion. Its `.desktop` file uses static `Exec=/usr/lib/qubes/show-hide-nm-applet.sh` (no `%f`/`%u` placeholders) and `OnlyShowIn=X-QUBES;`. Line 11 invokes `gsettings set org.gnome.nm-applet show-applet true` with static arguments only.

## e. Command & option injection (Shell/C/Python)
- Checked: `show-hide-nm-applet.sh:1-13`, `init/functions:1-255` (also tested with `dash -n`, `sh -n`, `shellcheck`, and `dash -c '. .../init/functions && type qsvc'`).
- Findings: Clean. Every command and argument (`command -v nm-applet`, `. /usr/lib/qubes/init/functions`, `qsvc network-manager`, `gsettings set org.gnome.nm-applet show-applet true`, `nm-applet`) is hardcoded. Positional parameters (`$@`/`$1`) and `stdin` are never read, and sourcing `init/functions` runs only two constant variable assignments (`init/functions:4-5`) and function definitions. Although `nm-applet`, `gsettings`, and `sleep` resolve via `PATH`, the script executes strictly inside the guest VM's own desktop user session (`qubes-session-autostart`), where `PATH` is already owned by the same trust domain and no external qube can inject environment variables.

## f. Policy, authorization & state machine
- Checked: `show-hide-nm-applet.sh:10-13`, `init/functions:7-23`, `qubes-core-agent-linux/autostart-dropins/nm-applet.desktop:1-2`, `qubes-core-agent-linux/network/show-hide-nm-applet.desktop:1-8`, `vm-systemd/qubes-sysinit.sh:9,66-85`.
- Findings: Clean. Not part of qrexec policy, `qubesd` admin API, dom0, or GuiVM authorization. `autostart-dropins/nm-applet.desktop:2` disables the default `nm-applet.desktop` under `X-QUBES`, while `00-qubes-show-hide-nm-applet.desktop` delegates startup to `show-hide-nm-applet.sh`. `qsvc network-manager` fails closed if `qubes-sysinit` has not created `/var/run/qubes-service/network-manager` (including after the 10-second timeout on `/var/run/qubes-service-environment`).

## g. Network & firewall
- Checked: `show-hide-nm-applet.sh:1-13`, `vm-systemd/qubes-sysinit.sh:9`, `qubes-core-agent-linux/Makefile:267-278`.
- Findings: Clean. Despite living under `network/`, the script touches no nftables/iptables rules, network interfaces (`vif+`), routing tables, DNS, conntrack state, or proxies. Neither downstream AppVMs nor upstream NetVMs can supply input to it.

## h. Error paths & resource exhaustion
- Checked: `show-hide-nm-applet.sh:3,7,10-13`, `init/functions:13-22`.
- Findings: Clean. Missing `nm-applet` exits `0` immediately (line 3). `qsvc` caps its startup wait at 100 x 0.1 s = 10 s (`init/functions:13-21`). A `gsettings` error on line 11 does not prevent `nm-applet` from starting on line 12 (no `set -e`). Non-security observation: line 12 calls `nm-applet` without `exec`, leaving one idle `/bin/sh` parent process in VMs with `network-manager` enabled; this is purely intra-VM and has no cross-boundary security or DoS impact.

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `qubesidx.py` (`callers`, `callees`, `similar`, `query`), and `r43` vs `r44` diff.
- Findings: Clean. No QSB or prior tracker advisory applies to `show-hide-nm-applet.sh`. `qubesidx.py callers` confirmed no cross-repo callers; `callees` returned only `init` (line 7) and `qsvc` (line 10). The file is identical in `r43` and `r44`.
