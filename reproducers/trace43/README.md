# Trace 43 live Qubes OS 4.3.2 harness (`qubes-gui-daemon` `4.3.20-1.fc41`: `QSB-128` `#11316`, `08-MEDIUM` `P4-01` workaround, and `47-MEDIUM` `P4-02` `_NET_WORKAREA`)

This folder contains the guest C test programs, the `dom0` Python X11 measurement driver, and the `dom0` shell script that recorded [`43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt`](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt) / [`.cast`](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.cast) and its [10 full-screen `:0` PNG screenshots](../../traces/43-shots/) on Qubes OS 4.3.2.

## Verified `gui-override-redirect` CLI and config mechanism

- `qvm-features <qube> gui-override-redirect disabled` reaches `qubes-guid` through a configuration file, **not** through a command-line flag: `qvm-start-daemon` (`qubesadmin/tools/qvm_start_daemon.py` in `qubes-core-admin-client-4.3.36-1.fc41`, `common_guid_args()`) writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<domid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<domid>`.
- `qubes-guid` also accepts the long command-line option `--override-redirect=disabled` (`gui-daemon/xside.c` line 4258 in upstream `v4.3.20`, handled at line 4556). **There is no short option:** `'r'` is omitted from `optstring` (`xside.c` line 4282 in upstream `v4.3.20`), and the official signed `4.3.18` and `4.3.20` binaries reject both `-o` and `-r` as invalid options (`qubes-guid: invalid option -- 'o'` / `invalid option -- 'r'`).

## Safety, package freshness, and lab-assisted setup (8 steps)

Run only on a dedicated Qubes OS 4.3.2 test machine against a throwaway offline red AppVM (`t43-gui-vm`, `netvm=""`). Notice that the script pauses the `dom0` `qvm-start-daemon --all` watcher while running and turns off `xfce4-screensaver` / DPMS screen blanking on `:0`.

All eight lab-assistance and scope steps in this harness are disclosed below:

1. **Stopped guest `qubes-gui-agent.service`:** Inside `t43-gui-vm`, `qubes-gui-agent.service` was stopped (as `root`, matching the compromised-qube threat model) so custom raw-vchan C helpers (`t43_guest_popup_and_p402` and `t42_guest_icccm`) could speak the GUI protocol directly on Xen `vchan` port `6000`.
2. **Stubbed `/etc/qubes-rpc/qubes.SetMonitorLayout`:** Inside `t43-gui-vm`, `/etc/qubes-rpc/qubes.SetMonitorLayout` was replaced by a shell stub (`cat >/dev/null; exit 0`) so `qvm-start-daemon` returned immediately without waiting on the stopped GUI agent.
3. **Paused `qvm-start-daemon --all` (`SIGSTOP`) and disabled `:0` screen blanking:** In `dom0`, `run_trace_43.sh` sent `SIGSTOP` to `qvm-start-daemon --all` for the duration of the run (resuming it with `SIGCONT` in cleanup) so the background watcher did not auto-launch `qubes-guid`, and stopped `xfce4-screensaver` / disabled X11 DPMS blanking on `:0`.
4. **Side-by-side RPM extraction and in-process `qvm_start_daemon.GUI_DAEMON_PATH` override on a running VM:** `dom0` `/usr` stayed on `current` (`qubes-gui-daemon-4.3.18-1.fc41`; `dom0` was not upgraded system-wide to `security-testing`). The official Qubes-signed `qubes-gui-daemon-4.3.20-1.fc41` RPM (`7f3fada4`) was unpacked into `/var/tmp/t43/v4320-rpm/` (mode `0755`, without setuid root; `qubes-guid` drops privileges right after opening vchan). In Run B2, `qubesadmin.tools.qvm_start_daemon.GUI_DAEMON_PATH` was overridden in-process to `/var/tmp/t43/v4320-rpm/usr/bin/qubes-guid` against the already-running `t43-gui-vm`; installing `4.3.20` RPMs over `/usr` and a full reboot of the qube were not tested.
5. **Manual foreground `qubes-guid` invocation:** In Part A (A1, A2), Part B Runs B1 and B3, and Part C (C1–C4), `qubes-guid` was launched manually in the foreground as user `user` (`runuser -u user -- ... qubes-guid -f ...`).
6. **Popup stacking and `1x1`-image scope in Part A:** Before reading pixels in Part A, `t43_dom0_suite.py` raised the popup (`stack_mode=Above`). Part A ran the `1x1`-SHM-before-map popup live on `:0` (`0/1264 -> 1264/1264`); the zero-image popup variant was re-checked in `Xvfb` only.
7. **Trial-0 PNG screenshots vs trace-text measurements for Trials 1–4 and Run B3:** Full-screen `1280x800` `:0` PNG screenshots (`43-shots/`) were saved for Part A (A1, A2) and Trial 0 of Runs B1 and B2 (`10` PNGs total); Trials 1–4 of B1/B2 and all 5 trials of Run B3 were recorded as live X11 trace-text measurements.
8. **Teardown (`qvm-shutdown --wait || qvm-kill` fallback) and `/var/tmp/t43` cleanup:** Teardown ran `qvm-shutdown --wait t43-gui-vm || qvm-kill t43-gui-vm` (`qvm-kill` fallback if `qvm-shutdown` times out; in Trace 43 `qvm-shutdown --wait` completed in ~21s) followed by `qvm-remove -f t43-gui-vm`. `/var/tmp/t43` was removed on `dom0` by hand after extracting the recorded `.txt`, `.cast`, and `43-shots/` files.

### Additional notes on the recorded trace

- **Part C runs on isolated `Xvnc :99` (`dom0`-only, no security impact):** `_NET_WORKAREA` and `_NET_CURRENT_DESKTOP` mutations for `P4-02` run on a separate `Xvnc :99` server preloaded with `/usr/lib64/qubes-gui-daemon/shmoverride.so` (`/var/run/qubes/shm.id.99`), leaving `:0` root properties and `/var/run/qubes/shm.id.0` untouched across Part C. After Run C2 prints `DOM0_P402_RESULT guid_state=EXITED exit_code=1 guest_vchan=VCHAN_CLOSED`, lines 185–189 show a harmless Python `BrokenPipeError` during teardown because `finally:` wrote `QUIT` to a guest helper that had already exited on `VCHAN_CLOSED`.
- **Historical `dom0` `/usr/sbin/qubesdb-daemon` note at the time of Trace 43 (`02:43 UTC`):** `rpm -V` in Trace 43 checked `qubes-gui-daemon qubes-gui-dom0 qubes-db-dom0` (all clean). At `02:43 UTC` on 9 December 2026, `/usr/sbin/qubesdb-daemon` (owned by `qubes-db`) was still the 3 December Trace 26 `#11322`-patched `4.3.3` binary (`46b2bb70…`) prior to its `04:31 UTC` restoration to the stock symlink `../bin/qubesdb-daemon`; this does not affect `qubes-guid` measurements.

## Building the guest C helpers and staging `/var/tmp/t43`

Compile the two guest C helpers inside a Fedora 44 build environment with `gcc`, `qubes-libvchan-xen-devel`, `xen-devel`, and `qubes-gui-common-devel` (`qubes-gui-protocol.h` from `qubes-gui-common` `v4.3.1`):

```bash
gcc -O2 -Wall -Wextra -Werror $(pkg-config --cflags vchan-xen) t43_guest_popup_and_p402.c \
    $(pkg-config --libs vchan-xen xengnttab) -o t43_guest_popup_and_p402
# Fedora 44 gcc 16.2.1-3 output SHA-256: 8cbb58e212624757e84df323a63bb7f7c51b740366d680523bf45dfc1f7f54e7

gcc -O2 -Wall -Wextra -Werror $(pkg-config --cflags vchan-xen) t42_guest_icccm.c \
    $(pkg-config --libs vchan-xen xengnttab) -o t42_guest_icccm
# Fedora 44 gcc 16.2.1-3 output SHA-256: 83129ced737688304fd5cdda8379809d9005f004517ac2c2e0c930a4f3732392
```

Before running `run_trace_43.sh` (directly or via `record_trace_43_dom0.py`), stage these prerequisites in `/var/tmp/t43/` on `dom0`:

- `rpms/qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm` (official R4.3 `security-testing` / `current-testing` RPM, SHA-256 `4450b097c85459c1e4abc4d1d4101d59d7b20787d8ec1e94311f8fdf1efca936`) and `rpms/qubes-gui-dom0-4.3.20-1.fc41.x86_64.rpm` (`30f023ad99ba9bc43570b3fff52648abde9a30bec94d375091d9e92c46328653`, signature-checked with `rpm -K -v`).
- `qubes-guid.plain-v4318-post-p4` (`770320dee8293dc633e4f0e04b0fb5959fb43aa86ea733f9fb4f1285b940dd62`) and `qubes-guid.plain-v4320-post-p4` (`ed5197145fdb14cd8a64afd6f50d0b02e43e2f5e9f97c4b5f0dd84b43b4e53b0`), built on 6 December 2026 (`F1`-revised; patch text published 8 December 2026): `v4.3.20` plus [`qubes-gui-daemon-p4-r43-upstream.patch`](../../patches/verified/post-saturation/p4-gui-x11/qubes-gui-daemon-p4-r43-upstream.patch), and `v4.3.18` plus `plain-v4318-p4.patch` (the same added and removed lines, fitted to `4.3.18`; not published; SHA-256 `91287c0c2034052425630252be25a8fbbdb33ef2c44fa39852199739154e40cb`).
- Compiled guest helpers `t43_guest_popup_and_p402` (`8cbb58e2…`) and `t42_guest_icccm` (`83129ced…`), plus `t43_dom0_suite.py` (`b258ab7d…`) and `run_trace_43.sh` (`c32ddd50…`).

## Files

| File | SHA-256 | Role |
|---|---|---|
| [`t43_guest_popup_and_p402.c`](t43_guest_popup_and_p402.c) | `4dd34d5a6189de85a7537929451acf844902f7a233dc32eca982fb06237dc05d` | Guest C helper (`--qsb128` for `#11316` `200x120+200+200` `override_redirect=1` `1x1`-SHM-before-map + interior update; `--p402` for `P4-02` Xen vchan window map & connection liveness check). |
| [`t42_guest_icccm.c`](t42_guest_icccm.c) | `e06560897c0d2df5063e40b6041c00c98119b2f1823be6a0c35dd7530485c0c3` | Guest C helper from Trace 42 for 5-trial `P4-01` ICCCM minimize/unmap/override-redirect sequence. |
| [`t43_dom0_suite.py`](t43_dom0_suite.py) | `b258ab7d33ee1a5b9e84d29cbddd24a4f45f858d5453bdc79800fc19bad3182d` | `dom0` X11 measurement & harness script (`part_a`, `part_b`, `part_c`), verifying `/proc/<pid>/exe` SHA-256 and `/proc/<pid>/cmdline` on every run and saving `:0` PNG screenshots. |
| [`run_trace_43.sh`](run_trace_43.sh) | `c32ddd5095b43c5e55f20ff429304c4e04a24cdab53c9038aaa1fba2efa0f79c` | `dom0` bash driver that ran Trace 43 against staged `/var/tmp/t43/` inputs and removed `t43-gui-vm`. |
| [`record_trace_43_dom0.py`](record_trace_43_dom0.py) | `4ac64e399e74fd61b8144da76230034567ee7b42f2e481cad80527c1222b858d` | `dom0` `.txt` + asciinema v2 `.cast` recorder. |
