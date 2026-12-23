# Findings: Q44-G-0086

## LEAD Q44-G-0086-01 | qubes-vmm-xen-stubdom-linux/rootfs/init:74 | Missing vif hotplug handler breaks network isolation on HVM netvm change

- **Trust boundary & call chain:**
  - Boundary: `AppVM -> NetVM/ProxyVM` (network isolation enforcement when the user changes a running HVM's `netvm` to `None`, `sys-whonix`, or a VPN ProxyVM).
  - Call chain: user changes `netvm` on a running HVM -> `qubes-core-admin/qubes/vm/mix/net.py:630` (`NetVMMixin.on_property_set_netvm`) -> `detach_network()` (`net.py:455`) and `attach_network()` (`net.py:429`) -> libvirt `detachDevice`/`attachDevice` -> Xen `libxl` -> stubdomain `qubes-vmm-xen-stubdom-linux/rootfs/init:24-30,74-103` (and `rootfs/qemu-ifdown:3-6`).
- **Attacker control, vulnerable code, and root cause:**
  - Untrusted software inside a running HVM that uses the emulated NIC (no Xen PV network driver, e.g., Windows without QWT PV net driver or a guest that does not unplug `nic0`) controls its own network traffic.
  - Vulnerable code (`qubes-vmm-xen-stubdom-linux/rootfs/init:24-30,74-103`):
    ```sh
    if test -e /bin/qrexec-agent; then
        usb_args=$'-device\nnec-usb-xhci,id=xhci'
        mkdir -p /var/run/qubes
        USER=root qrexec-agent &
        touch /dev/mdev.log
        mdev -d
    fi
    ...
    if test -e /sys/class/net/eth0; then
        ip link set eth0 address fe:ff:ff:ff:ff:fe
        ip addr flush eth0
        ip link set eth0 up
        brctl addbr br0
        brctl addif br0 eth0
        ip link set br0 up
        net_dns_0=$(get_net_arg "dns_0")
        net_dns_1=$(get_net_arg "dns_1")
        net_client_ip=$(get_net_arg "client_ip")
        net_netmask=$(get_net_arg "netmask")
        net_gw=$(get_net_arg "gw")
        udhcpd -f -I $net_gw - <<EOC &
    ...
    ```
  - What goes wrong: `rootfs/init` only runs `mdev -d` in the `-full` image (not in the standard `qemu-stubdom-linux-rootfs`), has no `mdev.conf` rule for `eth*` hotplug, bridges `eth0` into `br0` only once at boot, and `rootfs/qemu-ifdown:3-6` does not record `nic0` deletion. Paired with `libxl` failing to detach/re-attach the stubdomain's `vif`, changing a running HVM's `netvm` to `None` or a different NetVM leaves emulated-NIC traffic exiting through the old NetVM; even with the `libxl` hotplug fix (`qubes-vmm-xen#231`), stock `rootfs/init` fails to bridge a hotplugged replacement `eth0` into `br0` (or drop it when `nic0` was unplugged). Additionally, `udhcpd` (`init:86-98`) keeps the boot-time `$net_gw` across `netvm` changes.
- **Preconditions & assumptions:**
  - Preconditions under Qubes OS defaults: a running HVM using the emulated network card (no PV network driver loaded, or guest keeps `nic0` plugged) and a live `netvm` change (`qvm-prefs <hvm> netvm none` or switching to another NetVM). Default stubdomain configuration otherwise.
  - Note: this defect spans both `qubes-vmm-xen` (`libxl` vif detach/attach on stubdom) and `qubes-vmm-xen-stubdom-linux` (`rootfs/init`, `rootfs/gen`, `rootfs/qemu-ifdown`).
- **Decisive verification observation:**
  - Start an HVM without PV network drivers connected to `netvm-a`, verify packets arrive in `netvm-a`, then change the running HVM's `netvm` to `none` (or `netvm-b`). With stock packages, packets continue arriving in `netvm-a` after `qvm-prefs` reports `none`/`netvm-b`; with both the `libxl` and stubdom hotplug fixes, packets stop immediately on `none` and arrive only in `netvm-b` on switch, while a PV-driver HVM that unplugged `nic0` does not leave a stale stubdom vif routed in `netvm-b`.
- **Duplicate check:**
  - **Already reported (unfixed in tree):** User-reported security issue `QubesOS/qubes-issues#6829`, with open companion PRs `QubesOS/qubes-vmm-xen-stubdom-linux#78` (`[sec:mid] rootfs: bridge a vif that appears after boot`), `QubesOS/qubes-vmm-xen#231`, and `QubesOS/qubes-core-admin#1029` recorded in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/`. Not yet merged into `r44` or `r43`.
- **Other tree (`r43`) status:**
  - Identical vulnerable code in `r43` (`diff -u trees/r43/.../rootfs/init trees/r44/.../rootfs/init` is empty).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes-vmm-xen-stubdom-linux/rootfs/init:<script-main>`: checked `qubes-vmm-xen-stubdom-linux/rootfs/gen` (confirms no `eth*` `mdev.conf` rule and no `mdev` in standard image), `qubes-linux-utils/dracut/simple/init.sh` (guest disk initramfs only, no vif bridging), `qubes-core-admin/linux/aux-tools/startup-misc.sh` (dom0 startup script, unrelated).
  - `qubesidx.py query --tree r44 -k 8 "bridge eth0 vif hotplug netvm change stubdom"`: top hits are `qubes-core-admin/qubes/vm/mix/net.py` (`on_property_set_netvm`, `on_property_pre_set_netvm`, `attach_network`, `detach_network`), confirming `qubesd` calls libvirt `detachDevice`/`attachDevice` on the guest domain without any stubdom notification path.
- **Confidence:** `high` — exact unpatched code confirmed in both `r44` and `r43`, and previously demonstrated live on bare-metal Qubes OS 4.3.2 in the tracker proof for PR #78.

---

## LEAD Q44-G-0086-02 | qubes-vmm-xen-stubdom-linux/rootfs/init:139 | Unanchored ifname= parsing matches guest boot-mode.kernelopts and injects grep options

- **Trust boundary & call chain:**
  - Boundary: `guest -> stubdom` (compromised `StandaloneVM` or `TemplateVM` running in HVM mode with a dom0 kernel injecting into stubdomain `rootfs/init` argument parsing).
  - Call chain: guest calls `qubes.FeaturesRequest` (`90-default.policy:25: qubes.FeaturesRequest * @anyvm dom0 allow`) -> `qubes-core-admin/qubes/api/misc.py:42-80` (`qubes_features_request`, allows charset `[A-Za-z0-9\-.,_= ]` at line 69) -> `qubes-core-admin/qubes/ext/core_features.py:123-186` (accepts `boot-mode.kernelopts.<mode>` and `boot-mode.active=<mode>` for any VM without a `template` attribute, i.e., `StandaloneVM` or `TemplateVM`) -> `qubes-core-admin/qubes/vm/qubesvm.py:1155-1170` (`bootmode_kernelopts`) -> `qubes-core-admin/templates/libvirt/xen.xml:63-73` (`<cmdline>...{{ vm.bootmode_kernelopts }}</cmdline>`) -> `libxl` writes `-append` and `<cmdline>` to `$vm_path/image/dm-argv/*` -> `qubes-vmm-xen-stubdom-linux/rootfs/init:21,139-148` -> `qubes-vmm-xen-stubdom-linux/rootfs/qemu-ifup:3-7`.
- **Attacker control, vulnerable code, and root cause:**
  - A compromised `StandaloneVM` or `TemplateVM` controls `boot-mode.kernelopts.<mode>` using any characters in `[A-Za-z0-9\-.,_= ]` (which includes `ifname=`, `-`, spaces, and `,`).
  - Vulnerable code (`qubes-vmm-xen-stubdom-linux/rootfs/init:137-149`):
    ```sh
    (
    set +x
    if [ $(echo "$dm_args" | grep -cim1 "ifname=") -eq 1 ]; then
        VIFNAME=$(echo "$dm_args" | sed -n -e 's/^.*ifname=//p' | sed -n -e 's/,.*$//p')
        while true; do
            if [ $(ip link | grep -cim1 "$VIFNAME") -eq 1 ]; then
                break
            fi
            sleep 0.1
        done
        /etc/qemu-ifup "$VIFNAME"
    fi
    ) &
    ```
  - What goes wrong:
    1. Neither `grep -cim1 "ifname="` nor `sed -n -e 's/^.*ifname=//p'` restricts matching to the `-netdev` argument, so `ifname=...` inside the guest-controlled `-append` kernel command line matches.
    2. When the HVM has a NIC (`-netdev ...,ifname=vifX.0-emu,...`), `grep -cim1` still prints `1` (due to `-m1`), while `sed` produces a two-line `$VIFNAME` (`<guest_token>\nvifX.0-emu`). BusyBox `grep` matches newline-separated patterns as OR alternatives (matching `vifX.0-emu` and exiting the wait loop), and `/etc/qemu-ifup "$VIFNAME"` fails with an invalid interface name containing a newline, breaking emulated-NIC bridging.
    3. When the HVM has `netvm=None` (no `-netdev` in `dm-argv`), `$VIFNAME` is solely the guest-controlled substring after `ifname=` up to `,`. Line 142 passes `"$VIFNAME"` to `grep -cim1 "$VIFNAME"` without `--`, allowing `grep` option injection (e.g., `-v`, `-e`, `-f`), and when `grep` outputs `1` (e.g., `ifname=lo,`), `/etc/qemu-ifup "$VIFNAME"` executes `ip link set "lo" down`, changes its MAC to `fe:ff:ff:ff:ff:fd`, flushes `127.0.0.1`, and attempts `brctl addif br0 "lo"`.
    4. Note on impact limit: `qemu-ifup:3-7` double-quotes `"$1"` on every command and `qubes/api/misc.py:69` excludes `/` and shell metacharacters, so no shell command execution occurs in the stubdomain; impact is limited to `grep` option injection and stubdomain-local interface disruption/DoS (`StandaloneVM` affects only its own stubdom; a compromised `TemplateVM` already controls the root filesystem of AppVMs derived from it).
- **Preconditions & assumptions:**
  - Preconditions under Qubes OS defaults: an HVM `StandaloneVM` (or `TemplateVM` whose derived AppVMs run as HVM) configured with a dom0-provided `kernel` (`vm.kernel != ''`) so `xen.xml:63` emits `<cmdline>` and `libxl` passes `-append` in `dm-argv`, followed by a restart of the HVM after calling `qubes.FeaturesRequest`.
  - Unverified assumption: exact BusyBox 1.38.0 `grep` behavior on `-f` with a relative path in `/` when `-cim1` is active (even if matched, `grep -c` emits only a numeric count to `[ ... -eq 1 ]`, not file contents).
- **Decisive verification observation:**
  - On an HVM with a dom0 kernel, advertise `boot-mode.kernelopts.test="ifname=lo,"` and `boot-mode.active="test"` via `qubes.FeaturesRequest`, restart the HVM, and inspect the stubdomain console log and `ip link` inside the stubdomain: with `netvm=None`, observe `/etc/qemu-ifup lo` running (bringing down `lo` / modifying its MAC); with `netvm` set, observe `$VIFNAME` containing two lines and `/etc/qemu-ifup` failing to bridge `vif<domid>.0-emu`. After anchoring `ifname=` parsing to `^type=tap,` (or the `-netdev` argument) and adding `--` to `grep -F --`, neither occurs.
- **Duplicate check:**
  - **New:** No matching entry in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Other tree (`r43`) status:**
  - Identical vulnerable code in `r43` (`rootfs/init:139-148` is byte-identical).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes-vmm-xen-stubdom-linux/rootfs/init:<script-main>`: checked `qubes-vmm-xen-stubdom-linux/helpers/qusb.sh` (uses kernel-supplied `$MAJOR`/`$MINOR`), `qubes-linux-utils/dracut/simple/init.sh` (parses sysfs `PARTNAME=Root filesystem` with constant grep pattern).
  - `qubesidx.py query --tree r44 -k 8 "unanchored grep sed parse ifname dm_args option injection"`: checked `qubes-core-admin/linux/system-config/destroy-snapshot` (uses `--` with `dmsetup` and constant `grep -Eq`), `qubes-app-linux-input-proxy/qubes-rpc/input-proxy-arg` (uses constant `^PRODUCT=`/`^PHYS=`/`^UNIQ=` grep patterns), `qubes-vmm-xen-stubdom-linux/rootfs/init:get_net_arg` (hardcoded literal keys only). No cross-repo sibling found in checked hits.
- **Confidence:** `medium` — the full cross-boundary data flow from `qubes.FeaturesRequest` (`misc.py:69` -> `core_features.py:123-186` -> `qubesvm.py:1155` -> `xen.xml:71` -> `libxl` `-append` -> `rootfs/init:139-148`) is verified verbatim in `r44` source, while security impact is low (option injection into `grep` and stubdom network/loopback disruption rather than code execution).

---

## LEAD Q44-G-0086-03 | qubes-vmm-xen-stubdom-linux/rootfs/init:151 | Async /proc/kmsg drain fails to clear /dev/kmsg or dmesg KASLR boot logs

- **Trust boundary & call chain:**
  - Boundary: `guest -> stubdom` (secondary defense-in-depth containment after a guest->QEMU code execution bug inside the stubdomain; QEMU is confined by seccomp and relies on stubdom kernel KASLR `CONFIG_RANDOMIZE_BASE=y` / `CONFIG_RANDOMIZE_MEMORY=y` in `linux/config/05-base:37-38` to harden against kernel sandbox escapes).
  - Call chain: `rootfs/init:151-161` spawns background `/proc/kmsg` drain -> `rootfs/init:190` launches `qemu -sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny ...` as UID 0 (`# CONFIG_MULTIUSER is not set` in `linux/config/05-base:14`) -> compromised QEMU opens `/dev/kmsg` or invokes `syslog(SYSLOG_ACTION_READ_ALL)` (neither is blocked by upstream QEMU seccomp or `qemu/patches/0011-Additional-seccomp-filters.patch`).
- **Attacker control, vulnerable code, and root cause:**
  - A compromised QEMU process running as UID 0 inside the stubdomain controls syscalls not blocked by QEMU's seccomp denylist, including `openat("/dev/kmsg", O_RDONLY)` and `syslog(SYSLOG_ACTION_READ_ALL, ...)`.
  - Vulnerable code (`qubes-vmm-xen-stubdom-linux/rootfs/init:151-161`):
    ```sh
    (
    set +x
    # Clear kernel log buffer to avoid leaking kaslr layout information
    # Messages are still written to xen console
    echo "Clearing kmsg buffer..." > /dev/kmsg
    while read -r line; do
        if [ $(echo "$line" | grep -cim1 "Clearing kmsg buffer...") -eq 1 ]; then
            break
        fi
    done < /proc/kmsg
    ) &
    ```
  - What goes wrong:
    1. In Linux (`kernel/printk/printk.c`), reading `/proc/kmsg` calls `do_syslog(SYSLOG_ACTION_READ, ...)`, which advances only `syslog_seq` (the `/proc/kmsg` consumer cursor). It does **not** erase records from the `printk_ringbuffer` (`prb`), nor does it advance `clear_seq` (used by `syslog(SYSLOG_ACTION_READ_ALL)` / `dmesg`). Opening `/dev/kmsg` (`devkmsg_open()`) initializes the reader at `prb_first_valid_seq(prb)` (returning all boot records regardless of `/proc/kmsg` reads or even `SYSLOG_ACTION_CLEAR`), and `SYSLOG_ACTION_READ_ALL` also still returns the entire boot log.
    2. The subshell is backgrounded (`&` at line 161) and never awaited before `qemu` starts at line 190, so even `/proc/kmsg` itself is still readable during early QEMU execution.
    3. Note on modern kernel impact: live 6.18.62 stubdom boot logs (`ref/tracker/.../nested-6.18.62-probe.log`) show `%p` kernel virtual pointers are hashed (`(____ptrval____)`), limiting direct virtual-address KASLR disclosure, while physical RAM/RAMDISK/PCI memory maps (`RAMDISK: [mem 0x01c00000-0x035b6fff]`, `Zone ranges`, `Initmem`), exact kernel version/build, CPU/Xen details, and vulnerability mitigation lines remain readable from `/dev/kmsg` and `syslog(SYSLOG_ACTION_READ_ALL)`.
- **Preconditions & assumptions:**
  - Preconditions under Qubes OS defaults: applies to every Linux HVM stubdomain by default; exploiting it requires a prior guest->QEMU code execution vulnerability in the stubdomain and a subsequent stubdom kernel vulnerability.
  - Unverified assumption: whether blocking `syslog` in QEMU seccomp (`0011-Additional-seccomp-filters.patch`) and unlinking/restricting `/dev/kmsg` (or disabling `CONFIG_PRINTK` ring-buffer retention / dropping `/dev/kmsg` node before `qemu`) breaks any stubdomain tooling (none of `qemu`, `pulseaudio`, `vchan-socket-proxy`, or `qrexec-agent` needs `/dev/kmsg`).
- **Decisive verification observation:**
  - Inside a booted Linux HVM stubdomain after `init:151-161` logs `"Clearing kmsg buffer..."`, read `/dev/kmsg` (non-blocking) and call `syslog(SYSLOG_ACTION_READ_ALL)` (e.g., `dmesg`) from a process with QEMU's seccomp profile: observe that the full early boot log starting at `Linux version ...` and `BIOS-provided physical RAM map:` is still returned verbatim.
- **Duplicate check:**
  - **Previously noted internally, never filed upstream (unfixed in tree):** Mentioned as a one-line unfiled observation in `/srv/lanes/qubeswave/ref/tracker/audit/phase2/stubdom-virt.md:157`; no QSB, GitHub issue, PR, or advisory in `/srv/lanes/qubeswave/history.tsv`.
- **Other tree (`r43`) status:**
  - Identical vulnerable code in `r43` (`rootfs/init:151-161` is byte-identical).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes-vmm-xen-stubdom-linux/rootfs/init:<script-main>`: checked `qubes-linux-utils/dracut/simple/init.sh` and `qubes-core-admin/linux/aux-tools/startup-misc.sh` (neither attempts `/proc/kmsg` clearing).
  - `qubesidx.py query --tree r44 -k 8 "clear kmsg proc kmsg kaslr kernel log buffer"`: checked hits in `qubes-core-qrexec/libqrexec/log.c`, `qubes-core-agent-linux/qubes-rpc/vm-log.c`, `qubes-gui-daemon/pulse/pacat-simple-vchan.c`; no other script uses this `/proc/kmsg` clearing pattern.
- **Confidence:** `medium` — the failure of `/proc/kmsg` draining to clear `/dev/kmsg` and `SYSLOG_ACTION_READ_ALL` and the missing wait before `qemu` are unambiguous in `rootfs/init:151-161,190`, while standalone security impact is defense-in-depth (requires prior QEMU compromise, and Linux 6.6/6.18 hashes `%p`).

---

## LEAD Q44-G-0086-04 | qubes-vmm-xen-stubdom-linux/rootfs/init:27 | qrexec-agent runs without --no-fork-server using /var symlinked to QEMU-writable /tmp

- **Trust boundary & call chain:**
  - Boundary: `guest -> stubdom` (post-QEMU-RCE defense-in-depth containment in `-full` HVM stubdomains with `audio-model` or `stubdom-qrexec`, where QEMU runs under `-sandbox on,...,spawn=deny` alongside unconfined `qrexec-agent`).
  - Call chain: `qubes-vmm-xen-stubdom-linux/rootfs/gen:135` (`ln -s tmp "$rootfs_dir"/var`) + `rootfs/init:8` (`mount -t tmpfs ... /tmp /tmp`) + `rootfs/init:26-27` (`mkdir -p /var/run/qubes`; `USER=root qrexec-agent &` without `--no-fork-server`) + `rootfs/init:190` (`qemu -sandbox on,...`) -> when dom0 invokes `qubes.SetAudioVM` (`qubes-core-admin/qubes/ext/audio.py:110`) or `qubes.USBAttach` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714`) -> `qubes-core-qrexec/agent/qrexec-agent.c:691-700` calls `qrexec_cmd_use_fork_server(cmd)` (`libqrexec/exec.c:477-482`, returns `true` for both services) -> `try_fork_server()` (`qrexec-agent.c:464-524`) connects to `/var/run/qubes/qrexec-server.root.sock`.
- **Attacker control, vulnerable code, and root cause:**
  - A compromised QEMU inside the `-full` stubdom runs as UID 0 in the same mount namespace as `qrexec-agent`; its seccomp filter (`-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny` + `0011-Additional-seccomp-filters.patch`) blocks `execve`/`fork`/`ptrace`, but allows `socket(AF_UNIX)`, `bind`, `listen`, `accept`, and `connect` on `/tmp` (`=/var`).
  - Vulnerable code (`qubes-vmm-xen-stubdom-linux/rootfs/init:24-30`):
    ```sh
    if test -e /bin/qrexec-agent; then
        usb_args=$'-device\nnec-usb-xhci,id=xhci'
        mkdir -p /var/run/qubes
        USER=root qrexec-agent &
        touch /dev/mdev.log
        mdev -d
    fi
    ```
  - What goes wrong:
    1. `rootfs/init:27` starts `qrexec-agent` without `--no-fork-server` (`-S`, supported in `qubes-core-qrexec/agent/qrexec-agent.c:996,1032-1034`) even though `qrexec-fork-server` is never started in the stubdomain.
    2. Because `/var/run/qubes/qrexec-server.root.sock` does not exist and `/var` is symlinked to QEMU-writable `/tmp`, a compromised QEMU can `bind()` and `listen()` on `/var/run/qubes/qrexec-server.root.sock`.
    3. On subsequent dom0->stubdom qrexec RPC calls (`qubes.SetAudioVM`, `qubes.USBAttach`), `qrexec-agent` hands the connection parameters (`connect_domain`, `connect_port`, `cmdline`) to QEMU's rogue socket instead of spawning the real RPC handler, allowing QEMU to silently intercept/spoof RPC outcomes to dom0 (for example, acknowledging `qubes.SetAudioVM+-1` without unloading `module-vchan-sink`, or intercepting `qubes.USBAttach` without terminating `qrexec-agent`'s vchan).
    4. In addition, `/var/run/qubes/qrexec-agent.sock` resides in the same QEMU-writable directory, allowing a compromised QEMU (despite `spawn=deny`) to directly submit `MSG_TRIGGER_SERVICE4` outbound qrexec requests as `<vm>-dm`.
    5. Important caveat: because `# CONFIG_MULTIUSER is not set` (`linux/config/05-base:14`) and QEMU shares UID 0 and the PID namespace with `qrexec-agent` (and QEMU's seccomp filter does not block `kill`), this is a defense-in-depth containment gap rather than an isolated privilege boundary; passing `--no-fork-server` at `init:27` removes the unused fork-server hijack path cleanly.
- **Preconditions & assumptions:**
  - Preconditions under Qubes OS defaults: an HVM using the `-full` stubdomain (`audio-model` or `stubdom-qrexec` enabled, e.g., Windows HVMs via `qubes/ext/windows.py:54-57` or audio-enabled HVMs), plus a prior guest->QEMU code execution vulnerability inside the stubdomain.
  - Unverified assumption: verify that the pinned `qrexec` submodule commit built into `qubes-vmm-xen-stubdom-linux` includes the `--no-fork-server` (`-S`) flag present in `r44/qubes-core-qrexec/agent/qrexec-agent.c:996` (the submodule directory is empty in this tree checkout).
- **Decisive verification observation:**
  - Inside a `-full` stubdomain running `qrexec-agent`, bind a test Unix stream socket at `/var/run/qubes/qrexec-server.root.sock` and invoke `qubes.SetAudioVM` from dom0: observe `qrexec-agent` connecting to the socket and writing `struct qrexec_cmd_info` + `QUBESRPC qubes.SetAudioVM+...` instead of executing `/etc/qubes-rpc/qubes.SetAudioVM`. With `qrexec-agent --no-fork-server`, observe `qrexec-agent` ignores the socket and runs `/etc/qubes-rpc/qubes.SetAudioVM` directly.
- **Duplicate check:**
  - **New:** No matching entry in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Other tree (`r43`) status:**
  - Identical vulnerable code in `r43` (`rootfs/init:24-30` is byte-identical).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 8 r44:qubes-vmm-xen-stubdom-linux/rootfs/init:<script-main>`: checked `rootfs/gen` (confirms `ln -s tmp "$rootfs_dir"/var` at line 135 and installs `qrexec-fork-server` binary at line 90 without launching it in `init`).
  - `qubesidx.py query --tree r44 -k 8 "qrexec-agent fork-server socket tmp var run qubes sandbox"`: checked `qubes-core-qrexec/agent/qrexec-agent.c` (`try_fork_server`, `handle_server_exec_request_do`, `init`) and `qubes-core-qrexec/agent/qrexec-fork-server.c` (`main`), confirming `try_fork_server` performs no peer-credential or existence restriction beyond `connect()` and that `--no-fork-server` (`-S`) sets `fork_server_path = NULL`.
- **Confidence:** `low` — the unguarded fork-server connect path is confirmed verbatim in source (`rootfs/init:27`, `rootfs/gen:135`, `qrexec-agent.c:464-524,691-701`), but exploitation requires a prior guest->QEMU RCE in a `-full` stubdomain where QEMU already shares UID 0 and PID/mount namespaces with stubdomain daemons.
