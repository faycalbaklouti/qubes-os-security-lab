# QUBES-HARNESS-BATCH3 Verification Results

Host: `<lab-host>` (`Linux 6.8.0-155-generic x86_64`, `gcc 13.3.0`, `Python 3.12.3`, `GnuPG 2.4.4`, `pixman-1 0.42.2`).
Pinned source trees verified (all confirmed `git status --porcelain` clean before and after):
- `r44`: `qubes-app-linux-split-gpg@7cf7339` (`v2.0.89`), `qubes-app-linux-split-gpg2@c72f19c` (`v1.1.17`), `qubes-desktop-linux-common@992d022` (`mm_992d022c`), `qubes-gui-daemon@cd07ead` (`mm_cd07eadd`), `qubes-core-qrexec@b36b251` (`mm_b36b2519`), `qubes-vmm-xen-stubdom-linux@33cfacf` (`v4.4.0`)
- `r43`: `qubes-desktop-linux-common@3667bff` (`R4.3.0`), `qubes-gui-daemon@89e98a4` (`v4.3.21`), `qubes-core-qrexec@205db68` (`v4.3.15`), `qubes-vmm-xen-stubdom-linux@45b6b86` (`R4.3.0`); `qubes-app-linux-split-gpg` and `qubes-app-linux-split-gpg2` are not mirrored separately under `trees/r43/` (both R4.3 and R4.4 ship from the same upstream branches).

Note on verdict accounting: All 12/12 leads were executed with deterministic source-bound harnesses under `work/` and reproduced the claimed behavior directly against pinned `r44` code. Four items (`#2 Q44-G-0165-02`, `#4 Q44-G-0169-03`, `#5 Q44-G-0170-02`, `#6 Q44-G-0169-04`+`Q44-G-0170-03`) are pure duplicates of existing tracker advisories (`ADV:07`, `ADV:14`, unsubmitted upstream, still unfixed in `r44`). Two net-new items also carry explicitly documented partial overlaps (`#11 Q44-G-0031-02` introduces a net-new cross-qube widened-ring attack vector on stock Qubes over the same 4 KiB control-ring limit tracked as a self-DoS in `qubes-issues#11377` / withdrawn `qubes-core-qrexec#261`; `#12 Q44-G-0083-02` combines the previously tracked `LXV-05`/`ADV:38` `surface->xen_refs` leak with a net-new `r44` unchecked `NULL` `surface->image` dereference in `pixman_image_set_destroy_function()`). Top-level ledger: **`8/12 reproduced-harness`, `0 refuted`, `4 duplicate`** (all 4 duplicates also harness-confirmed in `work/`).

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0164-01` + `Q44-G-0164-02` | `reproduced-harness` | Yes (r43 tree absent; same `v2.0.89` `qubes.Gpg.service` ships on R4.3/R4.4) | `source-bound-shell-harness` + `source-bound-asan` (`gpg-server` + real `gpg 2.4.4`) | `Conn2 fired AFTER expiry (stat_age=3s > 2s): proc_rc=0 gpg_rc=0 has_pgp_sig=True zenity_delta=0 notify_delta=0`; `QUBES_GPG_AUTOACCEPT=0 same-second test: t_start=1797991246 stat_mtime=1797991246 t_end=1797991246 req2_signed=True total_zenity_for_2_reqs=1`; `Backward clock step (+60s stat_mtime, AUTOACCEPT=0): req3_signed=True zenity_delta=0` (`work/test_01_split_gpg_autoaccept.log`) | Compromised Split GPG frontend AppVM with an approved `qubes.Gpg` window parks extra `gpg-server` connections and signs/decrypts hours or days after `QUBES_GPG_AUTOACCEPT` expires with zero `zenity` prompt and zero `notify-send` alert. Under `QUBES_GPG_AUTOACCEPT=0`, `-lt` permits same-second unprompted signing (and parking), and any backward clock step suppresses prompts. Opt-in classic Split GPG. | Confirm concurrent parked-connection ceiling under live `qrexec-agent` (`MAX_FDS=256`) and real qrexec RTT for same-second race in live Qubes VMs. |
| 2 | `Q44-G-0165-02` | `duplicate` (harness-confirmed; `ADV:07-LOW-split-gpg-vault-crash-and-trust-poisoning.md:70,153` & `patches/qubes-app-linux-split-gpg.patch`, unsubmitted upstream, unfixed in `r44`; PR `qubes-app-linux-split-gpg#125` only disallowed `--trusted-key`) | Yes (r43 tree absent; same `v2.0.89` `gpg-common.c`) | `source-bound-asan` (`gpg-server` + real `gpg 2.4.4`) | `Initial state: trustdb.gpg[8]=1 (1=pgp, 0=classic) tofu.db_exists=False`; `After gpg-server --trust-model classic -k: proc_rc=0 gpg_rc=0 trustdb.gpg[8]=0`; `After gpg-server --trust-model tofu --verify: proc_rc=0 gpg_rc=0 tofu.db_exists=True tofu.db_size=49152` (`work/test_02_split_gpg_trust_model.log`) | Compromised Split GPG frontend persistently flips VaultVM `trustdb.gpg` model between `pgp` and `classic` (affecting `tsig` trust evaluation for all client qubes) and creates/populates VaultVM `tofu.db`. Opt-in classic Split GPG. | Live Qubes end-to-end check on VaultVM `gpg` 2.4.x if `--trust-model` patch is ever submitted separately from `#125`. |
| 3 | `Q44-G-0167-01` | `reproduced-harness` | Yes (r43 tree absent; same `v2.0.89` `multiplex.c`) | `source-bound-asan` (`gpg-server` + real `gpg 2.4.4`) | `Control (disconnect before filling pipe): exited in 0.003s rc=0`; `Attack setup: full_frames_sent=27 (108 KiB to fd_num=0 while gpg waits on /dev/fd/3) stalled=True`; `2.0s AFTER client closed stdin+stdout: gpg-server alive=True threads=['...(gpg-server-asan):do_poll.constprop.0', '...(gpg-server-asan):pipe_write'] child_gpg={...: ['...(gpg):pipe_read']}` (`work/test_03_split_gpg_multiplex_deadlock.log`) | Compromised Split GPG frontend triggers a permanent 3-way deadlock in VaultVM `gpg-server` + `gpg` that survives client disconnect indefinitely; repeating up to 256 times exhausts VaultVM's `qrexec-agent` and dom0 `qrexec-daemon` `MAX_CLIENTS=256` vchan port pool, wedging all qrexec into VaultVM until reboot. Opt-in classic Split GPG. | Verify live dom0 `qrexec-daemon` `used_vchan_ports` slot retention while VaultVM `qrexec_process_io()` waits in `waitpid()` on deadlocked `gpg-server`. |
| 4 | `Q44-G-0169-03` | `duplicate` (harness-confirmed; `ADV:14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` & `patches/qubes-app-linux-split-gpg2.patch`, unsubmitted upstream, unfixed in `r44`) | Yes (r43 tree absent; same `v1.1.17` `splitgpg2`) | `source-bound-python-harness` (real `r44` `splitgpg2.GpgServer`) | `[5x_pipelined_BADCMD] r_transport_closed=True close_calls=5 notify_calls=5 timer_calls=[]`; `[BADCMD_then_PKSIGN] r_transport_closed=True close_calls=2 notify_calls=2 timer_calls=['PKSIGN']` (`work/test_04_split_gpg2_pipelined.log`) | After a rejected command calls `close_on_filtered_error()`, `GpgServer.run()` continues executing all remaining pipelined Assuan commands already buffered in `StreamReader`, spawning VaultVM `notify-send` / `zenity` dialogs on one connection. Opt-in `split-gpg2`. | Live VaultVM `notify-send`/`zenity` storm observation over `qubes.Gpg2` if ever submitted upstream. |
| 5 | `Q44-G-0170-02` | `duplicate` (harness-confirmed; `ADV:14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` & `patches/qubes-app-linux-split-gpg2.patch`, unsubmitted upstream, unfixed in `r44`) | Yes (r43 tree absent; same `v1.1.17` `splitgpg2`) | `source-bound-python-harness` (real `r44` `splitgpg2.GpgServer`) | `[control_NIST_P192_comp] REJECTED Filtered`; `[bypass_NIST_P192_nocomp] ACCEPTED forwarded_to_agent=b'D (6:genkey(3:ecc(5:curve10:NIST P-192)(5:flags6:nocomp)))\n'`; `[bypass_ARBITRARY_CURVE_nocomp] ACCEPTED`; `[bypass_Ed25519_nocomp] ACCEPTED` (`work/test_05_split_gpg2_nocomp_curve.log`) | When opt-in non-default `allow_keygen = yes` is configured, early return on `flags == [b'nocomp']` skips the elliptic-curve allowlist and Edwards compression check, forwarding arbitrary/weak curves (`NIST P-192`, arbitrary bytes) and uncompressed `Ed25519` to VaultVM `gpg-agent`. | Verify VaultVM `gpg-agent`/`libgcrypt` key creation with weak curve `NIST P-192` under `allow_keygen = yes`. |
| 6 | `Q44-G-0169-04` + `Q44-G-0170-03` | `duplicate` (harness-confirmed; `ADV:14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` & `patches/qubes-app-linux-split-gpg2.patch`, unsubmitted upstream, unfixed in `r44`) | Yes (r43 tree absent; same `v1.1.17` `splitgpg2`) | `source-bound-python-harness` (real `r44` `splitgpg2.GpgServer` + `StdoutWriterProtocol` over OS pipe) | `[Q44-G-0169-04 NOP flood x200000] proto._paused=True write_buffer_bytes=534480 (522.0 KiB)`; `[Q44-G-0170-03 handle_agent_response x6000 S-lines] proto._paused=True write_buffer_bytes=5407699 (5.16 MiB)` (`work/test_06_split_gpg2_backpressure.log`) | Compromised `split-gpg2` client stops reading stdout and floods unprompted commands (`NOP`, `KEYINFO --list`), ignoring `StdoutWriterProtocol.pause_writing()` and growing VaultVM `splitgpg2` process RAM without bound until VaultVM OOM (zero user prompts). Opt-in `split-gpg2`. | Live VaultVM RSS/OOM run over `qubes.Gpg2` if ever submitted upstream. |
| 7 | `Q44-G-0162-01` | `reproduced-harness` | Yes (`diff -u r43 r44 receive.py` = 0 lines) | `source-bound-python-harness` (real `r44` `qubesappmenus.receive.get_appmenus`) | `Control (100 valid lines): 0.0060 ms/line`; `ReDoS len=252: 1.269 ms/line \| len=504: 4.650 ms/line (3.66x) \| len=1017: 18.698 ms/line (4.02x) -> 99999-line single-call est=1869.7s (31.2 min)`; `tracemalloc peak for 10000 lines: ascii=10.17 MiB, ucs4=39.41 MiB (ratio=3.88x); 99999-line UCS-4 footprint=392.9 MiB` (`work/test_07_appmenus_redos_ucs4.log`) | **Default Qubes policy (`qubes.SyncAppMenus * @anyvm dom0 allow`):** any unprivileged qube can burn ~31 min of dom0 CPU and hold ~393 MiB dom0 RAM per invocation (3.9x wire amplification via 1 UTF-8 4-byte char per line); with zero concurrency lock, ~10-12 parallel calls starve dom0 CPUs and exhaust 4 GiB dom0 RAM. | Measure real dom0 RSS/OOM and CPU contention under live `qubes.SyncAppMenus` from an unprivileged AppVM/DispVM. |
| 8 | `Q44-G-0161-03` + `Q44-G-0161-04` | `reproduced-harness` | Yes (identical `desktop_name`, `_appmenus_create_onedir`, `_do_remove_appmenus`, `appmenus_remove` order in `r43`) | `source-bound-python-harness` (real `r44` `qubesappmenus.Appmenus` + `receive`) | `Template created: basename_len=248 (<=255) \| Computed desktop_name() length=287 (>255) \| appmenus_create(vm1) raised UNCAUGHT OSError: errno=36 (ENAMETOOLONG)`; `Populated 16000 files \| appmenus_create(vm2) raised UNCAUGHT OSError: errno=7 (E2BIG) \| appmenus_remove(vm2) raised UNCAUGHT OSError: errno=7 (E2BIG) \| apps_dir_exists=True leftover_files=16002 (shutil.rmtree NEVER REACHED)` (`work/test_08_appmenus_nametoolong_e2big.log`) | **Default Qubes policy (`qubes.SyncAppMenus * @anyvm dom0 allow`):** a StandaloneVM (or any VM without `menu-items`) sending a 248-byte `.desktop` basename breaks `qvm-appmenus --update --all` via uncaught `ENAMETOOLONG`; sending >=16k-25k entries breaks both `appmenus_create` and `qvm-remove` cleanup (`appmenus_remove` aborts with uncaught `E2BIG` before `shutil.rmtree`, leaving files stranded in dom0). | Verify live `qvm-appmenus --update --all` and `qvm-remove` failure behavior with real `xdg-desktop-menu` in dom0. |
| 9 | `Q44-G-0008-01` + `Q44-G-0008-03` | `reproduced-harness` | Partial: `0008-01` Yes (`r43` `xside.c:1177-1204` omits timestamp check; `.image` truncation omission is `r44`-only); `0008-03` No (`r44`-only; `r43` text path has same ordering at 64 KiB) | `source-bound-asan` (real `r44` `xside.c` compiled with `-Wall -Wextra -fsanitize=address,undefined`) | `Control handle_clipboard_data(stale T1=10000 < T2=20000): ts=20000 bin='VAULT_FRESH_SECRET_T2' (PROPERLY DISCARDED)`; `Attack 1 fetch_qubes_clipboard_using_qrexec(ret=1, T1=10000): ts=10000 (REWOUND!) bin='ATTACKER_STALE_T1_INJECTED' src='untrusted' leftover_image_len=18`; `Attack 2 (ret=0 fail, T1=10000): ts=10000 bin_len=0 (WIPED VAULT CLIPBOARD!)`; `handle_clipboard_data_image(clipboard_requested=0, 4096x2048=32MiB): read_calls=2 max_read_size=33554432 bytes (32.0 MiB) clipboard_requested_during_read=0` (`work/test_09_guid_clipboard.log`) | **Default Qubes GUI daemon (`r44`, and `0008-01` in `r43`):** (a) QSB-13/QSB-127 regression in `fetch_qubes_clipboard_using_qrexec` lets a `-Q` standalone/template qube (self-enabled via `qubes.FeaturesRequest` `os=Windows` + `qrexec=1`) or compromised stubdom overwrite a newer trusted clipboard, rewind `.metadata` timestamp backwards, wipe it on error, and leave stale `.image` bytes behind; (b) any R4.4 GUI qube with zero interaction forces `qubes-guid` to `malloc` and `read_data` 32 MiB (up to 64 MiB) before checking `g->clipboard_requested`, pinning 32-64 MiB resident dom0/GuiVM RAM per qube if it withholds the final byte. | Live Qubes end-to-end test of vchan-stalled `Ctrl+Shift+C` -> vault copy -> vchan release -> paste (`0008-01`), and live dom0/GuiVM `VmRSS` pinning measurement under withheld final byte (`0008-03`). |
| 10 | `Q44-G-0009-01` | `reproduced-harness` | Yes (`r43` `xside.c:2229-2241` identical unconditional `XQueryKeymap()`) | `source-bound-asan` (real `r44` `xside.c` compiled with `-Wall -Wextra -fsanitize=address,undefined`) | `Unfocused EnterNotify (ev.focus=0, override_redirect=1): XQueryKeymap_calls=1`; `Sent frame 1: type=142 (MSG_KEYMAP_NOTIFY=142) untrusted_len=32 leaked[4]=0x5a leaked[12]=0xa5 leaked[29]=0x3c (exact match=1)`; `Sent frame 2: type=127 (MSG_CROSSING=127) crossing.focus=0` (`work/test_10_guid_keymap.log`) | **High-severity default Qubes confidentiality break (`guest -> dom0/GuiVM`):** any unfocused untrusted GUI qube receiving `EnterNotify` (e.g., by moving a small `override_redirect=1` window across the pointer via `MSG_CONFIGURE`) receives the full unfiltered 256-bit `XQueryKeymap()` bitmap of every physically depressed key on the dom0/GuiVM X server via `MSG_KEYMAP_NOTIFY`, leaking live dom0 and cross-qube keystrokes (passwords/passphrases). | Live Qubes dom0 Xorg verification of `MSG_CONFIGURE` `override_redirect=1` window sweep polling rate and live keystroke recovery while typing into `dom0` or `vault` (confirming no XACE restriction on `ProcQueryKeymap`). |
| 11 | `Q44-G-0031-02` | `reproduced-harness` (net-new cross-qube attack vector on stock Qubes; overlaps self-DoS 4 KiB control-ring root cause in `qubes-issues#11377` / withdrawn `qubes-core-qrexec#261`) | Yes (identical `sanitize_message_from_agent`, `handle_execute_service_child:1182`, and `handle_cmdline_body_from_client` in `r43`) | `source-bound-asan` (real `r44` `qrexec-daemon.c` + `qrexec-daemon-common.c` + `libqrexec/*.c` compiled with `-Wall -Wextra -fsanitize=address,undefined`) | `CASE 1 (Control / #11377): Stock caller (ring=4096) -> handle_vchan_error: Error while vchan recv params4(service_name), exiting (WEXITSTATUS=1)`; `CASE 2 (Q44-G-0031-02): Caller (ring=65536) ACCEPTED MSG_TRIGGER_SERVICE4 len=4661 -> forwarded cmd len=4521 to victim -> Victim qrexec-daemon: handle_vchan_error: Error while vchan send buf, exiting (WEXITSTATUS=1) while Caller exit=0 (ALIVE)` (`work/test_11_qrexec_vchan_crossqube.log`) | **Cross-qube availability attack on unmodified stock R4.3/R4.4:** unlike `#11377` (where a stock caller kills its own daemon), a compromised caller qube widening its own control vchan server ring on port 512 to 64 KiB forwards a >4 KiB service argument through policy-allowed `qubes.*` RPC to a victim peer qube, permanently killing the **victim qube's dom0 `qrexec-daemon`** and breaking all dom0/cross-qube qrexec to the victim until victim reboot. | Live Qubes end-to-end verification with a custom caller vchan server (`order=16`) on port 512 targeting a stock peer qube over an `allow` qrexec policy rule. |
| 12 | `Q44-G-0083-02` | `reproduced-harness` (partial duplicate: `xen_refs` leak duplicates `LXV-05`/`ADV:38`/`patches/qubes-vmm-xen-stubdom-linux.patch` [unsubmitted, unfixed in `r44`]; `assert(data != NULL)` noted in internal `01b` patch; `r44` unchecked `NULL` `surface->image` dereference is **net-new**) | Partial: `xen_refs` leak and `assert(data != NULL)` exist in `r43`; unchecked `NULL` `surface->image` passed to `pixman_image_set_destroy_function()` is **`r44`-only** (QEMU 11.1.3 rebase of `0004-QubesGUI-display-options.patch`) | `source-bound-asan` (exact `r44` `0004:167-176` snippet linked against real `libpixman-1 0.42.2` with `-Wall -Wextra -Werror -fsanitize=address,undefined` + LSan) | `MODE leak: ERROR: LeakSanitizer: Direct leak of 307200 byte(s) in 100 object(s)`; `MODE abort (rc=-6): Assertion 'data != NULL' failed.`; `MODE null_deref: ERROR: AddressSanitizer: SEGV on unknown address 0x000000000078 ... #0 in pixman_image_set_destroy_function (libpixman-1.so.0)` (`work/test_12_stubdom_display_surface.log`) | Untrusted HVM guest programming Bochs VBE display modes in its own isolated Linux stubdomain can: (1) leak up to 16 KiB/switch of `surface->xen_refs` until 144 MiB stubdom OOM, (2) abort stubdom QEMU deterministically via `assert(data != NULL)` (`16000x2097` 4bpp = 128 MiB), or (3) trigger `SIGSEGV` in `pixman_image_set_destroy_function(NULL, ...)` if `pixman_image_create_bits` returns `NULL`. Contained within the guest's own stubdomain (HVM availability / stubdom stability). | Live HVM stubdomain boot testing whether guest-controlled VBE/VGA parameters can reach an unaligned `linesize` or OOM-induced `pixman_image_create_bits() == NULL` inside QEMU 11.1.3. |

---

## Verbatim Decisive Outputs (All 12 Harnesses)

### Lead 1 — `Q44-G-0164-01` + `Q44-G-0164-02` (`work/test_01_split_gpg_autoaccept.log`)
```text
=== PART A: Q44-G-0164-01 (Parked pre-authorized connection bypasses QUBES_GPG_AUTOACCEPT) ===
Req1 (legitimate): proc_rc=0 gpg_rc=0 zenity_total=1 notify_total=1
Conn2 parked (inside 2s window): alive=True zenity_total=1 (delta=0) notify_total=2 (delta=1)
Req3 (fresh AFTER expiry): proc_rc=0 gpg_rc=0 zenity_delta=1 (CONFIRMS WINDOW EXPIRED) notify_delta=1
Conn2 fired AFTER expiry (stat_age=3s > 2s): proc_rc=0 gpg_rc=0 has_pgp_sig=True zenity_delta=0 notify_delta=0
VERDICT_0164_01: REPRODUCED

=== PART B: Q44-G-0164-02 (Off-by-one -lt bypasses QUBES_GPG_AUTOACCEPT=0 & backward clock step) ===
QUBES_GPG_AUTOACCEPT=0 same-second test: t_start=1797991246 stat_mtime=1797991246 t_end=1797991246 req1_gpg_rc=0 req2_gpg_rc=0 req2_signed=True total_zenity_for_2_reqs=1 total_notify=2
Backward clock step (+60s stat_mtime, AUTOACCEPT=0): req3_gpg_rc=0 req3_signed=True zenity_delta=0
VERDICT_0164_02: REPRODUCED
```

### Lead 2 — `Q44-G-0165-02` (`work/test_02_split_gpg_trust_model.log`, duplicate of `ADV:07`)
```text
Initial state: trustdb.gpg[8]=1 (1=pgp, 0=classic) tofu.db_exists=False
After gpg-server --trust-model classic -k: proc_rc=0 gpg_rc=0 trustdb.gpg[8]=0
After gpg-server --trust-model pgp -k: proc_rc=0 gpg_rc=0 trustdb.gpg[8]=1
After gpg-server --trust-model tofu --verify: proc_rc=0 gpg_rc=0 tofu.db_exists=True tofu.db_size=49152
VERDICT_0165_02: REPRODUCED (trustdb.gpg[8] persistently flipped 1->0->1 and tofu.db created on disk via unfiltered --trust-model)
```

### Lead 3 — `Q44-G-0167-01` (`work/test_03_split_gpg_multiplex_deadlock.log`)
```text
Control (disconnect before filling pipe): exited in 0.003s rc=0
Write stalled on frame 28 after 0/4104 bytes (downstream pipe to gpg fd 0 is full)
Attack setup: full_frames_sent=27 (108 KiB to fd_num=0 while gpg waits on /dev/fd/3) stalled=True
2.0s AFTER client closed stdin+stdout: gpg-server alive=True pid=4017662 threads=['4017662(gpg-server-asan):do_poll.constprop.0', '4017664(gpg-server-asan):pipe_write'] child_gpg={4017663: ['4017663(gpg):pipe_read']}
VERDICT_0167_01: REPRODUCED (gpg-server thread_in permanently blocked in pipe_write and process_out blocked in do_sys_poll after client closed stdin+stdout)
```

### Lead 4 — `Q44-G-0169-03` (`work/test_04_split_gpg2_pipelined.log`, duplicate of `ADV:14`)
```text
[5x_pipelined_BADCMD] r_transport_closed=True close_calls=5 notify_calls=5 timer_calls=[]
[BADCMD_then_PKSIGN] r_transport_closed=True close_calls=2 notify_calls=2 timer_calls=['PKSIGN']
VERDICT_0169_03: REPRODUCED (run() kept dispatching pipelined commands after close_on_filtered_error(), firing 5/5 notify calls and reaching PKSIGN request_timer after BADCMD)
```

### Lead 5 — `Q44-G-0170-02` (`work/test_05_split_gpg2_nocomp_curve.log`, duplicate of `ADV:14`)
```text
[control_NIST_P192_comp] REJECTED Filtered('Command filtered by split-gpg2.') forwarded_len=0
[bypass_NIST_P192_nocomp] ACCEPTED res=True forwarded_to_agent=b'D (6:genkey(3:ecc(5:curve10:NIST P-192)(5:flags6:nocomp)))\n'
[bypass_ARBITRARY_CURVE_nocomp] ACCEPTED res=True forwarded_to_agent=b'D (6:genkey(3:ecc(5:curve19:EVIL_UNLISTED_CURVE)(5:flags6:nocomp)))\n'
[bypass_Ed25519_nocomp] ACCEPTED res=True forwarded_to_agent=b'D (6:genkey(3:ecc(5:curve7:Ed25519)(5:flags6:nocomp)))\n'
VERDICT_0170_02: REPRODUCED (flags==[b'nocomp'] bypassed elliptic-curve allowlist and forwarded NIST P-192, unlisted curve, and uncompressed Ed25519 verbatim to agent_writer)
```

### Lead 6 — `Q44-G-0169-04` + `Q44-G-0170-03` (`work/test_06_split_gpg2_backpressure.log`, duplicate of `ADV:14`)
```text
[Q44-G-0169-04 NOP flood x200000] proto._paused=True write_buffer_bytes=534480 (522.0 KiB)
[Q44-G-0170-03 handle_agent_response x6000 S-lines] proto._paused=True write_buffer_bytes=5407699 (5.16 MiB)
VERDICT_0169_04_AND_0170_03: REPRODUCED (StdoutWriterProtocol._paused=True ignored; transport write buffer grew unboundedly past 64 KiB pipe limit to >500 KiB on NOP and >5 MiB on S-lines without ever awaiting drain())
```

### Lead 7 — `Q44-G-0162-01` (`work/test_07_appmenus_redos_ucs4.log`)
```text
=== PART A: Quadratic O(N^2) ReDoS in pinned r44 qubesappmenus.receive.get_appmenus(None) ===
Control (100 valid lines): parsed=100 total=0.604ms (0.0060 ms/line)
ReDoS len=252 x40 lines: total=0.051s | 1.269 ms/line | 99999-line single-call est=126.9s (2.1 min)
ReDoS len=504 x40 lines: total=0.186s | 4.650 ms/line | 99999-line single-call est=465.0s (7.7 min)
ReDoS len=1017 x40 lines: total=0.748s | 18.698 ms/line | 99999-line single-call est=1869.7s (31.2 min)
Quadratic scaling ratios (2x len -> ~4x time): 504/252=3.66x, 1017/504=4.02x

=== PART B: 4x UCS-4 RAM amplification via UTF-8 sys.stdin.readline(1024) ===
Wire bytes/line: ascii=1016, ucs4=1019
CPython sys.getsizeof(str): ascii=1056 B, ucs4=4120 B (ratio=3.90x)
tracemalloc peak for 10000 lines in get_appmenus(None): ascii=10.17 MiB, ucs4=39.41 MiB (ratio=3.88x)
99999-line list-only UCS-4 memory footprint: 392.9 MiB (vs ~97 MiB wire bytes)
VERDICT_0162_01: REPRODUCED (O(N^2) ReDoS scaling ~4x per 2x length and ~4x UCS-4 RAM amplification directly in pinned r44 get_appmenus(None))
```

### Lead 8 — `Q44-G-0161-03` + `Q44-G-0161-04` (`work/test_08_appmenus_nametoolong_e2big.log`)
```text
=== PART A: Q44-G-0161-03 (Guest-controlled .desktop basename near NAME_MAX -> uncaught OSError ENAMETOOLONG) ===
Template created in apps.templates/: basename_len=248 (<= NAME_MAX 255) exists=True
Computed desktop_name() length=287 (> NAME_MAX 255)
appmenus_create(vm1) raised UNCAUGHT OSError: errno=36 (ENAMETOOLONG) msg=File name too long
VERDICT_0161_03: REPRODUCED

=== PART B: Q44-G-0161-04 (Unbatched xdg-desktop-menu argv -> uncaught OSError E2BIG breaking create AND remove) ===
Populated 16000 valid template .desktop files (< appmenus_line_count=100000)
appmenus_create(vm2) raised UNCAUGHT OSError: errno=7 (E2BIG) msg=Argument list too long
Files left in apps/ after failed create: 16002
appmenus_remove(vm2) raised UNCAUGHT OSError: errno=7 (E2BIG) msg=Argument list too long
After failed appmenus_remove(vm2): apps_dir_exists=True leftover_files=16002 (shutil.rmtree NEVER REACHED)
VERDICT_0161_04: REPRODUCED
```

### Lead 9 — `Q44-G-0008-01` + `Q44-G-0008-03` (`work/test_09_guid_clipboard.log`)
```text
=== PART A: Q44-G-0008-01 (fetch_qubes_clipboard_using_qrexec missing QSB-13/QSB-127 timestamp check) ===
Initial vault clipboard: ts=20000 bin='VAULT_FRESH_SECRET_T2' src='vault' image_len=18
Control handle_clipboard_data(stale T1=10000 < T2=20000): ts=20000 bin='VAULT_FRESH_SECRET_T2' (PROPERLY DISCARDED)
Attack 1 fetch_qubes_clipboard_using_qrexec(ret=1, stale T1=10000 < T2=20000): ts=10000 (REWOUND!) bin='ATTACKER_STALE_T1_INJECTED' src='untrusted' leftover_image_len=18
Attack 2 fetch_qubes_clipboard_using_qrexec(ret=0 fail, stale T1=10000 < T2=20000): ts=10000 (REWOUND!) bin_len=0 (WIPED VAULT CLIPBOARD!)
VERDICT_0008_01: REPRODUCED

=== PART B: Q44-G-0008-03 (Unsolicited MSG_CLIPBOARD_DATA_IMAGE allocates & reads 32 MiB before checking g->clipboard_requested) ===
handle_clipboard_data_image(clipboard_requested=0, 4096x2048=32MiB): read_calls=2 max_read_size=33554432 bytes (32.0 MiB) clipboard_requested_during_read=0
VERDICT_0008_03: REPRODUCED

--- STDERR ---
received clipboard data after some other clipboard op, discarding
received clipboard image data when not requested
```

### Lead 10 — `Q44-G-0009-01` (`work/test_10_guid_keymap.log`)
```text
Unfocused EnterNotify (ev.focus=0, override_redirect=1): XQueryKeymap_calls=1
Sent frame 1: type=142 (MSG_KEYMAP_NOTIFY=142) untrusted_len=32 leaked[4]=0x5a leaked[12]=0xa5 leaked[29]=0x3c (exact match=1)
Sent frame 2: type=127 (MSG_CROSSING=127) crossing.focus=0
VERDICT_0009_01: REPRODUCED
```

### Lead 11 — `Q44-G-0031-02` (`work/test_11_qrexec_vchan_crossqube.log`)
```text
Constructed MSG_TRIGGER_SERVICE4: service_name_len=4500 total_pkt=4669 (<= MAX_SERVICE_NAME_LEN=65000)

=== CASE 1 (Control / #11377 baseline): Stock caller with 4096-byte control ring ===
Stock caller qrexec-daemon exit: WIFEXITED=1 WEXITSTATUS=1 (expected 1: self-DoS on recv >4096)

=== CASE 2 (Q44-G-0031-02 attack): Compromised caller widens ring to 65536 -> kills victim's stock 4096-byte qrexec-daemon ===
Caller qrexec-daemon (ring=65536) ACCEPTED MSG_TRIGGER_SERVICE4 len=4661 and validated service_name_len=4500
Caller handle_execute_service_child forwarding cmd len=4521 to victim via qrexec_execute_vm()
Caller qrexec_execute_vm() returned 0; caller qrexec-daemon STILL ALIVE
Caller qrexec-daemon exit: WIFEXITED=1 WEXITSTATUS=0 (ALIVE/CLEAN)
Victim qrexec-daemon exit: WIFEXITED=1 WEXITSTATUS=1 (KILLED via handle_vchan_error("send buf") -> exit(1)!)
VERDICT_0031_02: REPRODUCED

--- STDERR ---
... qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
... qrexec-daemon.c:184:handle_vchan_error: Error while vchan send buf, exiting
```

### Lead 12 — `Q44-G-0083-02` (`work/test_12_stubdom_display_surface.log`)
```text
=== MODE: leak (rc=1) ===
==4175890==ERROR: LeakSanitizer: detected memory leaks
Direct leak of 307200 byte(s) in 100 object(s) allocated from:
    #0 in calloc
    #1 in qubesgui_alloc_surface_data test_12_stubdom_display_surface.c:41
    #2 in r44_qemu_create_displaysurface_from test_12_stubdom_display_surface.c:67
SUMMARY: AddressSanitizer: 307200 byte(s) leaked in 100 allocation(s).

=== MODE: abort (rc=-6) ===
Requesting Bochs VBE 4bpp 16000x2097 (128 MiB = 32768 pages > 26112 stubdom cap)...
test_12_stubdom_display_surface: ... Assertion `data != NULL' failed.

=== MODE: null_deref (rc=1) ===
Calling r44 path with unaligned linesize=1001 so real pixman_image_create_bits() returns NULL...
==4175945==ERROR: AddressSanitizer: SEGV on unknown address 0x000000000078
==4175945==The signal is caused by a WRITE memory access.
    #0 in pixman_image_set_destroy_function (/lib/x86_64-linux-gnu/libpixman-1.so.0+0x5c854)
    #1 in r44_qemu_create_displaysurface_from test_12_stubdom_display_surface.c:72
```
