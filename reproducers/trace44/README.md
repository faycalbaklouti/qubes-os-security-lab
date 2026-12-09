# Trace 44 live Qubes OS 4.3.2 harness (`qubes-db-4.3.4-1.fc41`: `#11322` upstream PR `#86` confirmation + rebased `v4.3.4` `s6` & `Pass-2` pre/post)

This folder contains the guest raw Xen `vchan` script, `dom0` socket/library test helpers, and `dom0` shell driver that recorded [`44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt`](../../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt) / [`.cast`](../../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.cast) on Qubes OS 4.3.2 (`2026-12-09T04:34:59Z`).

## Safety, stock `dom0` verification, and lab-assisted setup

- **Strict `rpm -V` clean stock `dom0` `/usr` before and after:** Prior to recording Trace 44 (`2026-12-09T04:31:00Z`), `dom0` `/usr/sbin/qubesdb-daemon` was restored to the packaged `qubes-db-4.3.3-1.fc41` symlink (`../bin/qubesdb-daemon`, `mtime=1781481600`) and `/usr/lib64/libqubesdb.so` (`93bd2e90…`) had its packaged timestamp (`1781481600`) restored. Strict `rpm -V qubes-db qubes-db-dom0 qubes-db-libs python3-qubesdb qubes-gui-daemon qubes-gui-dom0` (without `--nomtime`) verified `0` modified files before and after Trace 44, and `qubesd` launched stock `/usr/bin/qubesdb-daemon` (`fb0b4327…`, PID `3505172`) when `t44-qdb-vm` booted.
- **Side-by-side RPM extraction (`dom0` `/usr` kept on `current` `4.3.3-1.fc41`):** Official `qubes-db-4.3.4-1.fc41`, `qubes-db-dom0-4.3.4-1.fc41`, `qubes-db-libs-4.3.4-1.fc41`, and `python3-qubesdb-4.3.4-1.fc41` RPMs were fetched from Qubes R4.3 `current-testing` over HTTPS via `sys-net`, PGP-verified in `dom0` (`rpm -K -v` against Qubes R4.3 key `7f3fada4`), and unpacked under `/var/tmp/t44/v434/` without installing over `/usr`. The guest template (`fedora-44-xfce`) ran `qubes-db-*-4.3.3-1.fc44`.
- **Lab-assisted setup:** For each test phase, the `dom0` QubesDB daemon of throwaway offline `t44-qdb-vm` (`netvm=""`, `label=red`) was stopped and restarted by hand by full path as `user:qubes`, printing `/proc/<pid>/exe` and its SHA-256. Inside `t44-qdb-vm`, `qubes-db.service` was stopped so `t44_guest_qdb_vchan.py` (as `root`) could speak the QubesDB protocol directly on Xen `vchan` port `111` (before restarting `qubes-db.service` for the bidirectional sync self-test in Section 5). Check `s6-3` used a stand-in daemon on a local `socketpair()`.
- **Clean teardown:** `t44-qdb-vm` shut down cleanly via `qvm-shutdown --wait --timeout 30 --force` while its QubesDB daemon was running (`T44_VM_SHUTDOWN: CLEAN`), followed by `qvm-remove -f t44-qdb-vm` (`T44_VM_REMOVED: OK`) and removal of `/var/tmp/t44` (`VAR_TMP_T44_REMOVED: OK`).

## Building the C helpers and `v4.3.4 + s6 + Pass-2` binaries for `/var/tmp/t44`

1. **Compile the two `dom0` C helpers** inside a Fedora 41 environment with `gcc` and `qubes-db-devel`:

```bash
gcc -O2 -Wall -Wextra -Werror -shared -fPIC t44_argv_spy.c -o t44_argv_spy.so
# Fedora 41 gcc 14.3.1-4 SHA-256: ec78b3c89e89d890f8d4f579d1f8d90f63057ea4962ee14f603366c880169e12

gcc -O2 -Wall -Wextra -Werror t44_s6_wire_probe.c -lqubesdb -o t44_s6_wire_probe
# Fedora 41 gcc 14.3.1-4 SHA-256: d8dbf0716180654959f223a8c5138bd4a370da54d028d81b2de85534a28b7d96
```

2. **Build `/var/tmp/t44/patched/usr/...` (`v4.3.4 + s6 + Pass-2`):** Check out `qubes-core-qubesdb` tag `v4.3.4` (`ec6e82998c`), apply `qubes-core-qubesdb-r43-v434.patch` and `qubes-core-qubesdb-pass2-r43-v434.patch`, and build at `/tmp/build` inside Fedora 41 with distribution build flags using:

   ```bash
   eval "$(rpm --eval '%{?set_build_flags}')"; make PYTHON=/usr/bin/python3 all
   P=/var/tmp/t44/patched
   install -D daemon/qubesdb-daemon "$P/usr/sbin/qubesdb-daemon"
   make -C client DESTDIR="$P" install
   install -D python/build/lib.linux-x86_64-cpython-313/qubesdb.cpython-313-x86_64-linux-gnu.so \
       "$P/usr/lib64/python3.13/site-packages/qubesdb.cpython-313-x86_64-linux-gnu.so"
   ```

   This produces:
   - `patched/usr/sbin/qubesdb-daemon` (`6160aa3c932d3e17aeccd301448d526cd8c82d236dfd93ea06bb45cca03d693d`)
   - `patched/usr/lib64/libqubesdb.so` (`2f58eddeaa88af15c970b63210e8c818116681b6040547c4de0fdf239f5fbd30`)
   - `patched/usr/bin/qubesdb-cmd` (`ec31b9cb5322fba9a212e93de1aecab57947adb4ff58556560967ca3d70b026a`)
   - `patched/usr/lib64/python3.13/site-packages/qubesdb.cpython-313-x86_64-linux-gnu.so` (`08360bf6a82555a3b91e7febc447e57e1b5fcc74f40db3dfe1eea06638fc8587`)

3. Stage `patched/usr/`, `t44_argv_spy.so`, `t44_s6_wire_probe`, `t44_guest_qdb_vchan.py`, `t44_dom0_qdb_tests.py`, and `run_trace_44.sh` in `/var/tmp/t44/`, place `record_trace_44_dom0.py` in `/var/tmp/`, and run `python3 /var/tmp/record_trace_44_dom0.py` as `root` in `dom0`.

## Files

| File | SHA-256 | Role |
|---|---|---|
| [`t44_guest_qdb_vchan.py`](t44_guest_qdb_vchan.py) | `86c8f45cac9b1d5273e4e4d9b4c864f1966b857bfafc9007e50258899819b48c` | Guest raw Xen vchan client (`tap_11322` for `#11322` 72-byte replicated header tail/padding inspection; `pass2_q1_q2` for `Q1` empty-path `CMD_RM` and `Q2` `RESP_OK` carrying smuggled `CMD_WRITE`). |
| [`t44_dom0_qdb_tests.py`](t44_dom0_qdb_tests.py) | `bc0ac09991ff8913d754142e050335b6002dd7329bae41eeed234389dcac836c` | `dom0` per-VM `qubesdb-daemon` manager & client/socket test suite (`run_11322`, `run_pass2`, `run_s6`), verifying `/proc/<pid>/exe` SHA-256 and client/library SHA-256 digests without touching `/usr`. |
| [`t44_argv_spy.c`](t44_argv_spy.c) | `65d2751f03f7963ed8a0c50239b3ee9e26627da401ea53769b9b5a73ef8f1688` | `LD_PRELOAD` `.init_array`/destructor helper inspecting whether `qubesdb-read -r -e <default>` overwrites `optarg`'s NUL terminator in `argv` (`s6`). |
| [`t44_s6_wire_probe.c`](t44_s6_wire_probe.c) | `9353e44d801f80a8ecda18c95a3830356c4c1641a7c747aaa67dc9565542ad3e` | Forked `socketpair()` stand-in daemon probe testing `libqubesdb.so` `qdb_read()` against invalid `hdr.type=0xfe` and `hdr.data_len=0xFFFFFFFF` (`s6` defensive protocol hygiene). |
| [`run_trace_44.sh`](run_trace_44.sh) | `1b0179f8a7cf899dd1cc545360ab6fdaeccf9e82b5ce13b50d3862f261d0afae` | `dom0` bash driver that verified strict `rpm -V` before/after, fetched & PGP-verified official `qubes-db-*-4.3.4-1.fc41` RPMs via `sys-net`, ran all pre/post tests on `t44-qdb-vm`, and removed `t44-qdb-vm` and `/var/tmp/t44`. |
| [`record_trace_44_dom0.py`](record_trace_44_dom0.py) | `14947375e43451f9eb885594c82518ff8c9906bbcc22bb99e83e0076526c1178` | `dom0` `.txt` + asciinema v2 `.cast` recorder (writes outputs to `/var/tmp/` so `/var/tmp/t44` is removed inside the recorded trace). |
