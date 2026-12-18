# Trace 43 harness: live checks of `qubes-gui-daemon` `4.3.20-1.fc41`

This harness recorded Trace 43 on Qubes OS 4.3.2. It includes the guest C test programs, the dom0 Python X11 measurement driver and the dom0 shell script behind [Trace 43 `.txt`](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt) and [`.cast`](../../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.cast), with its [10 full-screen `:0` PNG screenshots](../../traces/43-shots/).

The three checks cover the `QSB-128` fix for `#11316`, the `08-MEDIUM` (`P4-01`) workaround, and `_NET_WORKAREA` for `47-MEDIUM` (`P4-02`).

## How `gui-override-redirect` reaches `qubes-guid`

`qvm-features <qube> gui-override-redirect disabled` reaches `qubes-guid` through a configuration file, **not** through a command-line flag. `qvm-start-daemon` writes `override_redirect = "disabled";` into `/var/run/qubes/guid-conf.<domid>` and starts `qubes-guid` with `-C /var/run/qubes/guid-conf.<domid>`. The code is `common_guid_args()` in `qubesadmin/tools/qvm_start_daemon.py`, in `qubes-core-admin-client-4.3.36-1.fc41`.

`qubes-guid` also accepts the long command-line option `--override-redirect=disabled` (`gui-daemon/xside.c` line 4258 in upstream `v4.3.20`, handled at line 4556). **There is no short option.** `'r'` is left out of `optstring` (`xside.c` line 4282 in upstream `v4.3.20`), and the official signed `4.3.18` and `4.3.20` binaries reject both `-o` and `-r` as invalid options (`qubes-guid: invalid option -- 'o'` / `invalid option -- 'r'`).

## Safety and lab-assisted setup

Run it only on a dedicated Qubes OS 4.3.2 test machine, against a throwaway offline red AppVM (`t43-gui-vm`, `netvm=""`). While it runs, the script pauses the `dom0` `qvm-start-daemon --all` watcher and turns off `xfce4-screensaver` and DPMS screen blanking on `:0`.

Eight notes on lab assistance and scope:

1. Inside `t43-gui-vm`, `qubes-gui-agent.service` was stopped as `root`, which matches the compromised-qube threat model. That let the custom raw-vchan C helpers `t43_guest_popup_and_p402` and `t42_guest_icccm` speak the GUI protocol directly on Xen `vchan` port `6000`.
2. Inside `t43-gui-vm`, `/etc/qubes-rpc/qubes.SetMonitorLayout` was replaced by a shell stub (`cat >/dev/null; exit 0`), so `qvm-start-daemon` returned at once instead of waiting on the stopped GUI agent.
3. In `dom0`, `run_trace_43.sh` sent `SIGSTOP` to `qvm-start-daemon --all` for the whole run and resumed it with `SIGCONT` in cleanup, so the background watcher did not start `qubes-guid` by itself. It also stopped `xfce4-screensaver` and turned off X11 DPMS blanking on `:0`.
4. `dom0` `/usr` stayed on `current` (`qubes-gui-daemon-4.3.18-1.fc41`), and `dom0` was not upgraded system-wide to `security-testing`. The official Qubes-signed `qubes-gui-daemon-4.3.20-1.fc41` RPM (`7f3fada4`) was unpacked into `/var/tmp/t43/v4320-rpm/` with mode `0755`, without setuid root. `qubes-guid` drops privileges right after opening vchan. In Run B2, `qubesadmin.tools.qvm_start_daemon.GUI_DAEMON_PATH` was overridden in-process to `/var/tmp/t43/v4320-rpm/usr/bin/qubes-guid` against the already-running `t43-gui-vm`. Installing the `4.3.20` RPMs over `/usr`, and a full reboot of the qube, were not tested.
5. In Part A (A1, A2), Runs B1 and B3 of Part B, and Part C (C1 to C4), `qubes-guid` was launched manually in the foreground as user `user` (`runuser -u user -- ... qubes-guid -f ...`).
6. Before reading pixels in Part A, `t43_dom0_suite.py` raised the popup (`stack_mode=Above`). Part A ran the `1x1`-SHM-before-map popup live on `:0` (`0/1264 -> 1264/1264`). The zero-image popup variant was re-checked in `Xvfb` only.
7. Screenshots exist for trial 0 only. Full-screen `1280x800` `:0` PNG screenshots (`43-shots/`) were saved for Part A (A1, A2) and for Trial 0 of Runs B1 and B2, `10` PNGs in total. Trials 1 to 4 of B1 and B2, and all 5 trials of Run B3, were recorded as live X11 trace-text measurements.
8. Teardown ran `qvm-shutdown --wait t43-gui-vm || qvm-kill t43-gui-vm`, with `qvm-kill` as the fallback if `qvm-shutdown` times out, followed by `qvm-remove -f t43-gui-vm`. In Trace 43, `qvm-shutdown --wait` completed in ~21s. `/var/tmp/t43` was removed on `dom0` by hand, after the recorded `.txt`, `.cast` and `43-shots/` files were extracted.

### Notes on the recorded trace

Part C runs on an isolated `Xvnc :99`, in `dom0` only, with no security impact. The `_NET_WORKAREA` and `_NET_CURRENT_DESKTOP` changes for `P4-02` run on a separate `Xvnc :99` server preloaded with `/usr/lib64/qubes-gui-daemon/shmoverride.so` (`/var/run/qubes/shm.id.99`). The `:0` root properties and `/var/run/qubes/shm.id.0` stay untouched across Part C. After Run C2 prints `DOM0_P402_RESULT guid_state=EXITED exit_code=1 guest_vchan=VCHAN_CLOSED`, lines 185 to 189 show a harmless Python `BrokenPipeError` during teardown. It happens because `finally:` wrote `QUIT` to a guest helper that had already exited on `VCHAN_CLOSED`.

Trace 43 ran at `02:43 UTC` with a patched `dom0` QubesDB daemon. `rpm -V` in Trace 43 checked `qubes-gui-daemon qubes-gui-dom0 qubes-db-dom0`, and all were clean. At `02:43 UTC` on 9 December 2026, `/usr/sbin/qubesdb-daemon` (owned by `qubes-db`) was still the `4.3.3` binary patched for `#11322` in Trace 26 on 3 December (`46b2bb70…`). It was restored to the stock symlink `../bin/qubesdb-daemon` at `04:31 UTC`. This does not affect the `qubes-guid` measurements.

## Build the guest C helpers and stage `/var/tmp/t43`

Compile the two guest C helpers in a Fedora 44 build environment with `gcc`, `qubes-libvchan-xen-devel`, `xen-devel` and `qubes-gui-common-devel` (`qubes-gui-protocol.h` from `qubes-gui-common` `v4.3.1`):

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

| File | Role |
|---|---|
| [`t43_guest_popup_and_p402.c`](t43_guest_popup_and_p402.c) | Guest C helper. `--qsb128` runs the `#11316` check: a `200x120+200+200` `override_redirect=1` popup with a `1x1` SHM image before map, then an interior update. `--p402` runs the `P4-02` Xen vchan window map and connection liveness check. |
| [`t42_guest_icccm.c`](t42_guest_icccm.c) | Guest C helper from Trace 42, for the 5-trial `P4-01` ICCCM minimize, unmap and override-redirect sequence |
| [`t43_dom0_suite.py`](t43_dom0_suite.py) | `dom0` X11 measurement and harness script (`part_a`, `part_b`, `part_c`). On every run it checks the SHA-256 of `/proc/<pid>/exe` and reads `/proc/<pid>/cmdline`, and it saves `:0` PNG screenshots. |
| [`run_trace_43.sh`](run_trace_43.sh) | `dom0` bash driver that ran Trace 43 against the staged `/var/tmp/t43/` inputs and removed `t43-gui-vm` |
| [`record_trace_43_dom0.py`](record_trace_43_dom0.py) | `dom0` recorder for the `.txt` and the asciinema v2 `.cast` |

SHA-256 checksums for all five files (`sha256sum -c` format):

```text
4dd34d5a6189de85a7537929451acf844902f7a233dc32eca982fb06237dc05d  t43_guest_popup_and_p402.c
e06560897c0d2df5063e40b6041c00c98119b2f1823be6a0c35dd7530485c0c3  t42_guest_icccm.c
b258ab7d33ee1a5b9e84d29cbddd24a4f45f858d5453bdc79800fc19bad3182d  t43_dom0_suite.py
c32ddd5095b43c5e55f20ff429304c4e04a24cdab53c9038aaa1fba2efa0f79c  run_trace_43.sh
4ac64e399e74fd61b8144da76230034567ee7b42f2e481cad80527c1222b858d  record_trace_43_dom0.py
```

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
