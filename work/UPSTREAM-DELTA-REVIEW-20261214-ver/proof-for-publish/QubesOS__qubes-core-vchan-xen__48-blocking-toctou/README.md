# QubesOS/qubes-core-vchan-xen#48: live verification of blocking-wrapper ring-index TOCTOU

Upstream base tested: `QubesOS/qubes-core-vchan-xen` `main` at `866285adb87896e3e25d97c5865e3fef1ec73689` (commit `4a64dca06b52` from #48, fixing `QubesOS/qubes-issues#9884`).

Environment: nested Qubes OS 4.3.2 lab (`dom0` Linux `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, stock `qubes-core-dom0-4.3.53-1.fc41.noarch`, stock `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `qubes-libvchan-xen` built as RPM `4.2.8.866285a-1.fc41.x86_64` vs `4.2.8.866285a.fix-1.fc41.x86_64`; KSM was on at L0, no timing or memory-accounting benchmark is claimed). Qube names in the published logs are mapped consistently from temporary test names to role names (`work`, `peer`) and scratch paths to `/root/repro`. Date: 2026-12-14.

## Defect verified

In `vchan/io.c` (`libvchan_write` :240/:249, `libvchan_send` :267/:273, `libvchan_read` :284/:291, `libvchan_recv` :310/:317), the wrapper checks ring space or data with `libxenvchan_buffer_space()` / `libxenvchan_data_ready()` and then calls blocking `libxenvchan_*()`. `libxenvchan` re-reads the guest-writable shared ring indices (`wr_cons` / `rd_prod`). If a peer flips its index between the two checks, `libxenvchan_*()` enters `libxenvchan_wait()` (`evtchn_read` on `/dev/xen/evtchn` alone), bypassing `#48`'s `@releaseDomain` poll. Destroying the guest with `qvm-kill` then leaves the dom0 process blocked in `evtchn_read` and the dead domain stuck as `(null)` in `xl list` until `kill -9`.

This is a reliability bug, not a security vulnerability under the Qubes threat model (no cross-qube confidentiality or integrity impact; only the misbehaving qube's own dom0 helper and `(null)` domain are affected, and it is not a regression relative to pre-#48).

## Three-arm result

| Arm | Package | Real unmodified `qrexec-daemon` (port 512) | Direct `libvchan_{send,write,recv,read}` |
|---|---|---|---|
| Arm 1 (baseline) | `4.2.8.866285a-1` | Parked in `evtchn_read` in 0.6 s (`pid 4072`); still STUCK 10 s after `qvm-kill`, leaving `(null)` domid 1 until `kill -9` (`qrexec-daemon-3arms.log`) | All 4 hit `evtchn_read`; `send` and `read` stayed STUCK 10 s after `qvm-kill`, leaving `(null)` domid 12 until `kill -9` (`arm1-direct-baseline.log`) |
| Arm 2 (patched) | `4.2.8.866285a.fix-1` (`fix.patch`) | Never entered `evtchn_read` (`poll_schedule_timeout`); exited cleanly after `qvm-kill` (`Error while vchan recv params, exiting`), zero `(null)` domain (`qrexec-daemon-3arms.log`) | `saw_evtchn_read=NO` across all 4; `STUCK_COUNT=0` after `qvm-kill`, zero `(null)` domain (`arm2-direct-patched.log`) |
| Arm 3 (revert) | `4.2.8.866285a-1` | Parked in `evtchn_read` in 3.1 s (`pid 6030`); still STUCK 10 s after `qvm-kill`, leaving `(null)` domid 3 until `kill -9` (`qrexec-daemon-3arms.log`) | `send` and `recv` hit `evtchn_read`; `recv` stayed STUCK 10 s after `qvm-kill`, leaving `(null)` domid 18 until `kill -9` (`arm3-direct-revert.log`) |

## Additional checks

- Control arm (honest blocked peer on baseline `866285a`): exited in 2.381 s after `qvm-kill`, zero `(null)` domain (`arm1-direct-baseline.log`).
- Xen 4.19 `@releaseDomain` regression checks on `qrexec-daemon`: shutting down a second qube (`peer`) caused `cpu_ticks_delta=0` (no `ppoll()` spin), and `qvm-pause` / `qvm-unpause` kept `qrexec-daemon` alive and responsive (`arm1-direct-baseline.log`).
- Per-vchan overhead observed on `qrexec-daemon` with `#48`: `Threads: 2` (+1 libxenstore watch reader thread) and +4 file descriptors (`eventpoll`, watch pipe pair, second xenstore socket) (`qrexec-daemon-3arms.log`).
- Must-keep-working checks on Arm 2 (patched): `qvm-run`, `qubes.WaitForSession`, 50 MiB bidirectional qrexec roundtrip (SHA-256 match), `qvm-pause` / `qvm-unpause` mid-`qvm-run`, `qrexec-client -w 5` against SIGSTOP'd `qubes-qrexec-agent` (`rc=125`, `elapsed_s=5`, `vchan connection timeout`), and clean `qvm-shutdown --wait` (`arm2-direct-patched.log`, `arm3-direct-revert.log`).
- Compile checks: clean under `-Wall -Wextra -Werror` (default Xen 4.21 headers, `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH`, and `-DCONFIG_STUBDOM` syntax check) (`compile-matrix.log`).

## Scope and limitations

- Tested on Xen 4.19.6 (plain `@releaseDomain` watch); Xen 4.22 `@releaseDomain/<domid>` was compile-checked only.
- Other dom0 vchan daemons (`qubesdb-daemon`, `qubes-guid`, `pacat-simple-vchan`) were audited in source for `libvchan_fd_for_select()` and `fork()` compatibility, not run with custom guest probes.

## Files

- `fix.patch` — clears `xenvchan->blocking` around `libxenvchan_{write,send,read,recv}()` in `vchan/io.c`
- `repro/vchan_dom0_test.c`, `repro/vchan_guest_flipper.c`, `repro/qrexec_recv_probe.c` — robustness test programs
- `qrexec-daemon-3arms.log`, `arm1-direct-baseline.log`, `arm2-direct-patched.log`, `arm3-direct-revert.log`, `compile-matrix.log` — verbatim logs (role-mapped)
