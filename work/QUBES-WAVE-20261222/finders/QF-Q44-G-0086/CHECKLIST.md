# Whole-Chunk Bug-Class Sweep: Q44-G-0086

Chunk: `Q44-G-0086` (`r44`, class `G`, 252 lines, 6 functions across 5 shell scripts in `qubes-vmm-xen-stubdom-linux/rootfs/`). All 5 files are byte-identical in `r43` and `r44`.

## a. C memory & integer safety
- **Scope checked:** All 5 files in this chunk (`rootfs/init:1-218`, `rootfs/qemu-ifdown:1-6`, `rootfs/qemu-ifup:1-7`, `rootfs/qubes.SetAudioVM:1-19`, `rootfs/qubes.VMShell:1-2`) are BusyBox `ash` shell scripts (`CONFIG_SH_IS_ASH=y`, `CONFIG_ASH_BASH_COMPAT=y`, `CONFIG_FEATURE_SH_MATH_64=y` in `busybox/busybox.config`); there is no C code in this chunk.
- **Shell integer expressions checked:**
  - `rootfs/init:15`: `printf "%d\n" "$((2**30))" > /sys/module/xen_gntalloc/parameters/limit` evaluates to `1073741824` (fits in signed 32-bit/unsigned int; Xen hypervisor still bounds the stubdomain's `max_grant_frames`).
  - `rootfs/init:50` (`[ "$domid" -ge 0 ]`), `rootfs/init:131,139,142,157` (`[ $(...) -eq 1 ]`), and `rootfs/qubes.SetAudioVM:15` (`[ "$domid" -ge 0 ]`): under `set -e`, non-numeric values fail closed and abort the script/subshell rather than executing unintended branches.
  - Cross-chunk note: `rootfs/init:212` launches `vchan-socket-proxy` with `--verbose`, which enables the negative-precision `fprintf` path on `EAGAIN` in `helpers/vchan-socket-proxy.c` (chunk `Q44-G-0080`, previously documented as F3 in `audit/phase2/stubdom-virt.md`).
- **Result:** No C memory/integer defect in chunk `Q44-G-0086`.

## b. Shared memory & double-fetch
- **XenStore reads checked:** `rootfs/init:17` (`target`), `init:18` (`/local/domain/$domid/vm`), `init:21` (`$vm_path/image/dm-argv`), `init:105` (`target`), `init:176` (`device/console/2`), `init:181` (`device/console/1`), and `qemu-ifdown:6` (`xenstore-rm device/vif/0`). `target`, `/local/domain/$domid/vm`, and `$vm_path/image/dm-argv` are dom0-owned (`libxl`) and read-only to the stubdomain; the HVM guest cannot modify them.
- **Shared filesystem / IPC races inside stubdom checked:**
  - `rootfs/init:8,26-27,190-193` with `rootfs/gen:135` (`ln -s tmp "$rootfs_dir"/var`): `/tmp` (and `/var`) is shared writable tmpfs between UID-0 sandboxed QEMU (`# CONFIG_MULTIUSER is not set`) and unconfined stubdom processes (`qrexec-agent`, `pulseaudio`, `init`). Because `qrexec-agent` is started without `--no-fork-server` and no `qrexec-fork-server` runs, a compromised QEMU can bind `/var/run/qubes/qrexec-server.root.sock` and hijack dom0->stubdom RPC calls (**LEAD Q44-G-0086-04**).
  - `rootfs/init:151-161`: the `/proc/kmsg` draining subshell runs asynchronously in the background (`&`) without synchronization before `qemu` starts at `init:190`, creating a startup race in addition to failing to clear `/dev/kmsg` and `SYSLOG_ACTION_READ_ALL` (**LEAD Q44-G-0086-03**).
  - `rootfs/init:199-203`: `while [ ! -e /tmp/qemu.qmp ]` waits for QEMU to create its QMP socket before sending FD 4 via `add-fd`; runs during boot before the guest executes.
  - `rootfs/init:51-62`: PulseAudio listens on `/tmp/pa.sock` with `auth-anonymous=1`; only 6 minimal modules are compiled (`pulseaudio/patches/pulseaudio-minimal-vchan-sink.patch`), `fork()` is disabled (`ac_cv_func_fork=no`), and rootfs is read-only.
- **Result:** Two leads found (`Q44-G-0086-03`, `Q44-G-0086-04`).

## c. Path, filename & filesystem safety
- **Mounts checked (`rootfs/init:5-11`):** `/dev` (`devtmpfs`), `/sys` (`sysfs`), `/proc` (`proc`), `/tmp` and `/dev/shm` (`tmpfs`, `size=1m,nodev,noexec`), `/` remounted `ro`. Absence of `nosuid` has no effect because `# CONFIG_MULTIUSER is not set` in `linux/config/05-base:14` (single UID 0).
- **Block device mount checked (`rootfs/init:110-120`):** `mount /dev/xvdd /tmp/boot -o ro` runs only when `$dm_args` contains a line matching `^-append` and `/dev/xvdd` is a block device. In Qubes (`qubes-core-admin/templates/libvirt/xen.xml:63-73,155` and `qubes/ext/block.py:49-50,494-497`), `<cmdline>` (and thus `-append`) is emitted only when `vm.kernel` is set, in which case `xvdd` in the stubdom is the dom0-created read-only boot ext2 image (`vmlinuz`/`initramfs`), not a guest-supplied CDROM (CDROMs only prefer `xvdd` when `vm.kernel` is empty).
- **FIFO/socket/symlink paths checked:** `/tmp/qmp/qemu.in`, `/tmp/qmp/qemu.out` (`init:121`), `/tmp/qemu.qmp` (`init:192,199,203,212`), `/tmp/pa.sock` (`init:49,52,57,165`, `qubes.SetAudioVM:8`), `/dev/mdev.log` (`init:28`), `/var/run/qubes` (`init:26`, symlinked to `/tmp/run/qubes` via `rootfs/gen:135` -> **LEAD Q44-G-0086-04**).
- **Result:** One lead (`Q44-G-0086-04`); `/dev/xvdd` mount and `/tmp` mounts verified safe against external untrusted inputs.

## d. Protocol framing & escaping
- **`dm-argv` newline framing (`rootfs/init:21,188-193`):** `xenstore-read` joins `dm-argv/*` entries with `\n`, and `IFS=$'\n'` re-splits them when invoking `qemu`. Empty arguments are dropped and embedded `\n` would split arguments (already documented as F8 in `audit/phase2/stubdom-virt.md`; both `qubes.FeaturesRequest` in `qubes/api/misc.py:69` and `admin.vm.feature.Set` in `qubes/api/admin.py:1552` forbid `\n`).
- **QMP JSON input/output (`rootfs/init:122-135,201-203`):**
  - Outgoing QMP messages at `init:123` and `init:201-202` are constant string literals with no variable interpolation.
  - Incoming QMP parsing at `init:131` (`echo "\\${line}" | grep -cim1 '"event": "DEVICE_DELETED", "data": {"device": "nic0",'`) prepends a literal backslash to prevent `echo` option parsing (`-e`/`-n`) and checks the integer match count. No shell metacharacter injection or command execution occurs.
- **`udhcpd` heredoc (`rootfs/init:86-98`):** Values come from `get_net_arg` on `-qubes-net:` (dom0-validated IPv4 addresses in `xen.xml:203-207`). Only if an untrusted caller had `admin.vm.feature.Set` and injected a second `-qubes-net:` token via `qemu-extra-args` could `get_net_arg` return a second line (breaking `udhcpd` startup; `admin.vm.feature.Set` forbids tabs/newlines and `g_strsplit` splits on space, preventing multi-token `notify_file <cmd>` directive injection).
- **Result:** No new exploitable protocol-framing flaw beyond the known F8 newline-framing note (`init:21`) and unanchored `ifname=` parsing (`init:139-140`, tracked in **LEAD Q44-G-0086-02**).

## e. Command & option injection (Shell/C/Python)
- **`rootfs/init:21`:** Unquoted `$(xenstore-list -p "$vm_path/image/dm-argv"|sort)` expands dom0-controlled XenStore key names (`000`, `001`, ...).
- **`rootfs/init:70-72` (`get_net_arg`):** Unquoted `$1` inside `sed -n 's/^.*[:,]'$1'=\([^,]\+\).*$/\1/p'`, safe because all 5 callers (`init:81-85`) pass hardcoded literals (`dns_0`, `dns_1`, `client_ip`, `netmask`, `gw`).
- **`rootfs/init:86`:** Unquoted `$net_gw` in `udhcpd -f -I $net_gw -` (normally a single validated IPv4 string from dom0 `vm.netvm.gateway`).
- **`rootfs/init:131`:** `"\\${line}"` quoted and backslash-prefixed; safe.
- **`rootfs/init:139-148` (`VIFNAME`):** **LEAD Q44-G-0086-02** — `grep -cim1 "ifname="` and `sed -n -e 's/^.*ifname=//p' | sed -n -e 's/,.*$//p'` are unanchored and match guest-controlled `boot-mode.kernelopts.*` inside `-append` (from `StandaloneVM`/`TemplateVM` via `qubes.FeaturesRequest`, charset `[A-Za-z0-9\-.,_= ]` per `qubes/api/misc.py:69`). Line 142 passes `"$VIFNAME"` to `grep -cim1 "$VIFNAME"` without `--`, enabling option injection into `grep` (e.g., `-v`, `-e`, `-f`), and line 147 passes `"$VIFNAME"` to `/etc/qemu-ifup "$VIFNAME"` (where `qemu-ifup:3-7` quotes `"$1"` everywhere, preventing shell command injection, though lacking `--` or interface-name validation).
- **`rootfs/init:157`:** `echo "$line" | grep -cim1 "Clearing kmsg buffer..."` — `/proc/kmsg` lines begin with `<N>` and pattern is constant.
- **`rootfs/init:188-195`:** `IFS=$'\n'` with `set -f` disables globbing while splitting `$dm_args $pa_args $usb_args $kernel` into `qemu` argv.
- **`rootfs/init:212`:** Unquoted `$device_model/qmp-vchan`; `target` is numeric guest domid from dom0 XenStore.
- **`rootfs/qemu-ifdown:3-6`:** Hardcoded `vif-0` and `device/vif/0`; `"$0 $*"` quoted; no injection.
- **`rootfs/qemu-ifup:3-7`:** All 5 uses of `"$1"` are double-quoted; no shell command injection.
- **`rootfs/qubes.SetAudioVM:6-19`:** `$domid` validated by `[ "$domid" -ge 0 ]` (under `set -e`) and quoted in `domid="$domid"`; `$module` iterates a hardcoded list; no injection.
- **`rootfs/qubes.VMShell:2`:** `exec /bin/sh` (`not-built`; commented out in `rootfs/gen:115`).
- **Result:** One lead (`Q44-G-0086-02`).

## f. Policy, authorization & state machine
- **qrexec target authorization for stubdom RPCs (`qubes.SetAudioVM`, `qubes.USBAttach`, `qubes.VMShell`):** Verified in `qubes-core-admin/qubes/api/internal.py:123-167` and `qubes-core-qrexec/qrexec/policy/parser.py:453` that `-dm` stubdomains are excluded from `system_info["domains"]`. Any VM-initiated qrexec request targeting `<vm>-dm` is rewritten to `@default` and cannot reach stubdom RPCs; only dom0 (`qrexec-client -d <vm>-dm`) can invoke them.
- **Stubdom `qrexec-agent` fork-server state (`rootfs/init:27`):** Starts `USER=root qrexec-agent &` without `--no-fork-server` (`-S`, supported in `qubes-core-qrexec/agent/qrexec-agent.c:996,1032`) and without starting `qrexec-fork-server`. Because `qrexec_cmd_use_fork_server()` (`libqrexec/exec.c:477-482`) returns true for `qubes.SetAudioVM` and `qubes.USBAttach`, a compromised QEMU sharing `/tmp` (`=/var`) can bind `/var/run/qubes/qrexec-server.root.sock` and hijack dom0->stubdom RPC calls (**LEAD Q44-G-0086-04**).
- **Dynamic `netvm` change state machine (`rootfs/init:24-30,74-103`, `qemu-ifdown:3-6`):** No vif hotplug handler exists (`mdev -d` is not even started in the standard image) and `qemu-ifdown` does not persist `nic0` deletion state; breaks network isolation on `netvm` change for HVMs using the emulated NIC (**LEAD Q44-G-0086-01**, known `QubesOS/qubes-issues#6829` / PR `#78`).
- **Dynamic `audiovm` change state machine (`rootfs/qubes.SetAudioVM:13`, `rootfs/init:56-62`):** When an HVM starts with `audiovm=None` (`domid=-1`), `init:56-62` does not load `module-vchan-sink`. Later setting `audiovm` calls `qubes.SetAudioVM+<xid>`, where line 13 `pactl unload-module module-vchan-sink` lacks `|| true` and aborts under `set -e`. This fails closed (no audio leak; functional bug only).
- **KASLR kmsg-clearing mitigation (`rootfs/init:151-161`):** Fails to clear `/dev/kmsg` or `SYSLOG_ACTION_READ_ALL` and runs asynchronously (**LEAD Q44-G-0086-03**).
- **Upstream `qubes-core-admin` policy context (outside chunk):** `85-admin-backup-restore.policy:18` grants `@tag:backup-restore-mgmt` wildcard `admin.vm.feature.Set *` on `@tag:backup-restore-in-progress` and `PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`) does not block `qemu-extra-args`, which would allow arbitrary QEMU flags in `xen.xml:191` -> `dm-argv` -> `init:190` during paranoid backup restore. Root cause is in `qubes-core-admin`, outside `Q44-G-0086`.
- **Result:** Leads `Q44-G-0086-01`, `Q44-G-0086-03`, `Q44-G-0086-04`.

## g. Network & firewall
- **Interface & bridge topology (`rootfs/init:74-103`, `rootfs/qemu-ifup:3-7`, `rootfs/qemu-ifdown:3-6`):**
  - `eth0` (MAC `fe:ff:ff:ff:ff:fe`, connected via `xen-netfront` to `vif<stubdom>.0` in NetVM/`sys-firewall`) and `$VIFNAME` (`vif<domid>.0-emu`, MAC `fe:ff:ff:ff:ff:fd`, connected to QEMU emulated NIC `nic0`) are bridged at Layer 2 into `br0` with no IP assigned on `eth0`, `$VIFNAME`, or `br0`.
  - Stubdom kernel (`linux/config/*`) compiles `CONFIG_BRIDGE=y`, `CONFIG_INET=y`, `CONFIG_PACKET=y`, `CONFIG_TUN=y`, `CONFIG_XEN_NETDEV_FRONTEND=y`, and does **not** compile `CONFIG_IPV6`, `CONFIG_NETFILTER`, `CONFIG_VLAN_8021Q`, or `CONFIG_BPF_SYSCALL`. STP is off by default on `br0`.
- **Direction 1 — Downstream guest (`$VIFNAME`) -> NetVM (`eth0`):**
  - `br0` forwards L2 frames transparently to `eth0`; IP/MAC anti-spoofing and firewall rules are enforced in `sys-firewall` on `vif<stubdom>.0` (`vif-route-qubes` + `qubes-firewall`).
  - When a running HVM without PV network drivers has its `netvm` changed to `None` or a different NetVM (e.g., `sys-whonix`), the stubdomain's `eth0` is not replaced/re-bridged (combined `libxl` + `rootfs/init:24-30,74-103` gap), so guest traffic continues leaving through the old NetVM (**LEAD Q44-G-0086-01**, known `QubesOS/qubes-issues#6829`, open PRs `qubes-vmm-xen#231` and `qubes-vmm-xen-stubdom-linux#78`).
  - Additionally, `udhcpd` (`init:86-98`) starts once at boot with the initial `net_gw` (`-I $net_gw` and `opt router $net_gw`) and is never reconfigured if `netvm` changes (routing still works via proxy-ARP on the new NetVM's `vif`, though DHCP retains the old gateway IP).
  - On PV driver load (`DEVICE_DELETED` for `nic0`), `init:131-132` invokes `qemu-ifdown`, unbinding `vif-0` and removing `device/vif/0`.
- **Direction 2 — Upstream NetVM (`eth0`) -> Stubdom / downstream guest (`br0` / `$VIFNAME`):**
  - Because `udhcpd` listens on `interface br0` (`init:86-98`), packets from `eth0` (NetVM) reach both the stubdom Linux bridge/IPv4/packet receive stack and `udhcpd` (BusyBox 1.38.0, single-IP pool `max_leases 1`, `lease_file /dev/null`, no TCP listeners). Kernel-level NetVM->stubdom parsing issues (e.g., CVE-2026-99805 priority VLAN untag depth) were previously audited in `AUDIT:exp-u31-2026-12-14` and live in the Linux kernel, outside this chunk.
  - Because `br0` is an L2 bridge with no L3 firewall inside stubdom, upstream NetVM spoofing into downstream guest conntrack flows is governed by the NetVM/ProxyVM firewall itself (the NetVM is already the network provider for the HVM).
- **IPv4/IPv6 symmetry & fail-open:** Stubdom kernel disables IPv6; if `eth0` is absent at boot (`netvm=None`), `init:74` skips creating `br0` and starting `udhcpd` (fail-closed at boot; fail-open only on live `netvm` switch away from an existing NetVM -> **LEAD Q44-G-0086-01**).
- **Result:** One lead (`Q44-G-0086-01`).

## h. Error paths & resource exhaustion
- **`rootfs/init:3` (`set -e`):** Errors in main boot path abort PID 1 / HVM boot (fail-closed, affects only that HVM).
- **`rootfs/init:126-135`:** Compromised QEMU flooding `/tmp/qmp/qemu.out` with huge lines or repeated `DEVICE_DELETED` events can exhaust stubdom memory/CPU (self-DoS of attacker's own stubdom only).
- **`rootfs/init:141-146`:** If `$VIFNAME` never matches `ip link` (e.g., guest-injected `ifname=nonexistent` via **LEAD Q44-G-0086-02**), the subshell polls `ip link` every 0.1 s indefinitely (stubdom-local CPU spin).
- **`rootfs/init:28`:** `touch /dev/mdev.log` causes BusyBox `mdev` to append debug logs to `/dev/mdev.log` in `devtmpfs` without rotation (bounded to stubdom RAM; requires uevent spam).
- **`rootfs/init:164-168`:** `while ! PULSE_SERVER=unix:/tmp/pa.sock pactl info` spins indefinitely if `pulseaudio` fails to start (fail-closed boot hang for that HVM).
- **`rootfs/qubes.SetAudioVM:10-13`:** Repeated calls attempt to reload null/always modules (`|| true`), and line 13 fails under `set -e` when `module-vchan-sink` was not initially loaded (`audiovm=None` at boot).
- **Result:** No cross-boundary persistent DoS affecting dom0 or other qubes.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-vmm-xen-stubdom-linux`, `rootfs/init`, `qemu-ifup`, `qemu-ifdown`, `qubes.SetAudioVM`, `qubes.VMShell`, `ifname=`, `kmsg`, `kaslr`, `udhcpd`, `6829`, `qrexec-agent`.
- **Checked historical records:**
  - `QubesOS/qubes-issues#6829` + open PRs `QubesOS/qubes-vmm-xen-stubdom-linux#78` (`[sec:mid] rootfs: bridge a vif that appears after boot`), `QubesOS/qubes-vmm-xen#231`, `QubesOS/qubes-core-admin#1029`: matches **LEAD Q44-G-0086-01** (still unmerged in both `r44` and `r43`).
  - `audit/phase2/stubdom-virt.md:114` (F8, `rootfs/init:21` newline framing drops empty args; dom0-controlled, held) and line 157 (unfiled 1-line observation on `rootfs/init:151-161` `/proc/kmsg` draining, expanded in **LEAD Q44-G-0086-03**).
  - `AUDIT:exp-u31-2026-12-14`: stubdom kernel networking/USBIP (CVE-2026-99805, CVE-2026-31607, CVE-2026-99057) and `udhcpd` 1.36.1; none in the 5 rootfs scripts.
  - `QSB-045`, `QSB-105`, `QSB-106`, `ADV:00a-HIGH-xen-ioreq-p2m-host-page-uaf`, `ADV:10-LOW`, `ADV:30-MEDIUM`, `ADV:38-MEDIUM`, `ADV:46-MEDIUM`, `ADV:61-MEDIUM`: no overlap with these 5 rootfs scripts.
- **New findings with no prior QSB, issue, PR, or tracker advisory:** **LEAD Q44-G-0086-02** (`init:139-148`) and **LEAD Q44-G-0086-04** (`init:27`).
