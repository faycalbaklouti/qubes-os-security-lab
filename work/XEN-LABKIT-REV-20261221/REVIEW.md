VERDICT: changes

Independent second-family review of the shared Xen lab kit built by `XEN-LABKIT-20261221` (`/srv/qubes-lab/xenlab/`, live `bin/xenlab` sha256 `996e562eb24d23351dec96cedc892debf1d7c6060573d0e23975623641198954`). All inspection was read-only; no kit VMs were started, stopped, or altered, and no files outside this review folder were modified.

The two base images (`images/xen44.qcow2` and `images/xen43.qcow2`) have solid build fidelity for both release and debug hypervisors, and `VERIFY.md` faithfully matches the underlying `verify/final-*.log` files. However, `bin/xenlab`, `build/mkimage.sh`, and `README.md` contain six blocking defects involving cross-lane port reuse onto the wrong VM, locking races, silent `XEN_ARGS` loss under root `sudo`, weak crash/hang diagnostics, unrecorded host KSM state, and an asynchronous image-rebuild recipe that breaks if run as written. All six blocking fixes touch only the host scripts and docs and can be applied without rebuilding the live base images.

## Summary by check area

1. **Build fidelity (pass, with minor non-blocking gaps):**
   - Source parity verified byte-for-byte between `aws2:/srv/lanes/xenwave/trees/{r44,r43}`, `aws:/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/trees/{r44,r43}`, and `aws:/srv/qubes-lab/xenlab/src/{r44,r43}`:
     - `r44`: sha256 digest `8219423adab3086457d293f2c88645522627f4a9d2f067116358793bde67a528` (`RELEASE-4.22.0` commit `d45d5687f144` + 64 patches from `qubes-vmm-xen` `main` `9b0525df4bcc`, `4.22.0-1`).
     - `r43`: sha256 digest `4c270db6f78b139ece67c4883f1dda094919a3c78d0f08c2beaf25cd2ab395b7` (`RELEASE-4.19.6` commit `54ee7c511ae7` + 84 patches from `qubes-vmm-xen` `release4.3` `60777e871b5a`, `4.19.6-9`).
   - `src/qemu-xen-4.22.0` (`0edeb44`, QEMU 9.1.0) and `src/qemu-xen-4.19.1` (`bdf719c`, QEMU 8.0.5) match `QEMU_UPSTREAM_REVISION` in `r44/Config.mk` and `r43/Config.mk`. `src/xtf` is at `453490df6f65` as documented. `images/debian-13-generic-amd64.qcow2` passes `images/SHA512SUMS`.
   - Hypervisor configs verified against the wave's Fedora 41 reference builds (`XEN-WAVE-SETUP-20261219/work/build-{r44,r43}/xen/.config`) and `perf3bm`'s `/boot/xen-4.19.6.config`: both `xen44` and `xen43` release `.config` files differ by only one line (`CONFIG_GCC_VERSION=140200` vs `140301`). Both debug `.config` files differ from their release `.config` in only the three lines from Qubes `xen.spec.in:495-498` (`CONFIG_DEBUG=y`, `CONFIG_FRAME_POINTER=y`, `CONFIG_TRACEBUFFER=y`).
   - All four boots in `verify/final-verify-20261221T091803Z.log` and `verify/serial/v{44,43}{r,d}-final-serial.log` match: right `xen_version` (`4.22.0` / `4.19.6`), right `debug=n` / `debug=y` banner, four distinct `build-id`s, debug `dprintk` file:line output on debug boots, and observable Qubes patch behavior (`1015` -> `virt_caps: pv hvm hap gnttab-v1` with no `gnttab-v2`; `1004` -> `xenconsoled` guest logfile capture working; `1011` -> sequential domids `d1`, `d2`; `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` compiled in and parsed before bootloader args).
   - Non-blocking gaps: `Latest ChangeSet:` is empty, `images/SHA512SUMS` has no checksums for `xen44.qcow2`/`xen43.qcow2`, `provision.sh` skips `autoreconf -i`, and the final `mkimage.sh`/`provision.sh` were not re-tested end-to-end after hand-applied builder fixes.
2. **`xenlab` script (changes required):** Blocking bugs B1, B2, B3, B4 below. Also note `xenlab` implements `start`, `ssh`, `copy`, `xtf`, `dmesg`, `reboot`, `stop`, and `list` (no `console` subcommand; `README.md:122-130` documents `socat` on `run/NAME/serial.sock`, which matched the original brief).
3. **Evidence recording (changes required):** `serial.log` records GRUB, Xen banner/`build-id`, Xen command line, and boot-relative timestamps (`console_timestamps=boot`), and every VM passes `-machine q35,accel=kvm,mem-merge=off` (confirmed on live `aws` QEMU processes) while host `/sys/kernel/mm/ksm/run` is `0` (`pages_shared` is `0`). However, no `xenlab` command checks or records `/sys/kernel/mm/ksm/run`, `mem-merge=off`, or base-image checksums (Blocking B5).
4. **Isolation and safety (changes required):** Nothing in `/srv/qubes-lab/xenlab/` touches bare-metal hosts (`perf2bm`, `perf3bm`, `amd1bm`), `/srv/e2e`, `dom0-exec`, or running Qubes labs (`qubes-XL-001`, `qubes-XL-002`). Base images are `0444` read-only, overlays are per-VM, SSH forwards bind `127.0.0.1` only, `keys/xenlab_ed25519` is `0600` on the host, and `-mem-prealloc` runs inside `$RUN/.lock`. However, B1 breaks cross-lane isolation after any VM crash/exit, and B2 allows `stop`/`start` races to leave untracked 8 GB QEMU processes.
5. **README recipes (changes required):** Quick start (`README.md:9-18`), `XEN_ARGS` as `ubuntu` (`README.md:35`), hypervisor/toolstack rebuild + `xenlab reboot` (`README.md:110-120`), and serial console `socat` (`README.md:127`) match the verify logs. The image rebuild recipe (`README.md:169-178`) fails as written because `mkimage.sh provision` returns immediately in the background (Blocking B6), and `XEN_ARGS` fails silently when run as `root` despite `README.md:134` (Blocking B3).

## Blocking points

### B1. Stale `$RUN/$name/port` silently routes commands to another lane's VM after a crash or exit
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:67-77` (`free_port`), `:79-82` (`need_vm`), `:137-154` (`cmd_start`), `:199-205` (`cmd_dmesg`)
- **Failing case:**
  1. Lane A runs `xenlab start VM-A xen44 release` and gets port `22400` written to `run/VM-A/port`.
  2. `VM-A`'s QEMU process exits without `xenlab stop` (for example, `poweroff` inside dom0, host OOM kill, QEMU failure at line 150 after line 137 wrote `port`, or `wait_boot` dying at line 99 with `QEMU exited`). `run/VM-A/port` remains on disk containing `22400`.
  3. Lane B runs `xenlab start VM-B xen43 debug`. `free_port()` scans only `running_vms` (which skips dead `VM-A`) and `ss -Htln` (port `22400` is unbound), so `VM-B` receives port `22400`.
  4. Lane A runs `xenlab xtf VM-A ...`, `xenlab ssh VM-A ...`, `xenlab copy VM-A ...`, `xenlab reboot VM-A`, or `xenlab dmesg VM-A`. `need_vm()` checks only `[ -f "$RUN/$1/port" ]` and never calls `vm_pid "$1"`. Because all VMs share `keys/xenlab_ed25519` and use `StrictHostKeyChecking=no`, Lane A's command silently connects to `VM-B` (wrong lane, wrong Xen version/build), modifies or reboots `VM-B`, or returns `VM-B`'s XTF/`xl dmesg` output as `VM-A`'s result.
- **Proposed fix:**
  - In `need_vm()`, require the VM process to be alive:
    ```bash
    need_vm() {
        check_name "$1"
        [ -f "$RUN/$1/port" ] || die "no VM named '$1' (xenlab list)"
        vm_pid "$1" > /dev/null || die "$1 is not running (QEMU exited; see $RUN/$1/serial.log)"
    }
    ```
  - In `cmd_dmesg()`, check `check_name "$1"` and `[ -d "$RUN/$1" ]` instead of `need_vm`; run `vm_ssh "$1" xl dmesg` only when `vm_pid "$1" > /dev/null`, otherwise report on stderr that QEMU is not running and show only `$RUN/$1/serial.log`.
  - In `cmd_start()`, remove `$d/port` on line 132 alongside the other stale files, and add an error cleanup path if `qemu-system-x86_64` fails at line 150 (or if `wait_boot` hits `QEMU exited`) so stale `port`, `disk.qcow2`, `cfg.img`, sockets, and `qemu.pid` are not left behind.

### B2. `xenlab stop` does not lock `$RUN/.lock`, and `free_port()` is vulnerable to `pipefail` SIGPIPE
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:67-77` (`free_port`), `:119-151` (`cmd_start`), `:207-222` (`cmd_stop`)
- **Failing case:**
  1. `cmd_start()` holds `flock 9` on `$RUN/.lock`, but `cmd_stop()` takes no lock. If Lane B runs `xenlab stop OTHER` concurrently with Lane A's `xenlab start MINE`, `free_port()` line 69 (`for n in $(running_vms); do cat "$RUN/$n/port"; done`) can observe `OTHER` alive in `running_vms` and then hit ENOENT on `cat "$RUN/OTHER/port"` after `cmd_stop` deletes it, aborting `xenlab start MINE` under `set -e`.
  2. If `xenlab stop NAME` runs while `xenlab start NAME` is inside QEMU's 1-5 s `-mem-prealloc` window (lines 143-150, before `-daemonize` writes `qemu.pid`), `vm_pid "$1"` returns 1, so `cmd_stop` skips `kill` and immediately unlinks `disk.qcow2`, `cfg.img`, sockets, `qemu.pid`, and `port`. QEMU stays alive as an untracked 8 GB process invisible to `running_vms()` and `MAX_VMS`, while `wait_boot` aborts with `QEMU exited`.
  3. In `free_port()` line 72 (`ss -Htln "sport = :$p" | grep -q . && continue`) under `set -o pipefail`, if `ss` outputs multiple lines for port `$p` (e.g., dual-stack listeners) and `grep -q .` closes stdin after the first line, `ss` can exit 141 (`SIGPIPE`). `pipefail` turns the pipeline status non-zero, `&& continue` is skipped, and `free_port()` returns an in-use port.
- **Proposed fix:**
  - Acquire `flock 9` on `$RUN/.lock` in `cmd_stop()` (matching `cmd_start()`, and close `9>&-` after `flock -u 9` in `cmd_start()`).
  - In `free_port()`, tolerate missing port files (`cat "$RUN/$n/port" 2>/dev/null || true`) and replace line 72 with `[ -n "$(ss -Htln "sport = :$p")" ] && continue`.

### B3. Root invocation silently strips `XEN_ARGS` and `BOOT_TIMEOUT` across `sudo`
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:38-42`, `/srv/qubes-lab/xenlab/README.md:35,134`
- **Failing case:** `README.md:134` states "the script runs itself as `ubuntu` when root calls it." On `aws`, `sudo -l` confirms `Defaults env_reset` is enabled (tested live: `XEN_ARGS=test123 BOOT_TIMEOUT=42 sudo -u ubuntu -H env` stripped both variables). When root runs `XEN_ARGS='hvm_fep' xenlab start NAME xen44 debug` or `BOOT_TIMEOUT=120 xenlab start ...`, line 41 (`exec sudo -u "$owner" -H "$0" "$@"`) resets the environment, drops `XEN_ARGS` and `BOOT_TIMEOUT`, boots Xen with the default command line, records `xen_args=''`, and exits 0. `extra-checks.sh` tested only `sudo xenlab list`, not `XEN_ARGS=...` as root.
- **Proposed fix:** Forward `XEN_ARGS` and `BOOT_TIMEOUT` explicitly through `env` on line 41:
  ```bash
  env_args=()
  [ "${XEN_ARGS+x}" = x ] && env_args+=("XEN_ARGS=$XEN_ARGS")
  [ "${BOOT_TIMEOUT+x}" = x ] && env_args+=("BOOT_TIMEOUT=$BOOT_TIMEOUT")
  exec sudo -u "$owner" -H env "${env_args[@]}" "$0" "$@"
  ```

### B4. Crash and hang handling obscures Xen crashes from SSH/script failures and can hang `xenlab dmesg`
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:96-107` (`wait_boot`), `:143-150` (`cmd_start`), `:196` (`cmd_xtf`), `:199-205` (`cmd_dmesg`), `/srv/qubes-lab/xenlab/README.md:29,41`
- **Failing case:**
  1. When an XTF test triggers a Xen hypervisor panic/BUG/ASSERT or dom0 crash during `xenlab xtf`, Xen halts (`noreboot`). `ssh` stalls for `ServerAliveInterval(15) * ServerAliveCountMax(4)` = 60 s and exits `255` - indistinguishable from an SSH error or dead transport, with no inspection of `vm_pid` or `serial.log`, and undocumented in `README.md:29` ("The exit code is the runner's"; `xtf-runner` uses 0-6, never 255).
  2. `cmd_dmesg()` (line 202) runs `vm_ssh "$1" xl dmesg` with no outer timeout. If dom0's TCP/sshd still answers SSH keepalives while `xl dmesg` blocks on a wedged hypervisor/xenstored call, `xenlab dmesg` hangs indefinitely and never prints `serial.log`. Even when `vm_ssh` fails, `cmd_dmesg` exits `0`, and `tail -n 40` (line 204) is too short for a Xen panic dump (even the minimal dom0 sysrq crash in `verify/serial/XEN-LABKIT-flow-final-serial.log:920-953` spans 34 lines; a full Xen register/stack/domain crash dump regularly exceeds 60-120 lines, clipping the `(XEN) Panic on CPU` / `Xen BUG at` header).
  3. In `wait_boot()` (lines 96-107), if a rebuilt hypervisor or bad `XEN_ARGS` panics during boot under `noreboot`, QEMU stays alive and `wait_boot` loops for the full `BOOT_TIMEOUT` (600 s) before failing with generic exit `1`.
  4. Because QEMU omits `-no-reboot` (required so `xenlab reboot` works), a Xen triple fault resets QEMU into a clean second boot appended to `serial.log`; a subsequent `xenlab dmesg` prints the fresh boot's `xl dmesg` and login prompt, masking the crash unless the lane compares `boot_id` or inspects earlier sections of `serial.log`.
- **Proposed fix:**
  - In `cmd_xtf()`, capture the exit status; if it is `255`, check `vm_pid "$name"` and scan `$RUN/$name/serial.log` (since the latest `Loading Xen` banner) for Xen/dom0 crash markers (`Panic on CPU|Xen BUG|FATAL|Hardware Dom0 crashed|Kernel panic`), printing an explicit stderr diagnosis (crash vs QEMU exited vs SSH timeout/reset) and documenting exit `255` in `README.md`.
  - In `cmd_dmesg()`, wrap `vm_ssh "$1" xl dmesg` in `timeout 15` (only when `vm_pid` is alive), show `tail -n 120` (or from the last crash marker in the current boot), and emit a clear warning if the current `boot_id` differs from the `boot_id` recorded at start/reboot (catching triple-fault resets).
  - In `wait_boot()`, check the new bytes of `serial.log` each second for `not rebooting\.|Panic on CPU|Xen BUG` so boot-time Xen crashes fail immediately instead of after 600 s.

### B5. Host KSM state and base-image provenance are not recorded by `xenlab` commands
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:138-139` (`cmd_start`), `:199-205` (`cmd_dmesg`), `:224-242` (`cmd_list`), `/srv/qubes-lab/xenlab/images/SHA512SUMS`
- **Failing case:** Every VM runs with `-machine q35,accel=kvm,mem-merge=off`, and `/sys/kernel/mm/ksm/run` on `aws` is currently `0`. However, no `xenlab` command reads, checks, or logs `/sys/kernel/mm/ksm/run` (or `mem-merge=off` or the host `boot_id`), and `images/SHA512SUMS` contains only upstream Debian hashes with no checksum for `xen44.qcow2` or `xen43.qcow2`. A lab lane relying on `xenlab` commands and `run/NAME/` artifacts has no recorded host KSM state or base-image hash in its evidence, and receives no warning if someone enables KSM on `aws`.
- **Proposed fix:**
  - In `cmd_start()`, record `host_boot_id`, `ksm_run` (from `/sys/kernel/mm/ksm/run`), `mem_merge=off`, `boot_id` (after `wait_boot`), and the base image's recorded sha512 (from a precomputed `images/XENLAB.SHA512SUMS` file) in `$d/info`, and warn on stderr if `ksm_run != 0`.
  - Print `ksm_run` in `xenlab list` (on the summary footer line) and in `xenlab dmesg` (alongside the VM's `image`, `build`, `xen_args`, and `mem-merge=off` header from `$d/info`).
  - Write `images/XENLAB.SHA512SUMS` (covering `xen44.qcow2` and `xen43.qcow2`) and full 64-character source tree digests alongside the images; also have `mkimage.sh finalize` update `XENLAB.SHA512SUMS`.

### B6. The README image-rebuild recipe breaks as written because `mkimage.sh provision` runs asynchronously
- **Files and lines:** `/srv/qubes-lab/xenlab/README.md:169-178`, `/srv/qubes-lab/xenlab/build/mkimage.sh:63-71,72-93`
- **Failing case:** `README.md:170-176` gives a five-step rebuild sequence (`boot`, `push`, `provision`, `reboot`, `finalize`), and line 178 says "the steps took about 5 minutes per image when run back to back." In `build/mkimage.sh:65`, `provision` starts `setsid nohup bash /root/provision.sh ... & echo started` and returns immediately. Running the recipe as written executes `./mkimage.sh xen44 reboot` about 1 second into `apt-get update`, rebooting the builder VM mid-provision; `./mkimage.sh xen44 finalize` does not verify `/var/lib/xenlab-build/*` markers either, so it can emit an unprovisioned Debian image with no Xen or XTF. Additionally, `mkimage.sh reboot` (lines 67-70) uses `sleep 10; wait_ssh` instead of checking `boot_id`, which can return against the old boot.
- **Proposed fix:**
  - Make `mkimage.sh provision` wait until `provision.sh` completes (or add a `provision-wait` / foreground mode and document waiting for `/var/lib/xenlab-build/system` and `provision <NAME> finished` in `README.md:173`).
  - In `mkimage.sh finalize`, verify that all five `/var/lib/xenlab-build/{packages,tools,xen,xtf,system}` markers exist and that `/boot/xen-$XENVER.gz` and `/boot/xen-$XENVER~debug.gz` are present before powering off and converting `work.qcow2`.
  - Use `boot_id` polling in `mkimage.sh reboot` (as `xenlab reboot` already does) and enforce the kit-owner check at the top of `mkimage.sh`.

## Non-blocking points

### N1. `xenlab copy` repeats nest directories under `scp -r` and lacks `--` before local path
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:183-187`, `/srv/qubes-lab/xenlab/README.md:13,28`
- **Failing case:** Running the README's `xenlab copy XL-007-a ./mytest /opt/xtf/tests/mytest` once works, but running the exact same command a second time after editing `./mytest` copies into `/opt/xtf/tests/mytest/mytest/` because `/opt/xtf/tests/mytest` already exists. A subsequent `make -C /opt/xtf -j4` silently builds and runs the old test code. Also, a local filename starting with `-` is interpreted as an `scp` option because `--` is missing.
- **Proposed fix:** Add `--` before `"$2"` in `cmd_copy`, and either switch `cmd_copy` for directories to `rsync -a` (or tar-over-ssh) or explicitly warn in `README.md:13,28` to remove the target directory before re-copying.

### N2. Build metadata gaps inside images and minor deviations from `xen.spec.in` (next rebuild)
- **Files and lines:** `/srv/qubes-lab/xenlab/build/provision.sh:46-59,65-89,100`, `/srv/qubes-lab/xenlab/README.md:48,71,114`
- **Failing case:**
  1. `xl dmesg` and `xl info` show an empty `Latest ChangeSet:` because the copied trees have no `.git`, and `/usr/src/xenlab/` contains no manifest naming the tree sha256 digest, `qubes-vmm-xen` commit, or applied patch list. `README.md:48` also truncates the tree digests to 12 hex characters.
  2. `provision.sh:47-55` skips `autoreconf -i` (run by Qubes `xen.spec.in:471`), so Qubes Patch 0604/0605 (`m4/python_devel.m4`, `tools/configure.ac`) and the `m4/fetcher.m4` half of Patch 1000 did not regenerate `tools/configure`. No runtime break was seen (Debian `python3` is on `PATH` and `QEMU_UPSTREAM_LOC` avoids network fetches).
  3. Out-of-tree `O="$BLD/debug"` builds embed `/usr/src/xen-4.22.0/...` in debug `dprintk` strings despite Qubes Patch 1102/1103 (`-ffile-prefix-map=$(XEN_ROOT)=.`). Cosmetic only.
  4. `README.md:114` (hypervisor rebuild recipe) copies only `xen.gz` and not `/usr/lib/debug/xen-syms-<ver>~debug` or `.map`, which leaves stale symbol files if a lane symbolizes a crash in a patched hypervisor.
  5. `README.md:71` says "No installed Qubes 4.4 config exists to compare xen44 with." While true for a live host, `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/.config` exists on `aws` and matches the kit's `xen-4.22.0.config` identically except for `CONFIG_GCC_VERSION` (`140301` vs `140200`).
  6. As `SUMMARY.md:38` and `VERIFY.md:719` note, the final `mkimage.sh` and `provision.sh` (with `--no-same-owner`, netplan removal, and timer disabling) have not had a clean rebuild test yet; `provision.sh:100` also leaves `apt-listchanges.timer` and `dpkg-db-backup.timer` enabled.
- **Proposed fix:** On the next image rebuild (when no lanes are using the images), write `/usr/src/xenlab/BUILD_INFO` with full tree digest, `qubes-vmm-xen` commit, and patch list; run `autoreconf -i` in `step_tools`; disable the two remaining timers; and perform one clean rebuild test. Immediately (no rebuild needed), put full tree digests in `README.md:48`, add the `xen-syms` copy note to `README.md:114`, and optionally note the Fedora 41 wave build comparison for `xen44` in `README.md:71`.

### N3. No disk-space guard in `xenlab start` and unbounded growth of stopped `run/NAME/` dirs
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:119-133,207-242`
- **Failing case:** `aws`'s `/` filesystem is currently 90% full (51 GB free). `cmd_start()` checks `MemAvailable` and `MAX_VMS`, but not free disk space, and if `qemu-system-x86_64` fails or `wait_boot` aborts on `QEMU exited`, the overlay stays on disk. Stopped VM directories under `run/` stay forever in `xenlab list`, cluttering output as 40 lanes run.
- **Proposed fix:** Add a minimum free-space check on `$RUN` (e.g., 10 GB) in `cmd_start()`, clean up overlays on failed launch (see B1), and consider a `xenlab list --running` filter or `xenlab gc` helper to archive/remove old stopped entries once their logs are copied out.

### N4. Input validation and state-tracking edge cases in `wait_boot`, `BOOT_TIMEOUT`, and `cmd_reboot`
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:13,98-100,159-171,234-239`
- **Failing case:**
  1. `BOOT_TIMEOUT` is not validated as an integer before QEMU starts; e.g. `BOOT_TIMEOUT=30s xenlab start foo xen44` launches QEMU and then crashes inside `wait_boot()` line 100 (`integer expression expected`), leaving the VM running.
  2. Line 98 (`until id=$(boot_id "$name") && [ "$id" != "$old" ]`) lacks `[ -n "$id" ]`; an empty stdout with exit 0 during `cmd_reboot` would satisfy `[ "" != "$old" ]` immediately.
  3. `cmd_reboot NAME debug` does not update `run/NAME/info`, so `xenlab list` continues reporting `release` for the duration of that one-shot debug boot; and line 168 (`vm_ssh "$name" systemctl reboot < /dev/null || true`) masks genuine SSH failures before waiting `BOOT_TIMEOUT`.
- **Proposed fix:** Validate `[[ $BOOT_TIMEOUT =~ ^[0-9]+$ ]] && [ "$BOOT_TIMEOUT" -gt 0 ]` before launching QEMU; require `[ -n "$id" ]` in `wait_boot()`; and record one-shot reboot target/status (or `current_build`) in `$d/info` if `xenlab list` is relied upon for active build reporting.

### N5. QEMU slirp networking allows kit VMs to reach host loopback (`10.0.2.2`) and outbound network
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:147`, `/srv/qubes-lab/xenlab/README.md:99,103`
- **Failing case:** `-netdev user,id=n0,hostfwd=tcp:127.0.0.1:$port-:22` enables default QEMU slirp egress, which routes `10.0.2.2` to `aws`'s `127.0.0.1` and permits outbound internet connections. Kit VMs do not hold the private key `keys/xenlab_ed25519` so they cannot SSH into other kit VMs or the host, and outbound access supports `apt-get update` (`README.md:103`). Still, any unauthenticated local service on `aws`'s loopback is reachable from a compromised or buggy test VM.
- **Proposed fix:** Document this boundary in `README.md` under Limits (or add an opt-in `XENLAB_NET_RESTRICT=1` setting passing `restrict=on` to `-netdev user` for untrusted guest/PoC runs that do not need `apt-get`).

### N6. Optional `xenlab console` wrapper
- **Files and lines:** `/srv/qubes-lab/xenlab/bin/xenlab:247-249`, `/srv/qubes-lab/xenlab/README.md:122-130`
- **Failing case:** There is no `xenlab console NAME` subcommand; users must type the raw `socat` command with the full socket path (not a bug against the original brief, which did not request one, and `README.md:127` documents `socat` accurately).
- **Proposed fix:** Optionally add `xenlab console NAME` as a thin wrapper around `need_vm "$1"` and `socat -,raw,echo=0,escape=0x1d "UNIX-CONNECT:$RUN/$1/serial.sock"` so lanes do not connect to stale sockets or memorize the `socat` invocation.
