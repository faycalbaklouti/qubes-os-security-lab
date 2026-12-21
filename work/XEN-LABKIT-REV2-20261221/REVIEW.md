VERDICT: changes

Independent second-family re-review (`ai-gateway/gemini/gemini-4-neon`) of the fixes produced by `XEN-LABKIT-FIX-20261221` (100% `anthropic/claude-opus-5-5`, 372 assistant turns) in `/srv/qubes-lab/xenlab-fix/` (`bin/xenlab` sha256 `e9991b5770aa4ec9b2088286815edd01f7149f2610f1ca17fcc3258a31f6886b`, `build/mkimage.sh` `9ec87e80e951d5bcb1de8f2299c394c903dd35650a9a3d1dafd74878e08c1b0d`, `build/provision.sh` `b208bc80b58c05e6ddb32d8022c3d1edd40468d47c60faf99653f8c6ba124046`, `README.md` `81ec470c3d05abcac707f333329ab2e4afb1e521bf79d9ea6e3ed030c70f28cb`). `PATCH.diff` matches `diff -ru -x ORIG ORIG .` byte-for-byte, `ORIG/` matches live `/srv/qubes-lab/xenlab/`, `bash -n` and `shellcheck -S warning` pass on all three scripts, and one isolated VM (`kitrev-1` under `XENLAB_RUN=/tmp/kitrev-run`) was tested live and stopped cleanly without touching the live kit or any other VM.

The fix lane resolved almost everything cleanly and made a strong root-cause discovery on the q35 `iTCO_wdt` watchdog reset (`-global ICH9-LPC.noreboot=true`). However, two small blocking defects remain in `bin/xenlab` (about 6 lines total to fix): a failed `xenlab reboot` leaves a stale `run/NAME/boot` file that misreports the crash as an unexpected reset with the prior boot's `boot_id` and `build` (reproduced live on `kitrev-1`), and `cmd_start`'s `wait_boot`-failure cleanup calls `remove_vm_files` outside `$LOCK`, reopening the B2 orphan-QEMU race.

## 1. Point-by-point status against `XEN-LABKIT-REV-20261221/REVIEW.md`

| Point | Status | Lines in `/srv/qubes-lab/xenlab-fix/` | Notes |
|---|---|---|---|
| B1 (stale `port` routes to another lane's VM) | **fixed** | `bin/xenlab:95-97,107-112,232,253-256,260,314-341` | `need_vm` now requires `vm_pid "$1" > /dev/null`, so `ssh`, `copy`, `xtf`, `reboot`, and `console` refuse dead VMs; `dmesg` runs without `need_vm` and exits 1 when QEMU is gone; `start` clears stale `port`/`boot` and cleans up on launch failure. (Locking of line 260 is tracked under B2 / `R2-B2`.) |
| B2 (`stop` missing `$RUN/.lock`, `free_port` `pipefail` SIGPIPE) | **partly fixed** | `bin/xenlab:8,81-92,212-213,257,260,354-355` | `cmd_stop` takes `flock 9` on `$LOCK`, `cmd_start` closes fd 9 (`:257`), and `free_port` tolerates missing `port` files (`:84`) and checks `[ -n "$(ss ...)" ]` without piping into `grep -q` (`:87`). However, `cmd_start:260` still runs `vm_pid || remove_vm_files` after releasing `$LOCK` (see `R2-B2`). |
| B3 (root `sudo` strips `XEN_ARGS` and `BOOT_TIMEOUT`) | **fixed** | `bin/xenlab:45-51`, `README.md:36,143` | Root re-exec passes `XEN_ARGS`, `BOOT_TIMEOUT`, and `XENLAB_RUN` through `env`. Verified live on `kitrev-1` as root with multi-word `XEN_ARGS='dom0_max_vcpus=2 ept=no-pml'`. |
| B4 (crash/hang diagnostics, `dmesg` hang, silent resets) | **partly fixed** | `bin/xenlab:18,126-198,246,265-283,301-341`, `README.md:29-30,36,44` | `-global ICH9-LPC.noreboot=true` (`:246`), `why_no_ssh` on `xtf` exit 255 (`:164-177,310`), `timeout 15` and exit 1 in `dmesg` (`:327-334`), `serial_tail` (`:152-161`), and fast boot-panic abort in `wait_boot` (`:187-188`) all work well. Verified against `r44`/`r43` Xen source that `BUG()`, `ASSERT()`, `FATAL TRAP`, `FATAL PAGE FAULT`, and `do_double_fault` all call `panic()` -> `Panic on CPU N:`. However, `cmd_reboot` fails to clear/update `run/NAME/boot` before `wait_boot`, causing crash misreporting on a failed reboot (see `R2-B1`), and old-script VMs get no stderr warning in `dmesg` after a watchdog reset (see `R2-N1`). |
| B5 (host KSM state and base-image provenance) | **fixed** | `bin/xenlab:101-105,225-228,238-240,319-320,393`, `build/mkimage.sh:105-111`, `INSTALL.md:31-49`, `README.md:101,149,151` | `start` records `image_sha512`, `host_boot_id`, `ksm_run`, and `mem_merge=off` in `info` and warns on KSM != 0 or missing/stale `XENLAB.SHA512SUMS`; `list` and `dmesg` print current `ksm/run`; `mkimage.sh finalize` updates `XENLAB.SHA512SUMS`. `INSTALL.md` step 2 creates the initial file before `bin/xenlab` goes in. |
| B6 (`mkimage.sh provision` async, `reboot` sleep, `finalize` checks) | **fixed** | `build/mkimage.sh:13,22-35,67-87`, `README.md:182-193` | `mkimage.sh` checks kit owner (`:13`), sets SSH keepalives (`:23`), `provision` avoids duplicate starts and waits for `provision $NAME finished` (`:70-76`), `reboot` waits for a new `boot_id` (`:79-81`), and `finalize` checks all five `/var/lib/xenlab-build/*` markers and both hypervisors before cleanup (`:84-87`). Minor concurrent/startup edges are in `R2-N6`. |
| N1 (`copy` repeat nesting and missing `--`) | **fixed** | `bin/xenlab:298`, `README.md:13,28` | `--` added before `"$2"` (`:298`); README quick start copies into `/opt/xtf/tests/` and documents `scp -r` directory semantics. |
| N2 (build metadata, timers, `xen-syms`, wave config, `autoreconf`) | **partly fixed** | `build/provision.sh:101`, `README.md:51,69,74,119-125` | All no-rebuild items are done: full 64-char source digests and file counts (`README.md:51`), `xen-syms` and `.map` copy steps (`README.md:119-125`), wave r44 Fedora 41 `.config` comparison (`README.md:74`), and `apt-listchanges.timer` + `dpkg-db-backup.timer` disabled in `provision.sh:101` (with current-image caveat in `README.md:69`). Verified `qubes-vmm-xen/xen.spec.in:445,474-477` confirms `autoreconf -i` runs after `./configure` and is not needed to match the spec's tools build. `/usr/src/xenlab/BUILD_INFO` and a clean full image rebuild remain deferred to the next image rebuild as scoped. |
| N3 (disk-space guard and stopped `run/` clutter) | **fixed** | `bin/xenlab:14,221-223,369,378,393`, `README.md:34,36,104-105` | `MIN_FREE_GB=10` blocks starts on low disk (`:221-223`), `list --running` filters stopped VMs (`:369,378`), and `list` shows free GB (`:393`). One minor bug when `$RUN` does not exist yet is in `R2-N3`. |
| N4 (`BOOT_TIMEOUT` validation, empty `boot_id`, `reboot` build tracking) | **partly fixed** | `bin/xenlab:58-60,185,207,268,271-281,382-389` | `check_timeout` rejects non-positive/non-integer `BOOT_TIMEOUT` before launch; `wait_boot` requires `[ -n "$id" ]`; `cmd_reboot` fails on `systemctl reboot` exit codes other than 0/255; `list` tracks one-shot reboot builds on successful reboots. On a *failed* reboot, stale `boot` makes `list` show the wrong build (see `R2-B1`). |
| N5 (QEMU slirp `10.0.2.2` host loopback boundary) | **fixed** | `README.md:106` | Documented clearly under Limits with warning against unauthenticated loopback services. |
| N6 (optional `xenlab console`) | **fixed** | `bin/xenlab:34,343-347,400`, `README.md:31,133` | Added `xenlab console NAME` guarded by `need_vm`. |

## 2. Backward compatibility with old-script VMs and `INSTALL.md` safety

- **State layout and compatibility (`list`, `ssh`, `dmesg`, `stop`):** Confirmed unchanged layout under `run/NAME/` (`info`, `port`, `qemu.pid`, `disk.qcow2`, `cfg.img`, `xenlab.cfg`, `serial.log`, `serial.sock`, `qmp.sock`); the new `boot` file and extra `info` keys are optional. Verified `xenlab-fix/bin/xenlab list` and `list --running` read-only against live `/srv/qubes-lab/xenlab/run/` (23 stopped old-script VMs, plus live `XL-014-r44` running while `kitrev-1` ran on `XENLAB_RUN=/tmp/kitrev-run`), and reviewed `tB-vms` and `tE-compat` logs showing `list`, `ssh`, `xtf`, `dmesg`, and `stop` succeeding on VMs started by `ORIG/bin/xenlab`, plus rollback compatibility (`ORIG/bin/xenlab` `list`, `ssh`, `copy`, `dmesg` on new-script VMs). Note one crash-reporting caveat on old-script VMs (`R2-N1`).
- **`INSTALL.md` atomicity and safety while lanes run:** Pass.
  - All four expected sha256 digests (`INSTALL.md:19-22`) match `/srv/qubes-lab/xenlab-fix/` verbatim, and both expected image sha512 digests (`INSTALL.md:45-46`) match live `/srv/qubes-lab/xenlab/images/{xen44,xen43}.qcow2` verbatim.
  - Step 1 checks no builder VM (`process=xenlab-build-`) runs before replacing build scripts.
  - Step 2 writes `.XENLAB.SHA512SUMS.new` in `/srv/qubes-lab/xenlab/images/` and renames atomically (`mv -f`) *before* `bin/xenlab` is replaced, and `ORIG/bin/xenlab` ignores the file.
  - Steps 3 and 4 stage `.new` / `.xenlab.new` in the destination directory (`cp -p` + `chmod 0755`) and rename atomically (`mv -f`), with `bin/xenlab` installed last. `/usr/local/bin/xenlab` is a symlink to `/srv/qubes-lab/xenlab/bin/xenlab`, so renaming the target updates it atomically while any already-running bash process continues reading the unlinked old inode.
  - Old `start` (`exec 9> "$RUN/.lock"`) and new `start`/`stop` (`exec 9>> "$LOCK"`) open and `flock` the same `/srv/qubes-lab/xenlab/run/.lock` inode, so concurrent runs during cutover stay serialized.
  - Rollback uses the same atomic `mv -f` from `ORIG/`.

## 3. Targeted checks for cross-lane isolation, Xen cmdline, and crash reporting

- **Cross-lane command routing:** Fixed for dead VMs (`need_vm` enforces `vm_pid`). On `kitrev-1`, running with `XENLAB_RUN=/tmp/kitrev-run` while live lane VM `XL-014-r44` held port `22400` in `/srv/qubes-lab/xenlab/run/`, `free_port` skipped `22400` via `ss -Htln`, assigned `22401` to `kitrev-1`, left `/srv/qubes-lab/xenlab/run/.lock` mtime unchanged, and kept `kitrev-1` absent from live `xenlab list`. After `xenlab stop kitrev-1`, `ssh`, `xtf`, `reboot`, and `console` all refused `kitrev-1` with exit 1. One lock-gap remains on `cmd_start`'s `wait_boot`-failure cleanup (`R2-B2`).
- **Xen command line preservation:** Passed. Starting `kitrev-1` as `root` with `XEN_ARGS='dom0_max_vcpus=2 ept=no-pml'` passed both space-separated options through `sudo -u ubuntu -H env`, `xenlab.cfg`, and GRUB `multiboot2`; `xl info xen_commandline` ended with `... dom0_max_vcpus=2 ept=no-pml`, dom0 booted with 2 vCPUs, `list` displayed `XEN_ARGS=dom0_max_vcpus=2 ept=no-pml`, and `xenlab reboot kitrev-1 debug` preserved both options on the debug hypervisor.
- **Crash reporting:** Found a live-reproduced misreporting defect after a failed `xenlab reboot` (`R2-B1`), plus a non-blocking gap for old-script VMs after watchdog resets (`R2-N1`) and minor regex/missing-log edge cases (`R2-N2`, `R2-N5`).

## Blocking points

### R2-B1. Failed `xenlab reboot` leaves stale `run/NAME/boot`, misreporting the crash as an unexpected reset with the prior boot's `boot_id` and `build`
- **File and lines:** `/srv/qubes-lab/xenlab-fix/bin/xenlab:265-283` (`cmd_reboot`), `:145-148` (`booted_again`), `:322-337` (`cmd_dmesg`), `:383-389` (`cmd_list`)
- **Failing case:** Reproduced live on `kitrev-1`:
  1. Started `kitrev-1` (`xen44 release`), then ran `xenlab reboot kitrev-1 debug`. `run/kitrev-1/boot` recorded `boot_id=3105286d-d674-42aa-9ce6-b8afa03237f7`, `build=debug`, `serial_size=150814`.
  2. Added `dom0_mem=8M,max:8M` to the `xen-release` entry in the throwaway overlay's `/boot/grub/grub.cfg` (standing in for a patched hypervisor that panics on boot, the primary workflow of `README.md:113-124`) and ran `xenlab reboot kitrev-1 release`.
  3. `wait_boot` detected the panic (`Panic on CPU 0: Domain 0 allocation is too small for kernel image`) and exited 1, instructing the lane to run `xenlab dmesg kitrev-1`.
  4. Because `cmd_reboot` never cleared or updated `$d/boot` before calling `wait_boot`:
     - `run/kitrev-1/boot` still contained the pre-reboot `debug` boot's `boot_id`, `build=debug`, and `serial_size=150814`.
     - `xenlab list --running` reported `BUILD = debug  (plain reboot: release)` even though the VM had rebooted into `release` and crashed there.
     - `xenlab dmesg kitrev-1` printed the stale `--- .../boot` header (`boot_id=3105286d-...`, `build=debug`) and emitted a false stderr warning: `xenlab: kitrev-1 booted again after xenlab started or rebooted it (a reset?); the earlier boot is in /tmp/kitrev-run/kitrev-1/serial.log` (because GRUB's `Loading Xen 4.22.0 release ...` from the intentional `xenlab reboot` appeared after byte `150814`).
     - In addition, if an earlier boot in `serial.log` had already crashed before `xenlab reboot`, leaving `serial_size` at the earlier boot causes `serial_tail` to anchor on the old crash instead of the reboot's crash.
- **Proposed fix:**
  1. In `cmd_reboot` right after `systemctl reboot` succeeds or exits `255` (`bin/xenlab:280`, before `wait_boot`), overwrite `$d/boot` with an empty `boot_id`, the requested `$boot_build`, and the new `$from` offset:
     ```bash
     printf 'boot_id=\nbuild=%q\nbooted=\nserial_size=%q\n' "$boot_build" "$from" > "$d/boot"
     ```
  2. In `booted_again` (`bin/xenlab:146`), require a non-empty `boot_id` in `$RUN/$1/boot`:
     ```bash
     booted_again() {
     	[ -f "$RUN/$1/boot" ] && grep -q '^boot_id=.' "$RUN/$1/boot" &&
     		[ "$(tail -c +"$(($(boot_offset "$1") + 1))" "$RUN/$1/serial.log" | grep -ac 'Loading Xen ')" != 0 ]
     }
     ```
  This keeps `list` showing the build the VM actually rebooted into, keeps `serial_tail` scoped to byte `$from`, shows `boot_id=` empty in `dmesg` until `wait_boot` succeeds, and eliminates the false `booted again` warning.

### R2-B2. `cmd_start` calls `remove_vm_files` on `wait_boot` failure without holding `$LOCK`
- **File and lines:** `/srv/qubes-lab/xenlab-fix/bin/xenlab:257,260` (`cmd_start`)
- **Failing case:** `cmd_start` releases `$LOCK` on line 257 (`exec 9>&-`) before calling `wait_boot`, and on `wait_boot` failure line 260 executes:
  ```bash
  secs=$(wait_boot "$name" "" 0 "$build") || { vm_pid "$name" > /dev/null || remove_vm_files "$d"; exit 1; }
  ```
  If `xenlab stop NAME` kills QEMU while `start` #1 is in `wait_boot` and a retry immediately runs `xenlab start NAME ...` (`start` #2), `start` #2 holds `$LOCK` during QEMU's 1-5 s `-mem-prealloc` window (before `-daemonize` writes `qemu.pid`). When `start` #1 wakes from `sleep 1` in `wait_boot`, `vm_pid "$name"` returns 1 (both in `wait_boot` and on line 260), so `start` #1 calls `remove_vm_files "$d"` outside `$LOCK` and unlinks `start` #2's new `disk.qcow2`, `cfg.img`, `serial.sock`, `qmp.sock`, `port`, and `qemu.pid` — reopening the B2 orphan-QEMU race. (In `tE-compat-20261221T110103Z.log`, `start` exited via line 260 at `11:05:49.38` while `stop` still held `$LOCK` until `11:05:49.88`.)
- **Proposed fix:** Re-acquire `$LOCK` before checking `vm_pid` and cleaning up on line 260:
  ```bash
  secs=$(wait_boot "$name" "" 0 "$build") || {
  	exec 9>> "$LOCK"
  	flock 9
  	vm_pid "$name" > /dev/null || remove_vm_files "$d"
  	exit 1
  }
  ```

## Non-blocking points

### R2-N1. `xenlab dmesg` emits no stderr warning when an old-script VM crashes and watchdog-resets
- **File and lines:** `/srv/qubes-lab/xenlab-fix/bin/xenlab:145-148` (`booted_again`), `:327-337` (`cmd_dmesg`)
- **Failing case:** VMs started by `ORIG/bin/xenlab` have neither `-global ICH9-LPC.noreboot=true` (so they still watchdog-reset 45-75 s after a dom0 crash) nor `run/NAME/boot`. When `xenlab dmesg` runs on such a VM after the reset, `xl dmesg` succeeds against the clean second boot (`rc=0`), `booted_again` returns false (`[ -f "$RUN/$1/boot" ]` is false), and `dmesg` exits 0 with empty stderr while burying the crash hundreds of lines above the tail of `serial.log`.
- **Proposed fix:** In `cmd_dmesg`, when `rc=0` (live `xl dmesg` succeeded) and `[ -f "$d/serial.log" ]`, check `crash=$(crash_after "$d/serial.log" "$(boot_offset "$name")")` and if non-empty print a stderr warning noting that `serial.log` contains a crash line and the `xl dmesg` above may come from a later boot.

### R2-N2. `cmd_dmesg` crashes with `awk` exit 2 if `info` exists without `serial.log`
- **File and lines:** `/srv/qubes-lab/xenlab-fix/bin/xenlab:238-256` (`cmd_start`), `:338-339` (`cmd_dmesg`)
- **Failing case:** `cmd_start` writes `$d/info` at line 238 before launching `qemu-system-x86_64` at line 245. If QEMU fails before creating `$d/serial.log`, `remove_vm_files` leaves `$d/info` behind without `$d/serial.log`. Running `xenlab dmesg NAME` then fails in `serial_tail` with `awk: fatal: cannot open file '.../serial.log' for reading: No such file or directory` (exit 2; reproduced on a scratch `XENLAB_RUN`).
- **Proposed fix:** Guard `booted_again` and `serial_tail` in `cmd_dmesg` with `[ -f "$d/serial.log" ]` (printing a note when no `serial.log` exists).

### R2-N3. `cmd_list` fails `df` and prints a blank free-disk field when `$RUN` does not exist yet
- **File and lines:** `/srv/qubes-lab/xenlab-fix/bin/xenlab:393` (`cmd_list`)
- **Failing case:** Running `XENLAB_RUN=/tmp/new-dir xenlab list` before the first `start` prints `df: /tmp/new-dir: No such file or directory` on stderr and `running 0/8; MemAvailable 48 GB;  GB free disk; ksm/run 0` on stdout (reproduced live).
- **Proposed fix:** Pass an existing path to `df` (e.g., `df_dir=$RUN; [ -d "$df_dir" ] || df_dir=$K`).

### R2-N4. `cmd_reboot` waits 60 s on SSH keepalives before `wait_boot` if `systemctl reboot` drops the connection without TCP FIN/RST
- **File and lines:** `/srv/qubes-lab/xenlab-fix/bin/xenlab:19-20,279` (`cmd_reboot`)
- **Failing case:** In our live `kitrev-1` test of a boot-time panic after `xenlab reboot kitrev-1 release`, `reboot` took 75 s to fail instead of ~12 s because `vm_ssh "$name" systemctl reboot` inherited `ServerAliveInterval=15` * `ServerAliveCountMax=4` (60 s) when the guest cut off before `sshd` sent TCP FIN/RST.
- **Proposed fix:** Bound the `systemctl reboot` SSH call with `-o ServerAliveInterval=5 -o ServerAliveCountMax=2` (or `timeout 15`).

### R2-N5. `CRASH_RE` and `booted_again` coverage and anchoring edge cases
- **File and lines:** `/srv/qubes-lab/xenlab-fix/bin/xenlab:18` (`CRASH_RE`), `:147` (`booted_again`)
- **Failing case:** (1) `CRASH_RE` does not match `Kernel panic - not syncing:` (an early Linux dom0 panic before `xen_panic_handler_init` or a hang inside Linux `panic()` before `HYPERVISOR_shutdown`) or `Hardware Dom[0-9]+ shutdown \(unknown reason`. (2) Neither `CRASH_RE` nor `booted_again` anchors the Xen/GRUB line prefix (`^\(XEN\) ` / `^Loading Xen `), so on a `debug` build where Xen echoes `(dN)` guest console lines into `serial.log`, a test printing those strings could falsely trigger crash/reset detection.
- **Proposed fix:** Anchor Xen crash lines with `^\(XEN\) ` (and optionally include `Kernel panic - not syncing:`) and anchor `booted_again` with `grep -ac '^Loading Xen '` (after `tr -d '\r'`).

### R2-N6. Minor races in `build/mkimage.sh` (`finalize` checksum update, `provision` start/wait gap) and `bin/xenlab` (`cmd_stop` `kill -9`)
- **File and lines:** `/srv/qubes-lab/xenlab-fix/build/mkimage.sh:70-73,108-111`, `/srv/qubes-lab/xenlab-fix/bin/xenlab:362`
- **Failing case:**
  1. `mkimage.sh:108-111`: Concurrent `mkimage.sh xen44 finalize` and `xen43 finalize` runs (building both images as mentioned in `README.md:182`) both write to the shared temp file `$K/images/XENLAB.SHA512SUMS.new` with no lock or `.$NAME` suffix, and can overwrite each other's checksum line (or advance `XENLAB.SHA512SUMS` mtime past the other image before its new hash is written).
  2. `mkimage.sh:70-73`: Launching `setsid nohup bash /root/provision.sh ... &` in SSH session 1 and polling `pgrep -f "^bash /root/provision.sh"` in SSH session 2 has a narrow race if `/root/provision.log` already ends with `provision $NAME finished` from a prior run and session 2 runs before `setsid`/`nohup` finishes `exec`ing `bash`.
  3. `bin/xenlab:362` (pre-existing): `kill -0 "$pid" 2> /dev/null && kill -9 "$pid"` aborts `cmd_stop` under `set -e` before `remove_vm_files` if `$pid` exits between `kill -0` and `kill -9`.
- **Proposed fix:** Lock `$K/images/.XENLAB.SHA512SUMS.lock` and write `$sums.$NAME.new` in `mkimage.sh finalize`; start `provision.sh` and poll in a single SSH invocation (or append a start line before returning from SSH #1); change `bin/xenlab:362` to `kill -0 "$pid" 2> /dev/null && { kill -9 "$pid" 2> /dev/null || true; }`.
