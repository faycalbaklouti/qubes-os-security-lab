VERDICT: accept

Independent second-family re-review (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) of the round-2 fixes produced by `XEN-LABKIT-FIX2-20261221` (100% `claude-opus-5-5`: 117 `anthropic` + 162 `ai-gateway-anthropic` assistant messages verified in `/srv/lanes/XEN-LABKIT-FIX2-20261221/out.jsonl`) in `/srv/qubes-lab/xenlab-fix2/`:

- `bin/xenlab`: sha256 `dc4dd0aecd296c6f65c84c20dc0ea0b73a0eb11881d820c803115b1710aa04f7`
- `build/mkimage.sh`: sha256 `6f020ce1252b4442f99abdb28c0f1536525ff1ea8443351a2a907e7740bc8173`
- `build/provision.sh`: sha256 `b208bc80b58c05e6ddb32d8022c3d1edd40468d47c60faf99653f8c6ba124046`
- `build/08_xenlab`: sha256 `e62384146a1621a6bb5fcbb1fa31591bf85810cc4fc42dd6c78bae4a0bfd5615`
- `README.md`: sha256 `f532154be9ebec6404afd9b7a313fb82995bbe4ba133300b4e0e7e9cc438208e`

Artifact checks passed: `PATCH.diff` matches `diff -ru -x ORIG ORIG .` in `/srv/qubes-lab/xenlab-fix2/` byte-for-byte, `FULL-vs-live.diff` matches `diff -ru -x ORIG -x images -x keys -x run -x src xenlab xenlab-fix2` in `/srv/qubes-lab/` byte-for-byte, `xenlab-fix2/ORIG/` matches round 1 (`/srv/qubes-lab/xenlab-fix/`) byte-for-byte, `/srv/qubes-lab/xenlab-fix/ORIG/` matches live `/srv/qubes-lab/xenlab/` byte-for-byte, and `bash -n` plus `shellcheck -S warning` (0.9.0) are clean on all scripts. One isolated VM (`kitrev-1` under `XENLAB_RUN=/tmp/kitrev3-run`) was tested live and stopped cleanly without touching the live kit, `run/.lock`, or any other VM.

Both blocking points (`R2-B1`, `R2-B2`) and all six non-blocking points (`R2-N1` to `R2-N6`) are fixed, along with two additional real races FIX2 caught during testing (a dying `start` #1 adopting `start` #2's QEMU, and a reset during `reboot` silently booting the default build). No blocking defects remain; four narrow edge cases are recorded below as non-blocking follow-ups (`R3-N1` to `R3-N4`).

## 1. Point-by-point status against `XEN-LABKIT-REV2-20261221/REVIEW.md`

| Point | Status | Lines in `/srv/qubes-lab/xenlab-fix2/` | Notes |
|---|---|---|---|
| `R2-B1` (failed `xenlab reboot` leaves stale `run/NAME/boot`, causing wrong `build` and false reset warning) | **fixed** | `bin/xenlab:127-135,146-159,308-309`, `README.md:30,152` | `cmd_reboot:309` writes a pending `boot` record (`boot_id=`, `build=$boot_build`, `booted=`, `serial_size=$from`) after `systemctl reboot` returns 0/255 and before `wait_boot`. `booted_again:154-159` sets `own=1` when `boot_id` is empty and requires `xen_loads > own`, eliminating the false warning on a single crashed boot while keeping a real reset during that pending boot visible. Verified live on `kitrev-1` (broken `xen-release` reboot into `Panic on CPU 0`: `boot` updated to `boot_id=`, `build=release`, `serial_size=151306`; `list --running` showed `release`; `dmesg` showed the panic at lines 118-119 with no false `booted again` stderr warning). |
| `R2-B2` (`cmd_start` calls `remove_vm_files` on `wait_boot` failure without holding `$LOCK`) | **fixed** | `bin/xenlab:195-202,275,278-284` | `cmd_start:279-283` re-acquires `exec 9>> "$LOCK"; flock 9` before `vm_pid "$name" > /dev/null || remove_vm_files "$d"`. In addition, `wait_boot:197,201` captures QEMU's PID and verifies `[ "$(vm_pid "$name")" = "$pid" ]` after every `boot_id` probe, closing the second half of the race where a stopped-and-restarted `start` #1 adopted `start` #2's VM and overwrote `boot`. Verified in `tV2-race.log`, `tV2b-delete.log`, and `tV4-lock.log`. Minor residual PID-capture/probe ordering edges are noted under `R3-N4`. |
| `R2-N1` (`dmesg` emits no stderr warning when an old-script VM crashes and watchdog-resets) | **fixed** | `bin/xenlab:346,367-372`, `README.md:44` | When `booted_again` is false, `xl dmesg` succeeded (`rc=0`), and `crash_after "$d/serial.log" "$(boot_offset "$name")"` is non-empty, `cmd_dmesg:369-371` warns on stderr with the crash line (`serial.log has a crash, so this xl dmesg is from a later boot (a reset?)`). Verified on an old-script VM in `tV3-crash.log` after a `sysrq` dom0 crash and 54 s watchdog reset. |
| `R2-N2` (`dmesg` fails with `awk` exit 2 when `info` exists without `serial.log`) | **fixed** | `bin/xenlab:360-366` | `cmd_dmesg` branches on `[ -f "$d/serial.log" ]`; when absent on a non-running VM it prints `NAME is not running, and its QEMU left no serial log` and returns 1 without invoking `booted_again` or `serial_tail`. |
| `R2-N3` (`list` fails `df` and prints a blank free-disk field when `$RUN` does not exist yet) | **fixed** | `bin/xenlab:406,428-431` | `cmd_list` falls back to `disk=$K` when `[ ! -d "$disk" ]`. Verified live with `XENLAB_RUN=/tmp/kitrev3-missing /srv/qubes-lab/xenlab-fix2/bin/xenlab list` (exit 0, `65 GB free disk`, empty stderr). |
| `R2-N4` (`cmd_reboot` waits 60 s on SSH keepalives if `systemctl reboot` drops without TCP FIN/RST) | **fixed** | `bin/xenlab:303-306` | `cmd_reboot:305` prepends `-o ServerAliveInterval=5 -o ServerAliveCountMax=2` ahead of `"${SSH_OPTS[@]}"`. Verified with `ssh -G` on `aws` that OpenSSH resolves `serveraliveinterval 5`, `serveralivecountmax 2`, `connecttimeout 5`. (A related 60 s keepalive remains on `boot_id`; see `R3-N4`.) |
| `R2-N5` (`CRASH_RE` and `booted_again` coverage and anchoring edge cases) | **fixed** | `bin/xenlab:17-20,146-149,158`, `README.md:36` | `CRASH_RE` now anchors at line start with optional `(XEN) ` and `[...]` timestamp prefixes, excludes guest `(dN) ` lines, and includes `Kernel panic - not syncing:`. `xen_loads:147-149` strips `\r` and anchors `^Loading Xen `. Checked all 42 live `/srv/qubes-lab/xenlab/run/*/serial*.log` files (48 `Loading Xen` lines, 0 non-anchored) and verified `Kernel panic - not syncing:` raw `\r\r\n` bytes in `run-kitfix` serial logs match cleanly after `tr -d '\r'`. |
| `R2-N6` (concurrent `mkimage.sh finalize`, `provision` start/wait gap, `cmd_stop` `kill -9` under `set -e`) | **fixed** | `build/mkimage.sh:69-78,111-122`, `bin/xenlab:392-398` | `mkimage.sh finalize` serializes image placement and checksum updates under `images/.XENLAB.SHA512SUMS.lock` (40/40 concurrent runs clean in `tM-mkimage.log`; one minor mtime nit is in `R3-N2`). `mkimage.sh provision` starts `provision.sh` and calls `wait $!` in one SSH session (confirmed on `aws` that `setsid` in a non-interactive background job execs in place without forking, so `wait $!` genuinely waits). `cmd_stop:393,398` tolerates QEMU exiting before `kill` or `kill -9`. |
| Extra (`wait_boot` reset check during `start`/`reboot`) | **added** | `bin/xenlab:146-149,205-206`, `README.md:36` | `wait_boot:205-206` stops waiting if `xen_loads` after `$from` exceeds 1, preventing a reset during `reboot NAME debug` from silently reporting `debug` while `release` runs. One check-ordering edge is noted in `R3-N1`. |

## 2. Backward compatibility with old-script VMs and `INSTALL.md` safety

- **State layout and compatibility (`list`, `ssh`, `dmesg`, `stop`):** Pass.
  - Layout under `run/NAME/` is unchanged (`info`, `port`, `qemu.pid`, `disk.qcow2`, `cfg.img`, `xenlab.cfg`, `serial.log`, `serial.sock`, `qmp.sock`); `boot` and the extra `info` keys remain optional.
  - Verified read-only `/srv/qubes-lab/xenlab-fix2/bin/xenlab list --running` against live `/srv/qubes-lab/xenlab/run/`, accurately listing the two running old-script VMs (`XL-006-a` on `22403`, `XL-017-r44` on `22400`) alongside host free memory, disk, and `ksm/run 0`.
  - Verified live end-to-end on `kitrev-1` (`XENLAB_RUN=/tmp/kitrev3-run`): started `kitrev-1` with a copy of live `/srv/qubes-lab/xenlab/bin/xenlab` (only `RUN` redirected and `>>` on the shared lock), producing an authentic old-script state dir (5-line `info`, no `boot`, no `ICH9-LPC.noreboot`), then ran fixed `xenlab-fix2/bin/xenlab` `list --running`, `ssh` (`uname -r`, `xl dmesg`), `dmesg` (exit 0, empty stderr, 22401 bytes), and `stop` (exit 0, overlay deleted, serial log kept).
  - Rollback compatibility holds: `/srv/qubes-lab/xenlab-fix/ORIG/` matches live `/srv/qubes-lab/xenlab/` byte-for-byte, and original `list`/`ssh`/`copy`/`dmesg`/`stop` tolerate the extra `info` fields and `boot` file.
- **`INSTALL.md` atomicity and safety while lanes run:** Pass.
  - All four expected sha256 digests (`INSTALL.md:19-22`) match `/srv/qubes-lab/xenlab-fix2/` verbatim, and both expected sha512 digests (`INSTALL.md:45-46`) match live `/srv/qubes-lab/xenlab/images/{xen44,xen43}.qcow2` verbatim.
  - Step 1 verifies no builder VM (`process=xenlab-build-`) runs before replacing `build/mkimage.sh` and `build/provision.sh`.
  - Step 2 writes `.XENLAB.SHA512SUMS.new` in `/srv/qubes-lab/xenlab/images/` and renames atomically (`mv -f`) before `bin/xenlab` is replaced; the live script ignores the file.
  - Steps 3 and 4 stage `.new` / `.xenlab.new` in the destination directory (`cp -p`, plus `chmod 0755` for `bin/xenlab`) and rename atomically (`mv -f`), installing `bin/xenlab` last. `/usr/local/bin/xenlab` is a symlink to `/srv/qubes-lab/xenlab/bin/xenlab`, so renaming updates it atomically while any already-running bash process keeps reading the old inode.
  - Original `cmd_start` (`exec 9> "$RUN/.lock"`) and new `cmd_start`/`cmd_stop` (`exec 9>> "$LOCK"`) open and `flock` the same `/srv/qubes-lab/xenlab/run/.lock` inode, so starts and stops stay serialized across cutover.

## 3. Targeted checks for cross-lane isolation, Xen cmdline, and crash reporting

- **Cross-lane command routing:** Safe. `need_vm` enforces `vm_pid "$1" > /dev/null`, `free_port` skips listening ports via `ss -Htln` under `$LOCK`, `cmd_start` re-acquires `$LOCK` before failure cleanup, and `wait_boot` verifies QEMU's PID matches `$pid` after every `boot_id` call (verified in `tV2-race.log`, `tV3-crash.log`, `tV4-lock.log`, and our `kitrev-1` run where `kitrev-1` took `22401` while live `XL-017-r44` held `22400` and `XL-006-a` held `22403`).
- **Xen command line preservation:** Passed live on `kitrev-1`. Running `sudo env XENLAB_RUN=/tmp/kitrev3-run XEN_ARGS='dom0_max_vcpus=2 ept=no-pml' /srv/qubes-lab/xenlab-fix2/bin/xenlab start kitrev-1 xen44 release` passed both options through `sudo -u ubuntu -H env`, `xenlab.cfg`, and GRUB `multiboot2`; `xl info` reported `xen_commandline` ending with `dom0_max_vcpus=2 ept=no-pml`, `xl list Domain-0` showed 2 vCPUs, and `xenlab reboot kitrev-1 debug` preserved both options on the `debug=y` hypervisor.
- **Crash reporting:** Passed on all normal and realistic failure paths (halted boot panic, failed `reboot`, dom0 `Kernel panic` + `Hardware Dom0 crashed`, old-script watchdog reset, and reset during `reboot` caught while waiting). One narrow check-ordering edge in `wait_boot` (`R3-N1`) and one `start`-reset `dmesg` edge (`R3-N3`) are noted below as non-blocking.

## Blocking points

None.

## Non-blocking points

### R3-N1. `wait_boot` breaks on a new `boot_id` before checking `crash_after` and `xen_loads`
- **File and lines:** `/srv/qubes-lab/xenlab-fix2/bin/xenlab:198-206` (`wait_boot`)
- **Failing case:** In `wait_boot`, line 202 runs `[ -n "$id" ] && [ "$id" != "$old" ] && break` before `crash_after` (`:203`) and `xen_loads` (`:205`). If a VM resets during `start` or `reboot` (e.g., an early triple fault during `reboot NAME debug`, falling back to `release`) and the second boot is already answering SSH on the first `boot_id` probe after the reset (for example if `systemctl reboot` waited 10-15 s on keepalives or the caller was delayed on a loaded host), `wait_boot` breaks out without checking `crash_after` or `xen_loads`, writes `build=debug` with the post-reset `boot_id` and post-reset `serial_size` to `run/NAME/boot`, and exits 0. Because `serial_size` advances past both `Loading Xen` lines, `booted_again` and `dmesg` then also stay silent. Reproduced deterministically by sourcing `wait_boot` from `xenlab-fix2/bin/xenlab` against FIX2's post-reset log (`serial-20261221T124632Z.log`, `xen_loads=2` after byte 69317) and crash+reset log (`serial-20261221T131002Z.log`): `wait_boot` exited 0 in both cases and wrote `build=debug`, `serial_size=152948` / `141863`, after which `booted_again` returned false. (Non-blocking because a real `xen44` shutdown + reset + second boot takes ~20 s, longer than the 10 s `systemctl reboot` keepalive timeout, and `ICH9-LPC.noreboot=true` keeps crashed VMs halted so `boot_id` fails and reaches lines 203-206 in normal operation.)
- **Proposed fix:** Move the `crash_after` and `xen_loads` checks immediately above the `break` line in `wait_boot`:
  ```bash
  		[ "$(vm_pid "$name")" = "$pid" ] || die "$name: QEMU exited; see $d/serial.log"
  		crash=$(crash_after "$d/serial.log" "$from")
  		[ -z "$crash" ] || die "$name: crashed while booting: $crash; the VM still runs (xenlab dmesg $name, xenlab stop $name)"
  		[ "$(xen_loads "$d/serial.log" "$from")" -le 1 ] ||
  			die "$name: GRUB loaded Xen again while booting (a reset?); the VM still runs (xenlab dmesg $name, xenlab stop $name)"
  		[ -n "$id" ] && [ "$id" != "$old" ] && break
  ```

### R3-N2. `mkimage.sh finalize` calls `touch "$sums"` before replacing `XENLAB.SHA512SUMS`, briefly marking the old hash current for the new image
- **File and lines:** `/srv/qubes-lab/xenlab-fix2/build/mkimage.sh:111-121`
- **Failing case:** Lines 117-118 touch and move `$NAME.qcow2.new` into `$NAME.qcow2` so the image is newer than `XENLAB.SHA512SUMS` until its new line is written (as stated on lines 112-113). However, line 119 runs `touch "$sums"` on the existing `XENLAB.SHA512SUMS` (which still contains the old hash) before lines 120-121 write and move `$sums.new`. In that millisecond window, `[ "$K/images/$1.qcow2" -nt "$sums" ]` in `image_sum` evaluates false and returns the stale sha512 instead of `unknown` (reproduced deterministically in `/tmp`).
- **Proposed fix:** Drop `touch "$sums"` on line 119 and guard `grep -v` on line 120:
  ```bash
  	{ [ ! -f "$sums" ] || grep -v "  $NAME.qcow2\$" "$sums" || true; echo "${sum%% *}  $NAME.qcow2"; } > "$sums.new"
  	mv -f "$sums.new" "$sums"
  ```

### R3-N3. `cmd_start` writes no pending `run/NAME/boot`, so `dmesg` does not repeat the reset warning after a triple-fault reset during `start`
- **File and lines:** `/srv/qubes-lab/xenlab-fix2/bin/xenlab:154-159,274-279,367-372`
- **Failing case:** If `xenlab start NAME ...` hits a triple-fault reset (2 `Loading Xen` lines, no crash line), `wait_boot` exits 1 with `GRUB loaded Xen again while booting (a reset?); the VM still runs (xenlab dmesg NAME, xenlab stop NAME)` without creating `run/NAME/boot`. When the lane then runs `xenlab dmesg NAME`, `xl dmesg` succeeds on the second boot (`rc=0`), `booted_again` returns 1 because `run/NAME/boot` is absent, and `crash_after` is empty, so `dmesg` exits 0 with empty stderr and prints only the last 120 lines of `serial.log`.
- **Proposed fix:** Write the pending boot record (`printf 'boot_id=\nbuild=%q\nbooted=\nserial_size=0\n' "$build" > "$d/boot"`) in `cmd_start` right after QEMU starts (before `exec 9>&-`). `remove_vm_files` already cleans it up if QEMU exits, single-load crashed starts remain unaffected (`own=1`, `1 -gt 1` false), and old-script VMs still have no `boot` file.

### R3-N4. Minor PID-capture and SSH keepalive edges in `cmd_start`, `cmd_reboot`, and `wait_boot`
- **File and lines:** `/srv/qubes-lab/xenlab-fix2/bin/xenlab:122-124,195-201,275,305-310`
- **Failing case:** (1) `cmd_start` releases `$LOCK` (`:275`) before `wait_boot` reads `pid=$(vm_pid "$name")` (`:197`), and `cmd_reboot` writes `$d/boot` (`:309`) and reads `pid` (`:197`) after `systemctl reboot` (`:305`), leaving narrow windows if a concurrent `stop` + `start` replaces `NAME` during those moments. (2) Inside `wait_boot:199-201`, `boot_id "$name"` runs before `[ "$(vm_pid "$name")" = "$pid" ]`; if QEMU dies via SIGKILL (leaving `port`) and another VM reuses that port, `wait_boot` runs one read-only `cat /proc/sys/kernel/random/boot_id` over SSH (or waits up to 5 s) before line 201 catches the dead PID and aborts. (3) `boot_id` (`:123`) inherits `SSH_OPTS`'s 60 s keepalive (`15 * 4`), so if it connects to the dying old boot right after `systemctl reboot` returns 0 and the NIC drops without FIN/RST, the first probe can stall for ~60 s.
- **Proposed fix:** Pass the expected QEMU `pid` (captured under `$LOCK` in `cmd_start` and before `systemctl reboot` in `cmd_reboot`, checking it before writing `$d/boot`) into `wait_boot`, check `[ "$(vm_pid "$name")" = "$pid" ]` before as well as after `boot_id`, and give `boot_id` `-o ServerAliveInterval=5 -o ServerAliveCountMax=2`.
