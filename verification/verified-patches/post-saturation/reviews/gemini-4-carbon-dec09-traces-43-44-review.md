# Independent QA & Adversarial Review — Live Traces 43 & 44 (`lane-v4-live-traces`)

- **Reviewer:** `gemini/gemini-4-carbon` (independent verifier session)
- **Date:** 2026-12-09 UTC
- **Reviewed target (read-only):** `/srv/qubes-lab/runs/expansion-20261209/lane-v4-live-traces/`
- **Isolated verifier workspace:** `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-v4/`
- **Overall Verdict:** **`NEEDS-CHANGE` (targeted documentation/staging fixes only — `NC-1`..`NC-3` below; ALL raw live traces, `.cast` recordings, 10 PNG screenshots, SHA-256 manifests, binary digests, C/Python/Bash reproducers, and secret scans `PASS` 100% with zero re-recording required)**

---

## Executive Summary

All primary empirical artifacts in `lane-v4-live-traces/` — `43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.{txt,cast}`, `44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.{txt,cast}`, all 10 full-screen `:0` PNG screenshots in `43-shots/`, both `SHA256SUMS.txt` manifests, and all reproducer sources under `reproducers/trace43/` and `reproducers/trace44/` — are authentic, internally consistent, warning-free (`-Wall -Wextra -Werror` under both GCC and Clang across 6 toolchains), and free of secrets or infrastructure identifiers.

However, skeptical source-and-binary verification caught one **concrete factual CLI-option error** in `lane-v4-live-traces/SUMMARY.md` (line 26) and two **disclosure/staging hygiene requirements** that must be applied before publishing to the repository:

1. **`NC-1` (Factual CLI flag error in `lane-v4-live-traces/SUMMARY.md:26` — `-r disabled` is NOT a valid `qubes-guid` short option):**
   - `SUMMARY.md` line 26 claims: ``qubes-guid also supports the direct CLI flag --override-redirect=disabled (short option -r disabled in xside.c:4457; -o is not a qubes-guid option)``.
   - In `gui-daemon/xside.c:4457`, `{ "override-redirect", required_argument, NULL, 'r' }` uses `'r'` solely as `getopt_long()`'s internal `val` token, and `'r'` is **omitted** from `optstring` (`"+C:d:t:N:c:l:i:K:vqQnafIp:Th"` at `xside.c:4481`).
   - Verified empirically by executing the official signed `qubes-gui-daemon-4.3.20-1.fc41` binary (`dbc92861…`):
     - `qubes-guid -r disabled ...` -> `qubes-guid: invalid option -- 'r'` (`RC=1`)
     - `qubes-guid -o disabled ...` -> `qubes-guid: invalid option -- 'o'` (`RC=1`)
     - `qubes-guid --override-redirect=disabled --version` -> `Qubes GUI Daemon protocol version: 1.8` (`RC=0`)
   - Neither `43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.{txt,cast}` nor `reproducers/trace43/*` contains this error — only `SUMMARY.md:26`. Remove `short option -r disabled in xside.c:4457;` from `SUMMARY.md:26` (and update `SUMMARY.md`'s hash in `lane-v4-live-traces/SHA256SUMS.txt` if `SUMMARY.md` is retained) and ensure `-r` is never introduced into `WORKAROUNDS.md` or `08-MEDIUM`.
2. **`NC-2` (Complete lab-assistance & package-freshness disclosures for Trace 43 Part B & Trace 44):**
   - While `SUMMARY.md` Part A explicitly notes the lab-assisted guest helper, `SUMMARY.md` Part B, `reproducers/trace43/README.md`, and any downstream updates to `README.md`, `WORKAROUNDS.md`, `02-HIGH`, and `08-MEDIUM` must explicitly disclose all Part B lab-assistance mechanics visible in `run_trace_43.sh` and `t43_dom0_suite.py`: (a) `qubes-gui-agent.service` was stopped in `t43-gui-vm` so custom raw-vchan C helpers could bind port `6000`, and `/etc/qubes-rpc/qubes.SetMonitorLayout` was stubbed (`exit 0`) so `qvm-start-daemon` returned immediately without blocking on the stopped agent; (b) `dom0`'s background `qvm-start-daemon --all` process was `SIGSTOP`ped during the run (and `SIGCONT`ed in cleanup); and (c) in Run B2, `qubesadmin.tools.qvm_start_daemon.GUI_DAEMON_PATH` was overridden in-process to `/var/tmp/t43/v4320-rpm/usr/bin/qubes-guid` against the already-running VM (a full `qvm-shutdown && qvm-start` cycle was not tested).
   - For package freshness, public summaries must NOT claim `dom0` or the `fedora-44-xfce` template was system-wide upgraded to `security-testing`/`current-testing`: `dom0` `/usr` stayed on `current` (`qubes-gui-daemon-4.3.18-1.fc41`, `qubes-db-4.3.3-1.fc41`, `xen-hypervisor-4.19.6-6.fc41`, whereas `security-testing` also has `xen-hypervisor-4.19.6-7.fc41`), and the guest template had `qubes-gui-agent-4.3.21-1.fc44` (latest) and `qubes-db-*-4.3.3-1.fc44` (`current`; `vm-fc44` `current-testing` has `4.3.4-1.fc44`), while the official PGP-verified `qubes-gui-daemon-4.3.20-1.fc41` (`security-testing`) and `qubes-db-*-4.3.4-1.fc41` (`current-testing`) RPMs were extracted side-by-side under `/var/tmp/`.
3. **`NC-3` (Staging exclusion of binary/cache scratch artifacts & `WORKAROUNDS.md` `§2`/`§18.2` sync):**
   - `lane-v4-live-traces/` contains unhashed scratch directories `qdb-patched-out/` (compiled ELF binaries/symlinks) and `reproducers/trace{43,44}/__pycache__/` (`.pyc` bytecode). Exclude both when copying `reproducers/trace43/` and `reproducers/trace44/` into the public tracker.
   - `WORKAROUNDS.md` (`§2` & `§18.2`) currently contains **zero** inaccurate `-o` references for `qubes-guid`; see Section 2.2 below for exact lines to update when integrating Trace 43.

---

## 1. Checksums, Standalone PNG Pixel Recomputation, `.cast` Validation & C Compilation

### 1.1 `SHA256SUMS.txt` Verification
- `43-shots/SHA256SUMS.txt`: **`10/10 OK`** (`sha256sum -c --strict`).
- `lane-v4-live-traces/SHA256SUMS.txt`: **`28/28 OK`** (`sha256sum -c --strict`), covering both `.txt` traces, both `.cast` recordings, `SUMMARY.md`, all 10 PNGs in `43-shots/`, and all 13 source/script/README files under `reproducers/trace43/` (6 files) and `reproducers/trace44/` (7 files).

### 1.2 Independent Standalone Python PNG Decoder & Pixel Recomputation (`43-shots/`)
All 10 PNGs were decoded from raw bytes by an independent standalone Python decoder (`verify_png_and_cast.py`, using only `struct` and `zlib`, verifying the 8-byte PNG signature, chunk lengths, every chunk's IEEE CRC-32, `IHDR` `1280x800` 8-bit RGB non-interlaced parameters, `IDAT` decompressed byte length `3,072,800`, all 5 PNG filter modes `0..4`, and `IEND` termination). Every single pixel count, coordinate, and dominant RGB value matched Trace 43 and `SUMMARY.md` **100.0%**:

| PNG File (`43-shots/`) | SHA-256 (prefix) | Geometry | Recomputed Border (`0xcc0000`) | Recomputed Title Band / Interior | Global Target-Color Bounding Box on `1280x800` `:0` | Match |
|---|---|---|---|---|---|---|
| `partA-01-stock-v4318-qsb128-pre-0of1264.png` | `8df3eb9516605122…` | `1280x800` | **`0/1264` (`0.0%`)** (`1264/1264` white `0xffffff`; `p(200,200)=0xffffff`) | `22736/22736` blue `0x336699` (`p(300,260)=0x336699`) | `0x336699`: `22,736` px @ `(202, 202)..(397, 317)` (`196x116`) | **EXACT** |
| `partA-02-official-v4320-qsb128-post-1264of1264.png` | `0066480aa4a1a98c…` | `1280x800` | **`1264/1264` (`100.0%`)** (`0/1264` white; `p(200,200)=0xcc0000`) | `22736/22736` blue `0x336699` (`p(300,260)=0x336699`) | `0x336699`: `22,736` px @ `(202, 202)..(397, 317)` (`196x116`) | **EXACT** |
| `partB-01-v4320-default-t0-0-normal.png` | `276ab82b036cd645…` | `1280x800` | `top=0/800 bottom=0/800 left=0/600 right=0/600` | `wm_title_band(408x24@+436+251)`: `0g+0r/9792` (**`0.0%`**); `dom_rgb=0xff5948(41/820)` | `0x00ff00`: `120,000` px @ `(440, 275)..(839, 574)` (`400x300`) | **EXACT** |
| `partB-01-v4320-default-t0-B-400x300.png` | `bb824cbab1a003fb…` | `1280x800` | `top=792/792 bottom=792/792 left=8/600 right=600/600` | `wm_title_band(408x24@+436+251)`: `5910g+822r=6732/9792` (**`68.8%`**) | `0x00ff00`: `116,624` px @ `(436, 260)..(829, 555)` (`394x296`) | **EXACT** |
| `partB-01-v4320-default-t0-C-600x450.png` | `60d97f53ea502b6a…` | `1280x800` | `top=816/816 bottom=0/816 left=4/642 right=4/642` | `wm_title_band(408x24@+436+251)`: `6120g+816r=6936/9792` (**`70.8%`**) | `0x00ff00`: `130,152` px @ `(436, 260)..(843, 578)` (`408x319`) | **EXACT** |
| `partB-01-v4320-default-t0-D-fullscreen.png` | `07c6280e2ed976ed…` | `1280x800` | `top=2560/2560 bottom=2560/2560 left=1490/1490 right=1490/1490` | `wm_title_band(1280x24@+0+31)`: `0g+0r/30720` (**`0.0%`**) | `0x00ff00`: `945,516` px @ `(2, 57)..(1277, 797)` (`1276x741`) | **EXACT** |
| `partB-02-v4320-workaround-qvm-features-t0-0-normal.png` | `8680d8f8cefca44c…` | `1280x800` | `top=0/800 bottom=0/800 left=0/600 right=0/600` | `wm_title_band(408x24@+436+251)`: `0g+0r/9792` (**`0.0%`**); `dom_rgb=0x000000(48/820)` | `0x00ff00`: `120,000` px @ `(440, 275)..(839, 574)` (`400x300`) | **EXACT** |
| `partB-02-v4320-workaround-qvm-features-t0-B-400x300.png` | `a20d78ebc4b54072…` | `1280x800` | `top=0/800 bottom=0/800 left=0/600 right=0/600` | `wm_title_band(408x24@+-4+31)` (`[0,404)x[31,55)`): `0g+0r/9696` (**`0.0%`**) | `0x00ff00`: `120,000` px @ `(0, 55)..(399, 354)` (`400x300`) | **EXACT** |
| `partB-02-v4320-workaround-qvm-features-t0-C-600x450.png` | `c14703226d35f106…` | `1280x800` | `top=0/1200 bottom=0/1200 left=0/900 right=0/900` | `wm_title_band(608x24@+-4+31)` (`[0,604)x[31,55)`): `0g+0r/14496` (**`0.0%`**) | `0x00ff00`: `270,000` px @ `(0, 55)..(599, 504)` (`600x450`) | **EXACT** |
| `partB-02-v4320-workaround-qvm-features-t0-D-fullscreen.png` | `376c37b7a0f31709…` | `1280x800` | `top=0/2560 bottom=0/2560 left=0/1490 right=0/1490` | `wm_title_band(1280x24@+0+31)`: `0g+0r/30720` (**`0.0%`**) | `0x00ff00`: `953,600` px @ `(0, 55)..(1279, 799)` (`1280x745`) | **EXACT** |

### 1.3 Line-by-Line Asciinema v2 `.cast` Validation
- **`43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.cast`** (`61107a13…`):
  - **253 lines** total: valid v2 JSON header (`{"version": 2, "width": 140, "height": 44, "timestamp": 1796784228, "title": "43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea"}`, epoch `1796784228` == `2026-12-09T02:43:48Z` matching line 2 of `.txt`) + **252** `[timestamp, "o", payload]` JSON event tuples.
  - All timestamps are non-negative and strictly monotonic (`0.0000s` -> `198.9571s`); concatenated `"o"` payload stream matches `.txt` (`9ad86a2a…`) 100% line-for-line.
  - *(Benign stderr note at `.txt` lines 185–189 / `.cast` lines 187–191: after Run C2 prints `DOM0_P402_RESULT guid_state=EXITED exit_code=1 guest_vchan=VCHAN_CLOSED`, Python logs `Exception ignored in: <_io.TextIOWrapper ...> BrokenPipeError: [Errno 32] Broken pipe` during interpreter teardown because `run_part_c`'s `finally:` wrote `"QUIT\n"` to `guest.stdin` after the guest helper had already exited on `VCHAN_CLOSED`. Exit code remained `0` and the trace is completely unaffected.)*
- **`44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.cast`** (`cf2d574c…`):
  - **178 lines** total: valid v2 JSON header (`{"version": 2, "width": 140, "height": 44, "timestamp": 1796785532, "title": "44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post"}`, epoch `1796785532` == `2026-12-09T03:05:32Z` matching line 2 of `.txt`) + **177** `[timestamp, "o", payload]` JSON event tuples.
  - All timestamps are non-negative and strictly monotonic (`0.0000s` -> `113.8558s`); concatenated `"o"` payload stream matches `.txt` (`f0e6f278…`) 100% line-for-line.
  - Also verified `t44_guest_qdb_vchan.py`'s `26/45 -> 0/45` byte-slice arithmetic directly against the 4 captured 72-byte hex headers (`rawhdr=`): because `daemon/db-cmds.c:123` unconditionally zeroes `hdr->path[63]` (`byte 64`), `42` post-NUL path bytes (`bytes 22..63` for 20-byte `/live-audit/test-key`) + `3` compiler padding bytes (`bytes 65..67`) = `45` unchecked bytes (`26/45` non-zero in stock `4.3.3`, `0/45` — and `0/46` across `bytes 22..67` — in `2B-1`, `2B-2`, and `2C`).

### 1.4 Reproducer C, Python & Shell Compilation / Execution Verification
All 4 C files in `reproducers/trace43/` (`t43_guest_popup_and_p402.c`, `t42_guest_icccm.c`) and `reproducers/trace44/` (`t44_argv_spy.c`, `t44_s6_wire_probe.c`) were compiled into `/srv/qubes-lab/runs/expansion-20261209/verify-carbon-v4/build/` with **`-Wall -Wextra -Werror`** across **6 compiler toolchains**:
1. Host GCC `13.3.0` (`4/4` clean, `0` warnings)
2. Host Clang `18.1.3` (`4/4` clean, `0` warnings)
3. Fedora 41 container GCC `14.3.1` (`4/4` clean, including full link of `t44_s6_wire_probe` against `-lqubesdb` and `-shared -fPIC` link of `t44_argv_spy.so`)
4. Fedora 41 container Clang `19.1.7` (`4/4` clean, including full link of `t44_s6_wire_probe` and `t44_argv_spy.so`)
5. Fedora 44 container GCC `16.2.1` (`4/4` clean, including full link of `t43_guest_popup_and_p402` and `t42_guest_icccm` against `-lvchan-xen -lxengnttab`)
6. Fedora 44 container Clang `22.1.8` (`4/4` clean, including full link of `t43_guest_popup_and_p402` and `t42_guest_icccm` against `-lvchan-xen -lxengnttab`)

- **Independent probe replay:** Running our freshly compiled FC41 GCC & Clang `t44_s6_wire_probe` binaries inside an offline `--network=none` Fedora 41 container reproduced `CRASHED signal=6 (Aborted)` on both `bad_hdr_type(0xfe)` and `oversized_dlen(0xFFFFFFFF)` against official `qubes-db-libs-4.3.4-1.fc41` (`99568140…`), and `CLEAN_REJECT qdb_read()=NULL errno=EPROTO(71)` on both cases against `qdb-patched-out/usr/lib64/libqubesdb.so` (`2f58edde…`).
- **Shell & Python syntax:** `bash -n` passed on `run_trace_43.sh` and `run_trace_44.sh`; `python3 -m py_compile` passed on all 5 Python scripts.

---

## 2. Binary SHA-256 Cross-Check, `WORKAROUNDS.md` (`§2` & `§18.2`) & Disclosures

### 2.1 Cross-Check of All 7 Binary SHA-256 Digests (Plus Companion Libraries & Patches)

| Digest | Binary & Provenance | Independent Verification Result |
|---|---|---|
| `9eb7fd934585c1495e18e7c419f86bfce5ca1a87b3f07c11577844bc4d0ce60e` | Stock `dom0` `/usr/bin/qubes-guid` (`qubes-gui-daemon-4.3.18-1.fc41.x86_64`) | **MATCH** — `rpm -V qubes-gui-daemon` clean before/after; verified via `/proc/<pid>/exe` (PIDs `3472110`, `3472217`); identical to Traces 29, 39, 42. |
| `dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04` | Official signed `qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm` (`4450b097…`, Qubes R4.3 key `7f3fada4`) `./usr/bin/qubes-guid` | **MATCH** — independently extracted via `rpm2cpio` and hashed; verified via `/proc/<pid>/exe` (PIDs `3472123`, `3472147`, `3472168`, `3472189`, `3472228`); identical to Trace 42 Run 3. |
| `770320dee8293dc633e4f0e04b0fb5959fb43aa86ea733f9fb4f1285b940dd62` | Dec-08 `F1`-revised `qubes-guid.plain-v4318-post-p4` (`v4.3.18` + `P4`) | **MATCH** — byte-identical to `p4-fable-fix/bin/qubes-guid.plain-v4318-post-p4` and Trace 42 Run 2; verified via `/proc/3472239/exe`. |
| `ed5197145fdb14cd8a64afd6f50d0b02e43e2f5e9f97c4b5f0dd84b43b4e53b0` | Dec-08 `F1`-revised `qubes-guid.plain-v4320-post-p4` (`v4.3.20` + `qubes-gui-daemon-p4-r43-upstream.patch`) | **MATCH** — byte-identical to `p4-fable-fix/bin/qubes-guid.plain-v4320-post-p4` and Trace 42 Run 4; verified via `/proc/3472250/exe`. |
| `fb0b4327dff0da60a1d43d419f7ade7a6cefd3a9f1c5caded36bff24482af69f` | Stock `dom0` `/usr/bin/qubesdb-daemon` (`qubes-db-4.3.3-1.fc41.x86_64`) | **MATCH** — matches `rpm -q --dump qubes-db` (`40936` B, `mtime=1781481600`), `/proc/3474187/exe`, and Trace 26. |
| `d519d8fe2f4ae3cd332f8b42dc2b416d09016250f1dbb85616679e81400652a3` | Official signed `qubes-db-4.3.4-1.fc41.x86_64.rpm` (`c04544fb…`, R4.3 `current-testing`, key `7f3fada4`) `./usr/bin/qubesdb-daemon` | **MATCH** — independently downloaded all 4 `4.3.4-1.fc41` RPMs (`c101cfb9…`, `c04544fb…`, `d68e3853…`, `d5b4c502…`) from `yum.qubes-os.org`, extracted, and confirmed `d519d8fe…` (`qubesdb-daemon`), `99568140…` (`libqubesdb.so`), `c03dcdc0…` (`qubesdb-cmd`), and `26bb4c75…` (`qubesdb.cpython-313-x86_64-linux-gnu.so`); verified via `/proc/<pid>/exe` (PIDs `3474195`, `3474203`, `3474220`). |
| `6160aa3c932d3e17aeccd301448d526cd8c82d236dfd93ea06bb45cca03d693d` | Rebuilt `qubes-db` `v4.3.4 + s6 + Pass-2` `./usr/sbin/qubesdb-daemon` | **MATCH** — verified `qubes-core-qubesdb-r43-v434.patch` (`657011c1…`) + `qubes-core-qubesdb-pass2-r43-v434.patch` (`53f9fe7d…`) apply cleanly via `git am` onto `v4.3.4` (`ec6e829`); matches `qdb-patched-out/` (`6160aa3c…`, `2f58edde…`, `ec31b9cb…`, `08360bf6…`), expected `Pass-2` diagnostic strings, and `/proc/<pid>/exe` (PIDs `3474212`, `3474229`, `3474266`). |

### 2.2 `WORKAROUNDS.md` (`§2` & `§18.2`) CLI Option & Integration Audit
- **No inaccurate `-o` flag reference in `WORKAROUNDS.md`:** Verified across both `/srv/qubes-lab/tracker/advisories/WORKAROUNDS.md` and `/srv/qubes-lab/runs/expansion-20261209/tracker-stage/advisories/WORKAROUNDS.md` (currently byte-identical) as well as `02-HIGH` and `08-MEDIUM`. Neither `§2` (lines 190–236) nor `§18.2` (lines 1032–1071) references `-o` for `qubes-guid` (`-o` appears only for `grub2-mkconfig -o` in `§15` and `qvm-pci attach -o permissive=False` in `§17`). `§18.2` lines 1063–1064 already check `/var/run/qubes/guid-conf.$(qvm-prefs <qube> xid)` for `override_redirect = "disabled";` (which `qvm-start-daemon` passes via `-C /var/run/qubes/guid-conf.<domid>`).
- **Guardrail when syncing Trace 43 into `WORKAROUNDS.md` & advisories:**
  1. Fix **`NC-1`** in `lane-v4-live-traces/SUMMARY.md:26` first so `-r disabled` is not propagated into `WORKAROUNDS.md` or `08-MEDIUM` (`qubes-guid` has **no** short option for `--override-redirect=disabled`, and `qvm-start-daemon` passes `-C /var/run/qubes/guid-conf.<domid>` containing `override_redirect = "disabled";`).
  2. In `WORKAROUNDS.md`, update Summary A line 15, Summary B line 29, `§2` lines 224 & 231, `§18` line 1005, and `§18.2` line 1054 to reflect Trace 43's live `dom0` `:0` verification on the extracted official signed `qubes-gui-daemon-4.3.20-1.fc41` binary (`1264/1264` red border pixels for `#11316`/`QSB-128` in Part A2; `0/5` faulty states with `qvm-features` `-C /var/run/qubes/guid-conf.18` in Part B2 and `--override-redirect=disabled` in Part B3 vs `5/5` faulty in Part B1), while preserving the **`NC-2`** lab-assistance and non-installed-`/usr` freshness disclosures. Adding `grep override_redirect "/var/run/qubes/guid-conf.$(qvm-prefs untrusted xid)"` to `§2` line 231 (matching `§18.2` line 1063) is also recommended so users verify active daemon config rather than only the `qvm-features` DB entry.

### 2.3 Lab-Assistance & Package-Freshness Verification Summary
- **Upstream repository freshness cross-checked on 2026-12-09 against `yum.qubes-os.org/r4.3/`:**
  - `qubes-gui-daemon-4.3.20-1.fc41` / `qubes-gui-dom0-4.3.20-1.fc41` are the latest versions in R4.3 `dom0` `security-testing` and `current-testing` (`current` is `4.3.18-1.fc41`).
  - `qubes-db-{,dom0-,libs-}4.3.4-1.fc41` & `python3-qubesdb-4.3.4-1.fc41` are the latest versions in R4.3 `dom0` `current-testing` (`current` is `4.3.3-1.fc41`; not in `security-testing`).
  - `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `xfwm4-4.18.0-4.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, and guest `qubes-gui-agent-4.3.21-1.fc44` are all at the latest R4.3 versions.
  - Because `dom0` `/usr` was intentionally left untouched on `current` (`4.3.18-1.fc41`, `4.3.3-1.fc41`, `xen-hypervisor-4.19.6-6.fc41` vs `4.19.6-7.fc41` in `security-testing`) and `t44-qdb-vm` had `qubes-db-*-4.3.3-1.fc44` (`current` vs `4.3.4-1.fc44` in `vm-fc44` `current-testing`), keep the side-by-side `/var/tmp` extraction disclosure explicit (`NC-2`).
- **Evidence-tier & impact boundaries:** Properly bounded throughout Trace 43 Part C (`47-MEDIUM` `P4-02` on isolated `Xvnc :99`, explicitly `dom0`-only with no security impact) and Trace 44 Parts 2A & 2B (`Pass-2` protocol framing / `path[-1]` hygiene and `s6` client/library defensive checks via `LD_PRELOAD` + `socketpair()` `fake_qdb_handle`, explicitly labeled no security impact beyond defensive hygiene). Pre-existing Dec-03 `/usr/sbin/qubesdb-daemon` modification and `/usr/lib64/libqubesdb.so` mtime on `dom0` are transparently disclosed and verified unchanged (`DOM0_USR_100PCT_UNTOUCHED_VERIFIED: IDENTICAL`).

---

## 3. Secret & Infrastructure Regex Scan (`secret_scan.py`)

Executed all 10 byte-regex patterns from `/srv/qubes-lab/tracker/verification/maintainer-triage/secret_scan.py` (`aws-access-key`, `github-pat`, `private-key-pem`, `authorization-header`, `aws-secret-key`, `vm-machine-id`, `aws-ec2-resource-id`, `aws-vpc-subnet-id`, `aws-internal-hostname`, `aws-ec2-public-dns`) plus 4 additional host/IP/key-name patterns across **all 40 regular files** in `lane-v4-live-traces/` (every `.txt`, `.cast`, `.md`, `.c`, `.py`, `.sh`, `.png`, `.pyc`, and `qdb-patched-out/` binary):

- **Result:** **`PASS` (`0` matches across all 40 files).**

---

## 4. Actionable Checklist to Flip `NEEDS-CHANGE` -> `PASS`

1. **`NC-1`:** In `lane-v4-live-traces/SUMMARY.md` line 26, delete `short option -r disabled in xside.c:4457;` (replace with `no short option; 'r' is omitted from optstring in xside.c:4481, and neither -r nor -o is a valid qubes-guid option`), and update `SUMMARY.md`'s line in `lane-v4-live-traces/SHA256SUMS.txt` if `SUMMARY.md` is kept.
2. **`NC-2`:** When updating `README.md`, `WORKAROUNDS.md` (`§2`, `§18`, `§18.2`), `02-HIGH`, `08-MEDIUM`, `18-MEDIUM`, and `47-MEDIUM` (and `reproducers/trace43/README.md`), include the explicit Part B lab-assistance disclosure (`qubes-gui-agent.service` stopped, `qubes.SetMonitorLayout` stubbed, `qvm-start-daemon --all` paused with `SIGSTOP`, in-process `GUI_DAEMON_PATH` override to `/var/tmp/t43/v4320-rpm/usr/bin/qubes-guid`, no full VM reboot tested) and side-by-side `/var/tmp` RPM extraction freshness note (`dom0` `/usr` kept on `current`).
3. **`NC-3`:** Exclude `qdb-patched-out/` and `reproducers/trace{43,44}/__pycache__/` when staging `lane-v4-live-traces/` artifacts into the repository.

---

## Round-2 Addendum (2026-12-09)

- **Reviewer:** `gemini/gemini-4-carbon` (independent verifier session, Round-2 re-verification)
- **Round-2 Verdict:** **`PASS`** (all `NC-1`..`NC-3` items plus `dom0` `/usr/sbin/qubesdb-daemon` symlink restoration and clean `Trace 44` re-recording independently verified)

### Round-2 Verification Summary

1. **Re-recorded `Trace 44` (`.txt` & `.cast`) & Stock `dom0` `rpm -V` Verification (`PASS`):**
   - Verified `44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt` (`66414d0fb8efe5255a53ee9d04959a911d1f65e946134c737ec40e66a2eb62cf`, `15,960` B) and `.cast` (`9f53435c60b6675f082ff2b49cc76272b9ade5614048ec327738fcfd84e09c14`, `20,012` B, `183` lines: valid asciinema v2 header `timestamp: 1796790899` == `2026-12-09T04:34:59Z` + `182` strictly monotonic `"o"` events over `66.6395s` with 100% byte-exact stream match against `.txt`).
   - Confirmed `/usr/sbin/qubesdb-daemon` is restored to the stock `qubes-db-4.3.3-1.fc41` symlink `../bin/qubesdb-daemon` (`mtime=1781481600`), strict `rpm -V qubes-db qubes-db-dom0 qubes-db-libs python3-qubesdb qubes-gui-daemon qubes-gui-dom0` (without `--nomtime`) passed with `0` modified files before and after, and `qubesd` launched stock `/usr/bin/qubesdb-daemon` (`fb0b4327…`, PID `3505172`) on `t44-qdb-vm` (`domid=46`) boot.
   - All pre/post measurements (`#11322`: `26/45 -> 0/45` across `4.3.3`, official signed `4.3.4` `d519d8fe…`, `4.3.4` scrubbing `4.3.3` client, and `4.3.4+s6+pass2` `6160aa3c…`; `Pass-2` `Q1`/`Q2`/`WATCH`/`UNWATCH`; `s6-1`/`s6-2`/`s6-3`; bidirectional sync self-test) and clean VM/directory teardown (`T44_VM_SHUTDOWN: CLEAN`, `T44_VM_REMOVED: OK`, `VAR_TMP_T44_REMOVED: OK`, `DOM0_USR_100PCT_STOCK_AND_UNTOUCHED_VERIFIED: IDENTICAL`) verified end-to-end.
   - Updated `run_trace_44.sh` (`1b0179f8…`), `record_trace_44_dom0.py` (`14947375…`), and `t44_dom0_qdb_tests.py` (`bc0ac099…`) passed `bash -n` and `python3 -m py_compile`.
2. **`Trace 43` & `43-shots/` Immutability (`PASS`):**
   - `43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.{txt,cast}` (`9ad86a2a…` / `61107a13…`), all 10 PNGs in `43-shots/` (`10/10 OK` in `43-shots/SHA256SUMS.txt`), and all 5 code/script files in `reproducers/trace43/` remain 100% byte-identical to Round 1 and re-passed `verify_png_and_cast.py`.
3. **`NC-1`, `NC-2`, `NC-3`, `SHA256SUMS.txt` (`29/29`), & `PROPOSED_TRACKER_NOTES.md` (`PASS`):**
   - **`NC-1` resolved:** False `-r disabled` short-option claim removed; `SUMMARY.md` (`63d44ba5…`), `reproducers/trace43/README.md` (`181c5177…`), and `PROPOSED_TRACKER_NOTES.md` (`14710001…`) accurately document `-C /var/run/qubes/guid-conf.<domid>` (`override_redirect = "disabled";`) and long-only `--override-redirect=disabled` (rejecting both `-o` and `-r`). *(Minor non-blocking polish note if citing line numbers in tracker prose: in upstream `v4.3.20:gui-daemon/xside.c`, `longopts[]` is line `4258`, `optstring` is line `4282`, and `case 'r':` is line `4556`; line `4481` was on the patched branch.)*
   - **`NC-2` resolved:** All 8 Trace 43 lab-assistance steps, Trace 44 lab-assistance steps (`socketpair()` stand-in for `s6-3`, manual per-VM daemon swap, raw-vchan guest client), side-by-side `/var/tmp` RPM extraction (`dom0` `/usr` kept on `current`), strict folder-`02` non-impact bounds, and the transparent Dec 3–9 `/usr/sbin/qubesdb-daemon` historical note are completely and accurately stated across `SUMMARY.md`, `reproducers/trace{43,44}/README.md`, and `PROPOSED_TRACKER_NOTES.md`.
   - **`NC-3` resolved:** `qdb-patched-out/` and `reproducers/trace{43,44}/__pycache__/` removed; `lane-v4-live-traces/SHA256SUMS.txt` verified `29/29 OK` (`sha256sum -c --strict`) with 100% file-set coverage (`0` unhashed/scratch files remaining), and all 11 inline SHA-256 table entries in `reproducers/trace{43,44}/README.md` match on-disk digests.
4. **Secret & Infrastructure Scan (`PASS`):**
   - Re-ran all 10 `secret_scan.py` byte-regex patterns + 4 host/IP/key patterns across all 31 files in `lane-v4-live-traces/` (`0` matches) and across this `review.md` including `any-ipv4` (`0` matches).
