# QUBES-HARNESS-BATCH4 Verification Results

Host: `<lab-host>` (`Linux 6.8.0-155-generic x86_64`, `gcc 13.3.0`, `clang 18.1.3`, `Python 3.12.3`, `nftables v1.0.9`, `dmsetup 1.02.185 / driver 4.48.0`, `libxenvchan 4.17.0`, `Xvfb` + `xcffib`).

Pinned source trees verified (all 8 repositories confirmed `git status --porcelain` clean before and after):
- `r44`: `qubes-linux-utils@fc23913` (`mm_fc239137`), `qubes-core-agent-linux@8966e19` (`mm_8966e19c`), `qubes-core-vchan-xen@866285a` (`mm_866285ad`), `qubes-core-admin@f4313e5` (`mm_f4313e56`), `qubes-core-qubesdb@ec6e829` (`v4.3.4`), `qubes-gui-daemon@cd07ead` (`mm_cd07eadd`), `qubes-app-linux-usb-proxy@7c09f19` (`mm_7c09f19e`), `qubes-core-qrexec@b36b251` (`mm_b36b2519`).
- `r43`: `qubes-linux-utils@252cbdb` (`v4.3.20`), `qubes-core-agent-linux@e1cf558` (`v4.3.48`), `qubes-core-vchan-xen@a1337c2` (`v4.2.8`), `qubes-core-admin@d092db8` (`v4.3.55`), `qubes-core-qubesdb@ec6e829` (`v4.3.4`), `qubes-gui-daemon@89e98a4` (`v4.3.21`), `qubes-app-linux-usb-proxy@ae8b603` (`v4.3.8`), `qubes-core-qrexec@205db68` (`v4.3.15`).

Note on verdict accounting: All 12/12 leads were tested with deterministic, defensive, source-bound harnesses under `work/`, and all 12 reproduced real defects in the pinned `r44`/`r43` code. Two items (`#7 Q44-G-0078-02`, `#12 Q43-D-0005-04`/`Q44-G-0010-02`) are pure duplicates of existing unsubmitted tracker advisories/patches (`ADV:13`, `ADV:23`) still unfixed in `r44` and `r43`. Three net-new `reproduced-harness` items carry explicit scope/overlap annotations: `#2 Q44-G-0145-01` refutes the finder's self-seeded and outbound-blocked-IP sub-paths (blocked by Linux `nf_conntrack`'s `outer_daddr == inner_src` check) while reproducing both IPv4 and IPv6 inter-qube `oifgroup 2` + `qubes-firewall` `policy drop` bypasses when referencing an active flow of the target peer qube; `#5 Q44-G-0055-01`+`Q44-G-0005-01` extends prior post-kill `vchan-xen#48` and standalone-HVM `appviewer.lock` notes to live default template-based Linux AppVMs; and `#11` combines previously patched `Q43-D-0011-01` (`patches/qubes-gui-daemon.patch:2039`, unsubmitted) with net-new `Q43-D-0011-04`.

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0071-01` | `reproduced-harness` | Yes (`r43` and `r44` `udev-block-add-change` byte-identical, SHA-256 `1b8077aff3e7f873`) | `source-bound-shell-harness` (real `losetup --partscan` + real `systemd-udevd` + real `libblkid` + real `udevadm` + unmodified `r44` `udev-block-add-change`) | `[CONTROL_NO_TAB] udev_E_line=b'E: ID_FS_VERSION=1.0.00' rc=1 cmd_hit=None injected_env_in_child=False`; `[CASE_A_TAB_COMMAND_EXEC] udev_E_line=b'E: ID_FS_VERSION=1.0\tmarkcmd\tFROM_ISW' rc=1 cmd_hit='MARKER_CMD_RAN uid=0 argc=9 first_arg=FROM_ISW'`; `[CASE_B_TAB_ENV_INJECT] udev_E_line=b'E: ID_FS_VERSION=1.0\tINJECTED_VAR=tab_ok' rc=1 cmd_hit=None injected_env_in_child=True` (`work/test_01_udev_block_tab.log`) | Compromised `sys-usb` (on user `qvm-usb` attach to AppVM/VaultVM) or guest with RW `qvm-block` access to a dom0-hosted disk / physical SD/USB media achieves arbitrary root command execution and environment injection (`BASH_ENV`, `LD_PRELOAD`) via `0x09` tab word-splitting in `refresh_another()` (`env -i PATH=$PATH $launch_env $0`). | Confirm `util-linux` `libblkid` (`probe_isw` / `probe_ddf`) and `udev` rule ordering on Fedora 41 dom0 and Fedora 44 / Debian 13 VM templates during live `qvm-usb` / `qvm-block` attach. |
| 2 | `Q44-G-0145-01` | `reproduced-harness` (inter-qube IPv4 & IPv6 `oifgroup 2` + `qubes-firewall` `policy drop` bypass reproduced; finder's self-seeded & outbound-blocked-IP sub-paths refuted by kernel `outer_daddr == inner_src` check) | Yes (`qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-antispoof.nft`, and `NftablesWorker` rules identical in `r43` and `r44`) | `source-bound-nft-check` + `source-bound-python-harness` (real `nft -c -f` + 5-`ip netns` Linux 6.8 packet-forwarding testbed with unmodified `qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-antispoof.nft`, and `NftablesWorker`) | `[FINDER_SELF_SEEDED_OUTER_DADDR_MISMATCH] delivered_to_B=False`; `[REPRODUCED_IPV4_INTER_QUBE_UNNAT_BYPASS] both_policy=drop delivered_to_B=True src=10.137.0.10 dst=10.137.0.11 oifgroup2_rule='oifgroup 2 counter packets 0 bytes 0 drop'`; `[REPRODUCED_IPV6_INTER_QUBE_BYPASS] both_policy=drop delivered_to_B=True src=fd09:24ef:4179::a dst=fd09:24ef:4179::b`; `[REPRODUCED_IPV4_INTER_QUBE_VIA_SNAT_DNAT] delivered_to_B=True src=10.137.0.10 dst=10.137.0.11`; `[REFUTED_FINDER_PATH2_BLOCKED_INTERNET_IP] dst=198.51.100.99 delivered_to_WAN=False` (`work/test_02_nft_related_bypass.log`) | **Default Qubes network topology (`AppVM A` and `AppVM B` sharing `sys-firewall`):** `ct state related,established accept` ahead of `oifgroup 2 counter drop` and `jump qubes-forward` lets a `policy drop` `AppVM A` send ~1.4 KB/pkt forged ICMP/ICMPv6 errors directly into peer `AppVM B` whenever `AppVM B` has any active un-NAT'd flow (e.g. ping to `sys-firewall`) or SNAT'd outbound flow (enabling high-rate bidirectional inter-qube covert channels across `policy drop` and cross-qube ICMP error injection). | Confirm on Qubes OS 4.3/4.4 shipped VM kernel (`6.12`/`6.18`) between two live AppVMs sharing `sys-firewall` with `flowtable qubes-accel` active. |
| 3 | `Q44-G-0002-01` + `Q43-D-0001-01` | `reproduced-harness` | Yes (`Q43-D-0001-01` identical in `r43` and `r44`; `Q44-G-0002-01` `@releaseDomain` wakeup is `r44`-only [PR #48], while `r43` `libvchan_wait` shares the infinite 10 s `poll` loop once entered with `cli_live = 2`) | `source-bound-asan` (real `r44` and `r43` `qubes-core-vchan-xen/vchan/io.c` compiled with `-Wall -Wextra -Werror -fsanitize=address,undefined` + real `libxenvchan.so`) | `[Q43-D-0001-01 CONTROL srv_live=1 unpriv_client] libvchan_is_open=0 self_evtchn_queries=1`; `[Q43-D-0001-01 ATTACK srv_live=2 unpriv_client dying_peer] libxenvchan_is_open=2 libvchan_is_open=2 (truthy=1) self_evtchn_queries=0`; `[Q44-G-0002-01 R44_ATTACK cli_live=2 @releaseDomain] sel_fd_pollin=1 vchan_fd_pollin=0 10s_poll_loops=4 poll_nfds=1 survived_EINTR=1 watch_fd_still_unread=1` (`work/test_03_vchan_live2.log`) | `Q43-D-0001-01`: untrusted vchan server writing `ring->srv_live = 2` before `qvm-kill` causes `libvchan_is_open()` in unprivileged client qubes (`vault`, `work`, `DispVM`, `sys-gui`) to return `VCHAN_WAITING` (`2`) forever, pinning wedged service processes and `(null)` dying Xen domains. `Q44-G-0002-01` (`r44`): guest writing `ring->cli_live = 2` wedges dom0 `qubesdb-daemon` across `SIGTERM` on the next `@releaseDomain` event, freezing dom0 `qubesd` via `qubes.FeaturesRequest`. | Confirm live Xen `DOMDYING_dying` `xc_evtchn_status(remote_dom, -1) == -EINVAL` retention and `qubesd` stall on a live Qubes 4.3/4.4 lab. |
| 4 | `Q44-G-0088-01` | `reproduced-harness` | Yes (`create-snapshot` and `destroy-snapshot` byte-identical in `r43` and `r44`, SHA-256 `69d009669c0f` / `9105e542f2ae`) | `source-bound-shell-harness` + `source-bound-python-harness` (real Linux `device-mapper` `dm-snapshot` + `snapshot-origin` + `losetup` running unmodified `r44` `create-snapshot` and `destroy-snapshot`) | `[STEP3_APPVM_A_STOPPED_WHILE_TPL_LIVE] origin_still_open=True leaf_A_exists=False inter_cow_snap_exists=False leaked_tcow_loops=1`; `[STEP4_PEER_APPVM_B_STARTED_TORN_SNAPSHOT] B_chunk0=b'BASE_CHUNK0_CLEAN_EPOCH0' (epoch0_from_stale_cow=True) B_chunk1=b'TPL_LIVE_CHUNK1_AFTER_A_STOP_LEAKED' (leaked_live_tpl_write=True)`; `[STEP5_AFTER_TPL_STOPPED] leaked_tcow_loops=1 devices=['/dev/loop4']` (`work/test_04_destroy_snapshot.log`) | On `FilePool` (`driver="file"`, e.g. ext4 `varlibqubes` or non-LVM ext4 installs), an untrusted AppVM/DispVM halting while its TemplateVM/DVMTemplate is running deletes the template's active `/dev/mapper/snapshot-<D:I1>-<D:I2>` COW device, causing subsequent peer AppVMs/DispVMs to boot from a torn mixed-epoch filesystem containing live uncommitted template writes and leaking dom0 loop devices. | Confirm end-to-end with `qubesd` `FilePool` VM lifecycle on a live Qubes system. |
| 5 | `Q44-G-0055-01` + `Q44-G-0005-01` | `reproduced-harness` (net-new live `qubesdb-daemon` -> `qubesd` freeze & default Linux AppVM `appviewer.lock` TOCTOU; extends `48-blocking-toctou` and standalone-HVM `entry-points-2026-12-17.md:81-90`) | Yes (`db-cmds.c` and `txrx-vchan.c` byte-identical in `r43` and `r44`; reproduced on both `r44` and `r43` `vchan/io.c`) | `source-bound-asan` (real `r44` and `r43` `db-cmds.c`, `db-core.c`, `buffer.c`, `txrx-vchan.c`, `double-buffer.c`, and `vchan/io.c` compiled with `-Wall -Wextra -fsanitize=address,undefined` + real `libxenvchan.so`) | `[Q44-G-0005-01 CONTROL] paste_completed peer_guid_flock_rc=0`; `[Q44-G-0005-01 ATTACK write_data TOCTOU] thread_parked_in_vchan_wait=1 peer_guid_flock_rc=-1 errno=11(EWOULDBLOCK=1)`; `[Q44-G-0055-01 ATTACK handle_vchan_data TOCTOU] daemon_parked_in_libvchan_recv=1 dom0_qubesd_reply_ready=0`; `[Q44-G-0055-01 ATTACK vchan_write_nonblock TOCTOU] daemon_parked_in_libvchan_write=1` (`work/test_05_vchan_toctou.log`) | **Default Linux AppVMs:** (1) `Q44-G-0055-01`: rewriting shared vchan ring indices between `libvchan_data_ready`/`libvchan_buffer_space` and blocking `libvchan_recv`/`libvchan_write` freezes per-VM dom0 `qubesdb-daemon`, hanging dom0 `qubesd`'s asyncio loop on `qubes.FeaturesRequest`; (2) `Q44-G-0005-01`: shrinking `ring->left.cons` during `Ctrl+Shift+V` paste parks `qubes-guid` in `libvchan_write` while holding `LOCK_EX` on `/run/qubes/appviewer.lock`, blocking window mapping and clipboard across all GUI qubes. | Measure race window win rate over real Xen shared grant pages between guest and dom0. |
| 6 | `Q44-G-0064-01` | `reproduced-harness` | Yes (`qubesimgconverter/__init__.py` byte-identical in `r43` and `r44`, SHA-256 `1099eda8d2a0`) | `source-bound-python-harness` (real `r44` `qubesimgconverter.Image.get_xdg_icon_from_vm` / `get_from_vm` with real OS pipes and child processes) | `[DEFECT1_MALFORMED_HEADER_LEAK] iterations=8 caught_ValueError=8 leaked_live_qrexec_procs=8 leaked_open_stderr_fds=8`; `[DEFECT2_STDIN_BROKEN_PIPE] raised_BrokenPipeError=True stdin_closed=False stdout_closed=False stderr_closed=False`; `[DEFECT3_UNREAD_STDERR_DEADLOCK] deadlocked_in_wait=True child_wchan='pipe_write' drained_stderr_bytes=65536 unblocked_after_drain=True` (`work/test_06_imgconverter_leak.log`) | **Default policy (`qubes.SyncAppMenus * @anyvm dom0 allow`):** any compromised qube sending malformed headers without closing `qubes.GetImageRGBA` leaks hundreds of live dom0 `qrexec-client` processes, pipe FDs, and Xen grant mappings inside `qvm-sync-appmenus`, or permanently deadlocks `qvm-sync-appmenus` by writing >64 KiB to unread `stderr`. | Confirm max concurrent leaked `qrexec-client` / Xen grant ceiling per VM on live dom0. |
| 7 | `Q44-G-0078-02` | `duplicate` (harness-confirmed; `ADV:13-LOW-u2f-proxy-and-usb-proxy.md:106` & `patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-{main,r43-v438}.patch`, unsubmitted upstream, unfixed in `r44`/`r43`) | Yes (`src/usb-export` byte-identical in `r43` and `r44`, SHA-256 `8a1d7f0bf43c`) | `source-bound-shell-harness` + `source-bound-asan` (unmodified `r44` `src/usb-export` in `unshare -m` mount namespace against ASan+UBSan `r44` `qubesdb-daemon` + `qubesdb-cmd`) | `[AFTER_2_ATTACHES] attach1_watches=['/qubes-usb-devices'] attach2_watches=[] root_key_read_rc=0`; `[DETACH_1_OF_2] usb_export_rc=1 stderr='Failed to remove qubesdb-write\nFailed to remove' watch_events=[] root_key_exists_after=False`; `[DETACH_2_OF_2_SUPPRESSED] usb_export_rc=1 ... watch_count=0 root_key_exists_after=False` (`work/test_07_usb_export_cleanup.log`) | Stray trailing `\` in `usb-export:153` passes `qubesdb-write /qubes-usb-devices ''` as arguments to `qubesdb-rm`, deleting `/qubes-usb-devices` on the first USB detach and suppressing QubesDB watch notifications to dom0 on subsequent USB detaches (leaving `qvm-usb` / Devices widget state stale). | Verify dom0 `USBDeviceExtension` `devices_cache` desync on live `sys-usb` two-device detach. |
| 8 | `Q44-G-0087-01` | `reproduced-harness` | Yes (`preload-dispvm` byte-identical in `r43` and `r44`, SHA-256 `5644b377968b`; both `r44` and `r43` `dvmtemplate.py` and `dispvm.py` reproduced) | `source-bound-python-harness` (real `r44` and `r43` `linux/aux-tools/preload-dispvm`, `DVMTemplateMixin.on_feature_pre_set_preload_dispvm_max`, and `qubes.vm.dispvm.get_preload_templates`) | `[R44_PRE_SET_VALIDATION] len=4301 accepted_by_isdigit=True`; `[R44_BOOT_PRELOAD_CRASH] raised_ValueError=True good_dvm_calls=0 err='Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits...'`; `[R44_SUSPEND_SYNCED_COPY_CRASH] raised_ValueError=True`; identical on `R43_*` (`work/test_08_preload_dispvm_int.log`) | An untrusted backup restored in `--paranoid-mode` (via `85-admin-backup-restore.policy`) or a scoped `admin-local-rwx` management qube setting `preload-dispvm-max` to >=4,301 digits passes `value.isdigit()` and persists to `qubes.xml`, crashing `qubes-preload-dispvm.service` for all qubes on every boot and crashing `internal.SuspendPre`/`SuspendPost` (`systemctl suspend`). | Confirm live paranoid-mode `qvm-backup-restore` persistence and `qubes-preload-dispvm.service` failure in dom0. |
| 9 | `Q44-G-0090-01` | `reproduced-harness` | Yes (reproduced directly on both `r44` `qubes/app.py:891` and `r43` `qubes/app.py:614`) | `source-bound-python-harness` (real `r44` and `r43` `qubes.app.VMCollection`) | `[R44_DISPID_EXHAUSTION] max_dispid=10000 first_LookupError_after_cycles=9612 ... err='http://dilbert.com/strip/2001-10-25' failures_at_6d23h59m=20/20 recovered_after_7d=1448`; `[R43_DISPID_EXHAUSTION] max_dispid=10000 first_LookupError_after_cycles=9587 ... failures_at_6d23h59m=20/20` (`work/test_09_dispid_blacklist.log`) | **Default `@anyvm @dispvm allow` policy:** any compromised AppVM invoking `@dispvm` services in a loop (accelerated when RAM pressure causes `DispVM.start()` failures that immediately delete the unbooted DispVM into `_recent_dispids`) exhausts the 9,999-ID `dispid` pool after ~9,600 cycles, causing system-wide `LookupError` on all DispVM creations across dom0 and all qubes for up to 7 days (or until `qubesd` restart). | Measure wall-clock time to exhaust `_recent_dispids` via failed-start / fast-exit `@dispvm` calls on live dom0. |
| 10 | `Q44-G-0023-02` | `reproduced-harness` | Yes (reproduced directly on both `r44` `qrexec-agent-data.c:331` and `r43` `qrexec-agent-data.c:326`) | `source-bound-asan` (real `r44` and `r43` `qubes-core-qrexec/agent/qrexec-agent-data.c` + `libqrexec/{buffer,ioall,log}.c` compiled with `-Wall -Wextra -fsanitize=address,undefined`) | `[CONTROL_NO_FORKED_CHILD] refused_client_got_immediate_EOF=1`; `[ATTACK_HANDLE_NEW_PROCESS R44=1] child_pid=712004 child_inherited_SOCK_CLOEXEC_fds={client_fd:1,ctrl_vchan_fd:1,trigger_fd:1} after_parent_close_refused_client_EOF=0 ctrl_vchan_EOF=0`; identical on `R44=0` (`work/test_10_qrexec_fd_leak.log`) | In any headless qube (`sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`) or non-fork-server service (`qubes.UpdatesProxy`, `qubes.ConnectTCP`, `nogui:`, `root`), `handle_new_process()` forks without `exec()` or closing FDs `>= 3`, leaking open `SOCK_CLOEXEC` FDs into long-lived children: refused local `qrexec-client-vm` calls hang indefinitely instead of receiving EOF, and `ctrl_vchan` stays pinned across `qubes-qrexec-agent` restarts. | Confirm live `qrexec-client-vm` refusal hang on `sys-net` while a TemplateVM holds `qubes.UpdatesProxy` open. |
| 11 | `Q43-D-0011-01` + `Q43-D-0011-04` | `reproduced-harness` (partial duplicate: `Q43-D-0011-01` duplicates unsubmitted `patches/qubes-gui-daemon.patch:2039`; `Q43-D-0011-04` mutual recursion `RecursionError` & cache eviction is net-new) | Yes (both sub-leads reproduced directly on both `r44` and `r43` `icon-receiver`) | `source-bound-python-harness` (real `r44` and `r43` `icon-receiver` + real `qubesimgconverter` + real `xcffib`/`libxcb` against real headless `Xvfb`) | `[R44_Q43_D_0011_04_CACHE_EVICTION] cache_len=5 victim_work_icon_still_cached=False`; `[R44_Q43_D_0011_04_MUTUAL_RECURSION] refresh_calls_for_10_CreateNotify=50 raised_RecursionError_on_CreateNotify_burst=True`; `[R44_Q43_D_0011_01_2048x2048_BIGREQ] needed_units=4194312 max_req_units=4194303 direct_exc=ConnectionException xcb_has_error=4(REQ_LEN_EXCEED=4)`; identical on `R43_*` (`work/test_11_icon_receiver.log`) | **Default policy (`qubes.WindowIconUpdater * @anyvm dom0 allow`):** (1) `Q43-D-0011-01`: one `2048x2048` icon exceeds Xorg BIG-REQUESTS (`4,194,312 > 4,194,303` 4-byte units), raising `xcb.ConnectionException` -> `sys.exit(1)` and killing `icon-receiver` for all qubes; (2) `Q43-D-0011-04`: 5 fake window IDs evict other qubes' cached icons and trigger `5x` X11 scan amplification plus unhandled mutual-recursion `RecursionError` on `CreateNotifyEvent` bursts. | Confirm `systemd` restart/rate-limit behavior of `qubes-icon-receiver` in dom0/GuiVM. |
| 12 | `Q43-D-0005-04` / `Q44-G-0010-02` | `duplicate` (harness-confirmed; `ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md:63-79` [`H03-03`] & `patches/third-pass/02-qubes-gui-daemon-override-redirect-border-and-invariants.patch:17-19`, unsubmitted upstream, unfixed in `r44`/`r43`) | Yes (reproduced on both `r44` `xside.c:2841` and `r43` `xside.c:2587`) | `source-bound-asan` (Clang 18 `-fsanitize=memory -fsanitize-memory-track-origins=2` + GCC 13 `-O2 -Wall -Wextra -fsanitize=address,undefined` + GCC 13 `-O2` stack-poison wire proof on real `r44` and `r43` `xside.c`) | `R44 MSan`: `WARNING: MemorySanitizer: use-of-uninitialized-value` at `xside.c:2845:9` (`origin: allocation of 'map_info.i' at xside.c:2841:9`); `R43 MSan`: `xside.c:2591:9` (`origin: xside.c:2587:9`); `R44/R43 -O2 wire`: `[MAPNOTIFY_WIRE] total_tx_bytes=52 hdr.type=132(MSG_MAP=132) hdr.window=0x777 hdr.untrusted_len=8 map_info.transient_for=0xdeadbeef map_info.override_redirect=0x00000000` (`work/test_12_xside_mapnotify_leak.log`) | Docked tray-icon `MapNotify` in `process_xevent_mapnotify()` sends 4 uninitialized bytes of dom0/GuiVM `qubes-guid` stack memory (`map_info.transient_for`) across vchan to the untrusted guest per `MSG_MAP` (previously demonstrated live on Qubes 4.3.2 in `ADV:23`). | Already demonstrated live on bare-metal Qubes OS 4.3.2 (`ADV:23`); confirm post-fix `= { 0 }` when upstreaming. |

---

## Verbatim Decisive Harness Output Per Lead

### 1. `Q44-G-0071-01` — `qubes-linux-utils/udev/udev-block-add-change:61` (`reproduced-harness`)
Script: `work/test_01_udev_block_tab.py` | Raw log: `work/test_01_udev_block_tab.log`
```text
Parity: r44_sha256=1b8077aff3e7f873 r43_sha256=1b8077aff3e7f873 identical=True
[CONTROL_NO_TAB] udev_E_line=b'E: ID_FS_VERSION=1.0.00' rc=1 cmd_hit=None injected_env_in_child=False qdb_writes=2
[CASE_A_TAB_COMMAND_EXEC] udev_E_line=b'E: ID_FS_VERSION=1.0\tmarkcmd\tFROM_ISW' rc=1 cmd_hit='MARKER_CMD_RAN uid=0 argc=9 first_arg=FROM_ISW' injected_env_in_child=False qdb_writes=1
[CASE_B_TAB_ENV_INJECT] udev_E_line=b'E: ID_FS_VERSION=1.0\tINJECTED_VAR=tab_ok' rc=1 cmd_hit=None injected_env_in_child=True qdb_writes=2
```

### 2. `Q44-G-0145-01` — `qubes-core-agent-linux/network/qubes-ipv4.nft:26` & `qubes-ipv6.nft:32` (`reproduced-harness`)
Script: `work/test_02_nft_related_bypass.py` | Raw log: `work/test_02_nft_related_bypass.log`
```text
Parity qubes-ipv4.nft: r44=25b2d7e5a6dd r43=25b2d7e5a6dd identical=True nft_check_rc=0
Parity qubes-ipv6.nft: r44=3228a04c3d56 r43=3228a04c3d56 identical=True nft_check_rc=0
Parity qubes-antispoof.nft: r44=7bab78cc73e5 r43=7bab78cc73e5 identical=True nft_check_rc=0
[CONTROL_DIRECT_IPV4_A_TO_B] both_policy=drop delivered_to_B=False
[FINDER_SELF_SEEDED_OUTER_DADDR_MISMATCH] delivered_to_B=False (blocked by kernel outer_daddr==inner_src check)
[REPRODUCED_IPV4_INTER_QUBE_UNNAT_BYPASS] both_policy=drop delivered_to_B=True src=10.137.0.10 dst=10.137.0.11 oifgroup2_rule='oifgroup 2 counter packets 0 bytes 0 drop'
[REPRODUCED_IPV6_INTER_QUBE_BYPASS] both_policy=drop delivered_to_B=True src=fd09:24ef:4179::a dst=fd09:24ef:4179::b oifgroup2_rule='oifgroup 2 counter packets 0 bytes 0 drop'
[REPRODUCED_IPV4_INTER_QUBE_VIA_SNAT_DNAT] delivered_to_B=True src=10.137.0.10 dst=10.137.0.11
[REFUTED_FINDER_PATH2_BLOCKED_INTERNET_IP] dst=198.51.100.99 delivered_to_WAN=False (outer_daddr!=inner_src -> CT_INVALID)
```

### 3. `Q44-G-0002-01` + `Q43-D-0001-01` — `qubes-core-vchan-xen/vchan/io.c` (`reproduced-harness`)
Source: `work/test_03_vchan_live2.c` | Raw log: `work/test_03_vchan_live2.log`
```text
=== BUILD TARGET R44_BUILD=1 ===
[Q43-D-0001-01 CONTROL srv_live=1 unpriv_client] libvchan_is_open=0 self_evtchn_queries=1 srv_live_after=0
[Q43-D-0001-01 ATTACK srv_live=2 unpriv_client dying_peer] libxenvchan_is_open=2 libvchan_is_open=2 (truthy=1) self_evtchn_queries=0
[Q43-D-0001-01 DOM0_CLIENT srv_live=2 live_peer_closed_evtchn] libvchan_is_open=2 self_evtchn_queries=0
[Q44-G-0002-01 R44_CONTROL cli_live=1 @releaseDomain] sel_fd_pollin_after=0 wait_rc=0 10s_poll_loops=0
[Q44-G-0002-01 R44_ATTACK cli_live=2 @releaseDomain] sel_fd_pollin=1 vchan_fd_pollin=0 10s_poll_loops=4 poll_nfds=1 survived_EINTR=1 watch_fd_still_unread=1 exit_on_kill_rc=-1

=== BUILD TARGET R44_BUILD=0 ===
[Q43-D-0001-01 CONTROL srv_live=1 unpriv_client] libvchan_is_open=0 self_evtchn_queries=1 srv_live_after=0
[Q43-D-0001-01 ATTACK srv_live=2 unpriv_client dying_peer] libxenvchan_is_open=2 libvchan_is_open=2 (truthy=1) self_evtchn_queries=0
[Q43-D-0001-01 DOM0_CLIENT srv_live=2 live_peer_closed_evtchn] libvchan_is_open=2 self_evtchn_queries=0
[Q44-G-0002-01 R43_CHECK cli_live=2] woke_on_other_releaseDomain=0 direct_libvchan_wait_10s_loops=4 survived_EINTR=1 exit_on_kill_rc=-1
```

### 4. `Q44-G-0088-01` — `qubes-core-admin/linux/system-config/destroy-snapshot:38` (`reproduced-harness`)
Script: `work/test_04_destroy_snapshot.py` | Raw log: `work/test_04_destroy_snapshot.log`
```text
Parity create-snapshot: r44=69d009669c0f r43=69d009669c0f identical=True
Parity destroy-snapshot: r44=9105e542f2ae r43=9105e542f2ae identical=True
[STEP1_TPL_STARTED] origin_exists=True inter_cow_snap_exists=True tcow_loops=1
[STEP2_APPVM_A_STARTED] A_sees_c0=b'BASE_CHUNK0_CLEAN_EPOCH0' A_sees_c1=b'BASE_CHUNK1_CLEAN_EPOCH0'
[STEP3_APPVM_A_STOPPED_WHILE_TPL_LIVE] origin_still_open=True leaf_A_exists=False inter_cow_snap_exists=False leaked_tcow_loops=1
[STEP4_PEER_APPVM_B_STARTED_TORN_SNAPSHOT] B_chunk0=b'BASE_CHUNK0_CLEAN_EPOCH0' (epoch0_from_stale_cow=True) B_chunk1=b'TPL_LIVE_CHUNK1_AFTER_A_STOP_LEAKED' (leaked_live_tpl_write=True)
[STEP5_AFTER_TPL_STOPPED] leaked_tcow_loops=1 devices=['/dev/loop4']
```

### 5. `Q44-G-0055-01` + `Q44-G-0005-01` — `qubesdb/daemon/db-cmds.c:713` & `gui-common/txrx-vchan.c:77` (`reproduced-harness`)
Source: `work/test_05_vchan_toctou.c` | Raw log: `work/test_05_vchan_toctou.log`
```text
=== LEAD 5 TOCTOU HARNESS R44_BUILD=1 ===
[Q44-G-0005-01 CONTROL] paste_completed peer_guid_flock_rc=0
[Q44-G-0005-01 ATTACK write_data TOCTOU] thread_parked_in_vchan_wait=1 peer_guid_flock_rc=-1 errno=11(EWOULDBLOCK=1)
[Q44-G-0055-01 ATTACK handle_vchan_data TOCTOU] daemon_parked_in_libvchan_recv=1 dom0_qubesd_reply_ready=0
[Q44-G-0055-01 ATTACK vchan_write_nonblock TOCTOU] daemon_parked_in_libvchan_write=1

=== LEAD 5 TOCTOU HARNESS R44_BUILD=0 ===
[Q44-G-0005-01 CONTROL] paste_completed peer_guid_flock_rc=0
[Q44-G-0005-01 ATTACK write_data TOCTOU] thread_parked_in_vchan_wait=1 peer_guid_flock_rc=-1 errno=11(EWOULDBLOCK=1)
[Q44-G-0055-01 ATTACK handle_vchan_data TOCTOU] daemon_parked_in_libvchan_recv=1 dom0_qubesd_reply_ready=0
[Q44-G-0055-01 ATTACK vchan_write_nonblock TOCTOU] daemon_parked_in_libvchan_write=1
```

### 6. `Q44-G-0064-01` — `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:273` (`reproduced-harness`)
Script: `work/test_06_imgconverter_leak.py` | Raw log: `work/test_06_imgconverter_leak.log`
```text
Parity qubesimgconverter/__init__.py: r44=1099eda8d2a0 r43=1099eda8d2a0 identical=True
[CONTROL_VALID_ICON] size=(1, 1) child_poll=0 stdout_closed=True stderr_closed=False
[DEFECT1_MALFORMED_HEADER_LEAK] iterations=8 caught_ValueError=8 leaked_live_qrexec_procs=8 leaked_open_stderr_fds=8
[DEFECT2_STDIN_BROKEN_PIPE] raised_BrokenPipeError=True stdin_closed=False stdout_closed=False stderr_closed=False
[DEFECT3_UNREAD_STDERR_DEADLOCK] deadlocked_in_wait=True child_wchan='pipe_write' drained_stderr_bytes=65536 unblocked_after_drain=True
```

### 7. `Q44-G-0078-02` — `qubes-app-linux-usb-proxy/src/usb-export:150` (`duplicate`, harness-confirmed)
Script: `work/test_07_usb_export_cleanup.py` | Raw log: `work/test_07_usb_export_cleanup.log`
```text
Parity src/usb-export: r44=8a1d7f0bf43c r43=8a1d7f0bf43c identical=True
[AFTER_2_ATTACHES] attach1_watches=['/qubes-usb-devices'] attach2_watches=[] root_key_read_rc=0
[DETACH_1_OF_2] usb_export_rc=1 stderr='Failed to remove qubesdb-write\nFailed to remove' watch_events=[] root_key_exists_after=False
[DETACH_2_OF_2_SUPPRESSED] usb_export_rc=1 stderr='Failed to remove qubesdb-write\nFailed to remove' watch_events=[] watch_count=0 root_key_exists_after=False
```

### 8. `Q44-G-0087-01` — `qubes-core-admin/linux/aux-tools/preload-dispvm:22` (`reproduced-harness`)
Script: `work/test_08_preload_dispvm_int.py` | Raw log: `work/test_08_preload_dispvm_int.log`
```text
Parity preload-dispvm: r44=5644b377968b r43=5644b377968b identical=True
[R44_CONTROL] good_dvm_calls=[('default-dvm', 'admin.vm.CreateDisposable', 'preload')]
[R44_PRE_SET_VALIDATION] len=4301 accepted_by_isdigit=True
[R44_BOOT_PRELOAD_CRASH] raised_ValueError=True good_dvm_calls=0 err='Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit'
[R44_SUSPEND_SYNCED_COPY_CRASH] raised_ValueError=True err='Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit'
[R43_CONTROL] good_dvm_calls=[('default-dvm', 'admin.vm.CreateDisposable', 'preload')]
[R43_PRE_SET_VALIDATION] len=4301 accepted_by_isdigit=True
[R43_BOOT_PRELOAD_CRASH] raised_ValueError=True good_dvm_calls=0 err='Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit'
[R43_SUSPEND_SYNCED_COPY_CRASH] raised_ValueError=True err='Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit'
```

### 9. `Q44-G-0090-01` — `qubes-core-admin/qubes/app.py:891` (`reproduced-harness`)
Script: `work/test_09_dispid_blacklist.py` | Raw log: `work/test_09_dispid_blacklist.log`
```text
[R44_DISPID_EXHAUSTION] max_dispid=10000 first_LookupError_after_cycles=9612 recent_blacklist_len_at_first_fail=9612 err='http://dilbert.com/strip/2001-10-25' failures_at_6d23h59m=20/20 recovered_after_7d=1448
[R43_DISPID_EXHAUSTION] max_dispid=10000 first_LookupError_after_cycles=9587 recent_blacklist_len_at_first_fail=9587 err='http://dilbert.com/strip/2001-10-25' failures_at_6d23h59m=20/20 recovered_after_7d=2344
```

### 10. `Q44-G-0023-02` — `qubes-core-qrexec/agent/qrexec-agent-data.c:331` (`reproduced-harness`)
Source: `work/test_10_qrexec_fd_leak.c` | Raw log: `work/test_10_qrexec_fd_leak.log`
```text
[CONTROL_NO_FORKED_CHILD] refused_client_got_immediate_EOF=1
[ATTACK_HANDLE_NEW_PROCESS R44=1] child_pid=712004 child_inherited_SOCK_CLOEXEC_fds={client_fd:1,ctrl_vchan_fd:1,trigger_fd:1} after_parent_close_refused_client_EOF=0 ctrl_vchan_EOF=0
[AFTER_PEER_DISCONNECT R44=1] refused_client_EOF=1 ctrl_vchan_EOF=1

[ATTACK_HANDLE_NEW_PROCESS R44=0] child_pid=712021 child_inherited_SOCK_CLOEXEC_fds={client_fd:1,ctrl_vchan_fd:1,trigger_fd:1} after_parent_close_refused_client_EOF=0 ctrl_vchan_EOF=0
[AFTER_PEER_DISCONNECT R44=0] refused_client_EOF=1 ctrl_vchan_EOF=1
```

### 11. `Q43-D-0011-01` + `Q43-D-0011-04` — `qubes-gui-daemon/window-icon-updater/icon-receiver` (`reproduced-harness`, partial duplicate on `0011-01`)
Script: `work/test_11_icon_receiver.py` | Raw log: `work/test_11_icon_receiver.log`
```text
[R44_CONTROL_32x32] max_req_units=4194303 icon_cardinals_set=1026 conn_has_error=0
[R44_Q43_D_0011_04_CACHE_EVICTION] cache_len=5 victim_work_icon_still_cached=False
[R44_Q43_D_0011_04_MUTUAL_RECURSION] refresh_calls_for_10_CreateNotify=50 raised_RecursionError_on_CreateNotify_burst=True
[R44_Q43_D_0011_01_2048x2048_BIGREQ] needed_units=4194312 max_req_units=4194303 direct_exc=ConnectionException xcb_has_error=4(REQ_LEN_EXCEED=4) raised_ConnectionException=ConnectionException
[R43_CONTROL_32x32] max_req_units=4194303 icon_cardinals_set=1026 conn_has_error=0
[R43_Q43_D_0011_04_CACHE_EVICTION] cache_len=5 victim_work_icon_still_cached=False
[R43_Q43_D_0011_04_MUTUAL_RECURSION] refresh_calls_for_10_CreateNotify=50 raised_RecursionError_on_CreateNotify_burst=True
[R43_Q43_D_0011_01_2048x2048_BIGREQ] needed_units=4194312 max_req_units=4194303 direct_exc=ConnectionException xcb_has_error=4(REQ_LEN_EXCEED=4) raised_ConnectionException=ConnectionException
```

### 12. `Q43-D-0005-04` / `Q44-G-0010-02` — `qubes-gui-daemon/gui-daemon/xside.c:2841` / `r43:2587` (`duplicate`, harness-confirmed)
Source: `work/test_12_xside_mapnotify_leak.c` | Raw log: `work/test_12_xside_mapnotify_leak.log`
```text
=== R44 CLANG 18 MSAN (-fsanitize=memory -fsanitize-memory-track-origins=2) rc=1 ===
==746432==WARNING: MemorySanitizer: use-of-uninitialized-value
    #0 0x555555626e9c in libvchan_write <lanes>/QUBES-HARNESS-BATCH4/work/test_12_xside_mapnotify_leak.c:128:13
    #4 0x555555627739 in process_xevent_mapnotify <lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:2845:9
  Uninitialized value was created by an allocation of 'map_info.i' in the stack frame
    #0 0x555555627691 in process_xevent_mapnotify <lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:2841:9

=== R44 GCC 13 -O2 STACK-POISON WIRE PROOF rc=0 ===
[MAPNOTIFY_WIRE] total_tx_bytes=52 hdr.type=132(MSG_MAP=132) hdr.window=0x777 hdr.untrusted_len=8 map_info.transient_for=0xdeadbeef map_info.override_redirect=0x00000000

=== R43 CLANG 18 MSAN (-fsanitize=memory -fsanitize-memory-track-origins=2) rc=1 ===
==746493==WARNING: MemorySanitizer: use-of-uninitialized-value
    #0 0x5f18c8452afc in libvchan_write <lanes>/QUBES-HARNESS-BATCH4/work/test_12_xside_mapnotify_leak.c:128:13
    #4 0x5f18c8453399 in process_xevent_mapnotify <lanes>/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:2591:9
  Uninitialized value was created by an allocation of 'map_info.i' in the stack frame
    #0 0x5f18c84532f1 in process_xevent_mapnotify <lanes>/qubeswave/trees/r43/qubes-gui-daemon/gui-daemon/xside.c:2587:9

=== R43 GCC 13 -O2 STACK-POISON WIRE PROOF rc=0 ===
[MAPNOTIFY_WIRE] total_tx_bytes=52 hdr.type=132(MSG_MAP=132) hdr.window=0x777 hdr.untrusted_len=8 map_info.transient_for=0xdeadbeef map_info.override_redirect=0x00000000
```
