# QUBES-HARNESS-BATCH8 Verification Results

Pinned source trees audited (read-only, verified clean `git status`):
- `r44`: `qubes-core-admin@f4313e5`, `qubes-core-agent-linux@8966e19`, `qubes-core-qrexec@b36b251`, `qubes-core-qubesdb@ec6e829`, `qubes-gui-daemon@cd07ead`
- `r43`: `qubes-core-admin@d092db8`, `qubes-core-agent-linux@e1cf558`, `qubes-core-qrexec@205db68`, `qubes-core-qubesdb@ec6e829`, `qubes-gui-daemon@89e98a4`

Host tools used: Python `3.12.3`, `nftables v1.0.9` in `unshare -Urn`, `gcc 13.3.0` (`-Wall -Wextra -fsanitize=address,undefined`), real headless `Xvfb` with `xcffib`.

## Per-Lead Summary Table

| # | lead_id | verdict | r44_affected | r43_affected | evidence_tier | decisive_lines | real_qubes_impact | remaining_live_gap |
|---|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0098-01` (`qubes/firewall.py:150` + `qubesagent/firewall.py`) | `reproduced-harness` | `yes` | `yes` | Source-bound Python (`qubes.firewall` + `qubesagent.firewall`) + real `nft -c -f` / `nft -f` in `unshare -Urn` | `work/h01_q44_g_0098_01.log`: `1.2.3.4/032` -> `DstHost.prefixlen=32`, `ip_network=1.2.3.4/32`, `nft` loads `ip daddr 1.2.3.0/26 accept`; `192.168.1.0/024` -> `192.168.0.0/20`; `10.0.0.0/010` -> `10.0.0.0/8`; `2001:db8::1/064` -> `2001:db8::/52`; `/08`, `/09`, `/0128` -> `nft_c=1` syntax error; `DESYNC_DROP 1.2.3.4/032`: `is_blocked(1.2.3.5)=False` while `nft` rejects `1.2.3.0/26` | Conditional firewall-boundary widening / conntrack desync (requires zero-padded CIDR supplied via `qvm-firewall`, delegated admin, or backup-restore XML/API; not reachable directly by an unprivileged AppVM on default config) | Live `sys-firewall` QubesDB -> `qubes-firewall` daemon reload and `conntrack -D` execution with real packets across a running NetVM |
| 2 | `Q44-G-0044-01` (`qrexec/policy/parser.py:431`) | `reproduced-harness` *(prior symptom note in `qubes-mcp`: `history.tsv:236`, `advisories/04-community-projects/04-LOW-qubes-mcp-qube-name-probes.md:23,35`)* | `yes` | `yes` | Source-bound Python (`qrexec.policy.parser`) against shipped `90-default.policy` rules | `work/h02_q44_g_0044_01.log`: `work`/`anon-whonix` `qubes.Notifications` + `fedora-44` `qubes.UpdatesProxy`: nonexistent name or `uuid:` -> normalized `@default` -> `ALLOW(notify=False)`; existing `vault`, `uuid:2222...`, hidden `internal=True` `disp-preload` -> `DENY(notify=True)` | Default-config `guest -> dom0` cross-qube existence oracle (confidentiality leak of guessable qube names/UUIDs including hidden `internal=1` preloaded disposables; hits trigger default `notify=True` deny toast in dom0, misses are silent) | Live `qrexec-client-vm` exit-code / dom0 toast observation on stock R4.3/R4.4 (`qubes.Notifications` already observed live in `qubes-mcp` advisory; `uuid:` and `qubes.UpdatesProxy` not re-run live) |
| 3 | `Q44-G-0045-01` (`qrexec/policy/parser.py:1066`) | `reproduced-harness` | `yes` | `yes` | Source-bound Python (`qrexec.policy.parser`, `qrexec_policy_exec`, real `splitgpg2.load_config_files`) | `work/h03_q44_g_0045_01.log`: `Request.source='uuid:aaaa...'`; `AllowResolution.execute` emits `policy_source=uuid:aaaa...`; loopback guard bypassed (`ALLOWED` vs canonical name `BLOCKED`); `Ask` `in_icons=False`; `splitgpg2('remote-vm')` `no`/`no` vs `splitgpg2('uuid:aaaa...')` falls back to `[DEFAULT]` `yes`/`yes` | Opt-in only (requires experimental `RemoteVM` + compromised `relayvm`): bypasses per-client `[client:<name>]` policy in `split-gpg2`, spoofs prompt/QubesIncoming dir, bypasses loopback guard, breaks `qrexec-policy-agent` icon lookup on `ask` | Live `MSG_TRIGGER_SERVICE4` over vchan from a `relayvm` through `qrexec-daemon` -> `qrexec-policy-daemon` -> target `split-gpg2` / `qfile-unpacker` / `qrexec-policy-agent` |
| 4 | `Q44-G-0046-03` (`qrexec/policy/parser.py:1890`) | `duplicate` *(parts 1 & 2 already in `advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md:121,189-205`, `audit/phase1/qrexec.md:49-67`, `patches/third-pass/07-qubes-core-qrexec-policy-fixes.patch:23`; part 3 cross-rule attribute loss is NEW & reproduced)* | `yes` | `yes` | Source-bound Python (`qrexec.policy.parser.StringPolicy`) | `work/h04_q44_g_0046_03.log`: `SUB1a/1b/1c` late normalization lets `handle_user_response` return `AllowResolution` for denied `@dispvm:default-dvm`/`dom0`; `SUB2` raises `KeyError: 'deleted-dvm'`; **NEW `SUB3a/3b`**: `user=nobody autostart=no` and `target=sandbox` on `vault` lost -> `AllowResolution(target='vault', user=None, autostart=True)` | Custom-policy / opt-in GuiVM impact: compromised `sys-gui` can approve denied `@dispvm:<tpl>`/`dom0` or drop `user=`/`autostart=no`/`target=` restrictions without dom0 interaction; on default dom0 GUI, requires user approval in prompt | Live `policy.Ask` round-trip with `sys-gui` returning `allow:vault` for `SUB3a/3b` (`SUB1` already verified live in `ADV:20`) |
| 5 | `Q44-G-0108-06` (`ext/audio.py:147`) + `Q44-G-0110-01` (`ext/gui.py:132`) | `reproduced-harness` | `yes` | `yes` | Source-bound Python (real `qubes.Qubes`, `AUDIO`, `GUI`, `SystemInfoCache`) | `work/h05_q44_g_0108_06_0110_01.log`: after `del app.default_audiovm; del app.default_guivm`, `work.audiovm=dom0`, `work.guivm=dom0`, yet `work.tags=['audiovm-sys-audio', 'guivm-sys-gui']` and `SystemInfoCache` still serves `guivm='sys-gui', tags=['audiovm-sys-audio', 'guivm-sys-gui']` | Opt-in (`sys-audio` / `sys-gui*` set as system default, then revoked via reset or deletion): revoked AudioVM/GuiVM keeps `@tag:audiovm-*`/`@tag:guivm-*`, `policy.EvalGUI`, and `policy.Ask` authorization across all default-AudioVM/GuiVM qubes until `qubesd` restart or manual per-VM update | Live `qubes-prefs -D default_audiovm` / `default_guivm` followed by live `qrexec-policy-daemon` / `admin.Events` call and `/qubes-audio-domain-xid` check on running qubes |
| 6 | `Q44-G-0109-01` + `Q44-G-0109-02` (`ext/block.py:270,401`) | `reproduced-harness` *(`Q44-G-0109-02` NEW; `Q44-G-0109-01` is `duplicate` of `audit/phase1/core-admin.md:48-56` M4, `advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md:58-62`, `patches/qubes-core-admin.patch:185-234`)* | `yes` | `yes` | Source-bound Python (`BlockDeviceExtension`, `BlockDevice`, `DeviceCollection`) + real `libqubesdb.so` `qdb_list` | `work/h06_q44_g_0109_01_02.log`: `SUB1a/1b` (`sda->sda`, `sda<->sdb`) raise `RecursionError`; **NEW `SUB2`** (`parent=b'a'*50` -> 72-byte path) raises unhandled `qubesdb.Error: Error(0, 'Success')` in `device_get`; real `libqubesdb.so` `qdb_list(len=72)` returns `NULL` without modifying `errno` | Default-config `guest -> dom0` availability/reliability DoS on `qubesd` (breaks block device listing/events/detach/attach and victim VM startup when a block assignment exists on the offending backend qube; no confidentiality/integrity break) | Live `qubesdb-write /qubes-block-devices/sda/parent` inside a running guest observing dom0 `qubesd` `admin.Events` / `qvm-block` / victim `qvm-start` failure |
| 7 | `Q44-G-0131-03` (`qubes/vm/appvm.py:58`) | `reproduced-harness` | `yes` | `no` | Source-bound Python (real `qubes.Qubes` XML save/reload with temp `file` pool) | `work/h07_q44_g_0131_03.log`: `r44` `Qubes.load()` with `default-dvm` (`active_template=a-tpl-1`, `template=a-tpl-2`) + `sys-firewall` (`DispVM`) crashes with `AttributeError: 'NoneType' object has no attribute 'init_volume'` at `appvm.py:43`; control `aaa-firewall` loads cleanly; `r43` lacks `apply_deferred_template`/`domain_loaded` | `r44`-only dom0 reliability/availability defect: breaks `qubesd` startup and `qvm-backup` (`offline_mode=True`) whenever a disposable template has a pending deferred template change and an alphabetically-later halted disposable (e.g. `default-dvm` < `sys-firewall`). No untrusted guest trigger | Live `r44` dom0 `qubesd` restart or `qvm-backup` run with a pending deferred template on `default-dvm` and halted `sys-firewall` |
| 8 | `Q44-G-0061-02` (`qubes-core-qubesdb/python/qubesdb.c:112`) | `duplicate` *(already documented & patched in `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch:151-153,250-371`, `qubes-core-qubesdb-r43.patch:11`, `qubes-core-qubesdb-r43-v434.patch:152`; `usb-proxy` `core3ext.py` 64-byte path caller is a new trigger)* | `yes` | `yes` | Real C harness compiled with `gcc -Wall -Wextra -fsanitize=address,undefined` linking unmodified `python/qubesdb.c` + `client/qdb-client.c` | `work/h08_q44_g_0061_02.log`: 0 ASan/UBSan errors; 70-byte `/qubes-usb-devices/1-.../connected-to` yields `Error(0,'Error')` (`errno=0`), `None` (`ENOENT`), `DisconnectedError` (`EPIPE`), `InterruptedError` (`EINTR`), `Error(13,'Permission denied')` (`EACCES`); `core3ext.py` `usb_device_re` accepts 57-byte key -> 70-byte dom0 read path on both `r44` and `r43` | Default-config `guest -> dom0` availability/reliability DoS (compromised guest writing a 51-63 byte `/qubes-usb-devices/<id>` key matching `usb_device_re` triggers overlong dom0 `qdb_read` with nondeterministic stale-`errno` failure in USB listing / `qubesd` startup) | Live guest `qubesdb-write /qubes-usb-devices/1-123...` observing dom0 `qubesusbproxy` watch and `qubesd` restart |
| 9 | `Q44-G-0107-01` (`qubes/api/misc.py:56`; overlaps internal-wave `Q44-G-0112-01` at `supported_features.py:81`) | `reproduced-harness` *(distinct from `EXP-U7-01`/`PR #1023` count cap; internal-wave duplicate of `Q44-G-0112-01`)* | `yes` | `differs` | Source-bound Python (real `QubesMiscAPI`, `SupportedFeaturesExtension`, `QubesAdminAPI`, XML reload) | `work/h09_q44_g_0107_01.log`: `qubes.FeaturesRequest` stores `supported-rpc.evil/slash`, `:colon`, `@at` in both `r44` & `r43`; on `r44`, `admin.vm.feature.List` returns them while `Get` & `Remove` raise `ProtocolError: Argument contains characters outside safe set` and keys persist in `qubes.xml`; on `r43` (`_allowed_arg_chars=False`, `_validate_feature_name=False`), `Get` & `Remove` succeed | Default-config `guest -> dom0` management/reliability DoS on `r44`: any AppVM/DispVM injects persistent `/`, `:`, `@` feature names that break `qvm-features`, `qvm-clone`, Salt, and `admin.vm.feature.Remove` across reboots; on `r43` keys are stored unvalidated but Admin API `Get`/`Remove` still handle them | Live `qubes.FeaturesRequest` from an AppVM on `r44` followed by `qvm-features <vm>` and `qvm-clone` |
| 10 | `Q44-G-0111-01` (`qubes/ext/pci.py:516`) | `reproduced-harness` *(opt-in PV only; **HVM default reachability refuted**; stray-arg `vm.log.exception` overlaps `EXP-U18-07` in `work/EXP-U18/findings.json:113-128`)* | `yes` *(opt-in PV only)* | `yes` *(opt-in PV only)* | Source-bound Python (real `PCIDeviceExtension.on_device_pre_detached_pci` + `QubesVM.run_service_for_stdio` inspection) | `work/h10_q44_g_0111_01.log`: `CASE1_HVM_EMPTY_XL_PCILIST: rpc_called=False`; `CASE2_GUEST_VETO: CalledProcessError(rc=1), detachDevice_called=False`; `CASE3_GUEST_HANG: HUNG PAST 0.25s`; `run_service_for_stdio`: `uses_PIPE=True, has_timeout_param=False`; `r44` `SUPPORTED_ASSIGNMENT_MODES={REQUIRED}` | Opt-in PV PCI qubes only (after `unassign()`): compromised guest can veto live PCI detach, hang the detach RPC indefinitely, or stream unbounded stdout/stderr into `qubesd` memory (availability DoS). Default HVM `sys-net`/`sys-usb` are NOT affected today because `REQUIRED` blocks live detach and `xl pci-list` is empty for HVM stubdoms (`EXP-U18-01`) | Live PV PCI qube live-detach test with a streaming/hanging `qubes.DetachPciDevice` measuring real `qubesd` RSS growth |
| 11 | `Q44-G-0022-02` (`window-icon-updater/icon-receiver:274`) | `reproduced-harness` | `yes` | `yes` | Real unmodified `icon-receiver` running against real headless `Xvfb` with two real Unix-socket clients (`attacker`, `victim`) | `work/h11_q44_g_0022_02.log`: on both `r44` and `r43`, 60 unchecked `ChangeProperty` calls on destroyed attacker window inject `WindowError` into libxcb event queue; `handle_pending_events()` aborts draining on first error, leaving errors stranded, and `victim`'s unrelated socket disconnects (`victim_disconnected=True`) on its next valid `1x1` icon update; pure socket race `TEST_B` hit `0/30` without WM reparenting | Default-config `guest -> dom0/GuiVM` cross-qube cosmetic availability disruption (disconnecting other qubes' `icon-sender` sessions; no confidentiality/integrity impact) | Live Qubes Xorg + `xfwm4` reparenting (`watch_window` race) triggering `BadWindow` bursts purely from guest `qubes-guid` + `qubes.WindowIconUpdater` without direct `set_icon_for_window` injection |
| 12 | `Q44-G-0020-02` (`qubesguidaemon/mic.py:144`) + `Q44-G-0008-02` (`gui-daemon/xside.c:1184`) | `duplicate` *(`0020-02` Sub-A in `work/LEFTOVER-XFAM-20261217/SUMMARY.md:14,70-87` & `work/ENTRY-VMDATA-20261217-ver/SUMMARY.md:15,56`; `0008-02` in `work/ENTRY-GUI-AUDIO-20261217/FINDINGS.md:7,15-64` L1; `0020-02` Sub-B unguarded `run_service_for_stdio` in `mic.py` is NEW & reproduced)* | `yes` | `yes` | Source-bound Python (`MicDeviceExtension`) + source verification of `xside.c` | `work/h12_q44_g_0020_02_0008_02.log`: `MIC_NETVM_DETACH` & `MIC_NETVM_ATTACH` both `BLOCKED with QubesVMError`, `qdb_writes=[]`; **NEW `MIC_AUDIOVM_HANG`**: `HUNG PAST 0.25s`; `xside.c` `run_clipboard_rpc` (`r44:1184`, `r43:1103`) holds `inter_appviewer_lock` (`open` at `:747` without `O_CLOEXEC`) across unbounded `waitpid(pid, &status, 0)` (`r44:1252`, `r43:1171`) | Both opt-in / availability only: `0020-02` requires non-dom0 `sys-audio` (Sub-A also requires a `netvm` on `sys-audio`; Sub-B requires compromised `sys-audio`); `0008-02` requires StandaloneVM / `-Q` `rpc-clipboard` and user Ctrl+Shift+C/V (already live-proven on `<lab-host>` in `ENTRY-GUI-AUDIO-20261217`) | Live `sys-audio` streaming stdout in `qubes.AudioInputDisable` (`0020-02` Sub-B); Sub-A (`LEFTOVER-XFAM-20261217`) and `0008-02` (`ENTRY-GUI-AUDIO-20261217`) already have live bare-metal proofs |

---

## Verbatim Decisive Outputs

### Lead 1 — `Q44-G-0098-01` (`work/h01_q44_g_0098_01.log`)
```text
================ TREE: r44 ================
CASE 1.2.3.4/032      | DstHost.prefixlen= 32 rule='action=accept dst4=1.2.3.4/032'       | ip_network=OK(1.2.3.4/32)         | nft_c=0 loaded=['ip daddr 1.2.3.0/26 accept']
CASE 192.168.1.0/024  | DstHost.prefixlen= 24 rule='action=accept dst4=192.168.1.0/024'   | ip_network=OK(192.168.1.0/24)     | nft_c=0 loaded=['ip daddr 192.168.0.0/20 accept']
CASE 10.0.0.0/010     | DstHost.prefixlen= 10 rule='action=accept dst4=10.0.0.0/010'      | ip_network=OK(10.0.0.0/10)        | nft_c=0 loaded=['ip daddr 10.0.0.0/8 accept']
CASE 10.0.0.0/08      | DstHost.prefixlen=  8 rule='action=accept dst4=10.0.0.0/08'       | ip_network=OK(10.0.0.0/8)         | nft_c=1 loaded=[]
    nft_err: ['/dev/stdin:6:26-31: Error: syntax error, unexpected accept, expecting comma']
CASE 2001:db8::1/064  | DstHost.prefixlen= 64 rule='action=accept dst6=2001:db8::1/064'   | ip_network=OK(2001:db8::/64)      | nft_c=0 loaded=['ip6 daddr 2001:db8::/52 accept']
CASE 2001:db8::1/0128 | DstHost.prefixlen=128 rule='action=accept dst6=2001:db8::1/0128'  | ip_network=OK(2001:db8::1/128)    | nft_c=1 loaded=[]
    nft_err: ['/dev/stdin:6:32-37: Error: syntax error, unexpected accept, expecting comma']
CASE 1.2.3.4/32       | DstHost.prefixlen= 32 rule='action=accept dst4=1.2.3.4/32'        | ip_network=OK(1.2.3.4/32)         | nft_c=0 loaded=['ip daddr 1.2.3.4 accept']
DESYNC_DROP 1.2.3.4/032: is_blocked(1.2.3.4)=True is_blocked(1.2.3.5)=False | nft_loaded=['ip daddr 1.2.3.0/26 reject with icmp admin-prohibited']
```
(`r43` output is identical.)

### Lead 2 — `Q44-G-0044-01` (`work/h02_q44_g_0044_01.log`)
```text
================ TREE: r44 ================
Shipped 90-default.policy lines:
  qubes.Notifications     *           @anyvm          @default    allow target=dom0
  qubes.UpdatesProxy      *   @tag:whonix-updatevm    @default    allow target=sys-whonix
  qubes.UpdatesProxy      *   @tag:whonix-updatevm    @anyvm      deny
  qubes.UpdatesProxy      *   @type:TemplateVM        @default    allow target=sys-net
  qubes.UpdatesProxy      *   @anyvm                  @anyvm      deny
  work         qubes.Notifications  tgt=no-such-qube-xyz                           -> normalized=@default       -> ALLOW(target=dom0, notify=False)
  work         qubes.Notifications  tgt=uuid:99999999-9999-9999-9999-999999999999  -> normalized=@default       -> ALLOW(target=dom0, notify=False)
  work         qubes.Notifications  tgt=vault                                      -> normalized=vault          -> DENY(notify=True, msg=no matching rule found)
  work         qubes.Notifications  tgt=uuid:22222222-2222-2222-2222-222222222222  -> normalized=uuid:22222222-2222-2222-2222-222222222222 -> DENY(notify=True, msg=no matching rule found)
  work         qubes.Notifications  tgt=disp-preload                               -> normalized=disp-preload   -> DENY(notify=True, msg=no matching rule found)
  anon-whonix  qubes.Notifications  tgt=no-such-qube-xyz                           -> normalized=@default       -> ALLOW(target=dom0, notify=False)
  anon-whonix  qubes.Notifications  tgt=vault                                      -> normalized=vault          -> DENY(notify=True, msg=no matching rule found)
  fedora-44    qubes.UpdatesProxy   tgt=no-such-qube-xyz                           -> normalized=@default       -> ALLOW(target=sys-net, notify=False)
  fedora-44    qubes.UpdatesProxy   tgt=vault                                      -> normalized=vault          -> DENY(notify=True, msg=denied by policy __main__[in-memory]:5)
```
(`r43` output is identical.)

### Lead 3 — `Q44-G-0045-01` (`work/h03_q44_g_0045_01.log`)
```text
================ TREE: r44 ================
TEST1 Request.source='uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee' relayvm='relay-vm' requested_source='uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'
TEST1 AllowResolution.execute -> 'user=DEFAULT\nresult=allow\ntarget=vault\ntarget_uuid=uuid:22222222-2222-2222-2222-222222222222\nautostart=True\nrequested_target=vault\npolicy_source=uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'
TEST2 LOOPBACK BYPASS (source='uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee' target='remote-vm'): ALLOWED -> 'user=DEFAULT\nresult=allow\ntarget=relay-vm\ntarget_uuid=uuid:11111111-1111-1111-1111-111111111111\nautostart=True\nrequested_target=remote-vm\nservice=qubesair.SSHProxy+remote-vm+qubes.Echo+\npolicy_source=uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'
TEST2 CONTROL (canonical name): BLOCKED as expected -> loopback qrexec connection not supported
TEST3 ASK source='uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee' in_icons=False targets=['relay-vm', 'vault']
TEST4 split-gpg2('remote-vm'): auto_accept='no' allow_keygen='no'
TEST4 split-gpg2('uuid:aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'): auto_accept='yes' allow_keygen='yes'
```
(`r43` parser tests 1–3 are identical.)

### Lead 4 — `Q44-G-0046-03` (`work/h04_q44_g_0046_03.log`)
```text
================ TREE: r44 ================
SUB1a (@dispvm:default-dvm deny): in_targets=True -> handle_user_response -> AllowResolution(target='@dispvm:default-dvm')
SUB1b (@adminvm deny vs * ask): dom0_in_targets=True -> handle_user_response -> AllowResolution(target='dom0')
SUB1c (dom0 deny vs @adminvm ask): dom0_in_targets=True -> handle_user_response -> AllowResolution(target='dom0')
SUB2 (deleted @dispvm): RAISED KeyError: 'deleted-dvm'
SUB3a (user=nobody autostart=no loss): vault_in_targets=True -> AllowResolution(target='vault', user=None, autostart=True)
SUB3b (target=sandbox redirect loss): vault_in_targets=True -> AllowResolution(target='vault')
```
(`r43` output is identical.)

### Lead 5 — `Q44-G-0108-06` + `Q44-G-0110-01` (`work/h05_q44_g_0108_06_0110_01.log`)
```text
================ TREE: r44 ================
AFTER SET: work.audiovm=sys-audio work.guivm=sys-gui work.tags=['audiovm-sys-audio', 'guivm-sys-gui'] cache.guivm='sys-gui' cache.tags=['audiovm-sys-audio', 'guivm-sys-gui']
AFTER RESET (delattr): default_audiovm=dom0 default_guivm=dom0 work.audiovm=dom0 work.guivm=dom0
  STALE TAGS on work: ['audiovm-sys-audio', 'guivm-sys-gui'] (audiovm-sys-audio=True, guivm-sys-gui=True, audiovm-dom0=False, guivm-dom0=False)
  STALE SystemInfoCache for work: guivm='sys-gui' tags=['audiovm-sys-audio', 'guivm-sys-gui']
```
(`r43` output is identical.)

### Lead 6 — `Q44-G-0109-01` + `Q44-G-0109-02` (`work/h06_q44_g_0109_01_02.log`)
```text
================ TREE: r44 ================
  dev_self=BlockDevice port='sda'
SUB1a (self-cycle sda->sda): RAISED RecursionError: maximum recursion depth exceeded
SUB1b (mutual-cycle sda<->sdb): RAISED RecursionError: maximum recursion depth exceeded
SUB2 (50-byte parent -> 73-byte QDB path): RAISED qubesdb.Error: Error(0, 'Success')
REAL libqubesdb.so qdb_list(len=72 >= QDB_MAX_PATH=64): with_errno_0 -> ret=None errno=0 (qdbpy_list raises qubesdb.Error!); with_errno_ENOENT(2) -> ret=None errno=2 (qdbpy_list returns []/None?)
```
(`r43` output is identical.)

### Lead 7 — `Q44-G-0131-03` (`work/h07_q44_g_0131_03.log`)
```text
================ TREE: r44 ================
has_apply_deferred_template=True has_domain_loaded=True
[ALPHA_LATER_CRASH] saved XML with dvm.template='a-tpl-2' dvm.active_template='a-tpl-1' disp='sys-firewall'
[ALPHA_LATER_CRASH] Qubes.load() CRASHED: AttributeError: 'NoneType' object has no attribute 'init_volume'
    File "<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/app.py", line 1499, in load
    File "<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/vm/appvm.py", line 183, in on_domain_loaded
    File "<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/vm/appvm.py", line 108, in domain_loaded
    File "<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/vm/appvm.py", line 99, in apply_deferred_template
    File "<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/vm/appvm.py", line 58, in template_changed_update_storage_tree
    File "<lanes>/qubeswave/trees/r44/qubes-core-admin/qubes/vm/appvm.py", line 43, in template_changed_update_storage
    AttributeError: 'NoneType' object has no attribute 'init_volume'
[ALPHA_EARLIER_CONTROL] saved XML with dvm.template='a-tpl-2' dvm.active_template='a-tpl-1' disp='aaa-firewall'
[ALPHA_EARLIER_CONTROL] Qubes.load() SUCCEEDED! dvm.active_template='a-tpl-2' disp.storage_loaded=True

================ TREE: r43 ================
has_apply_deferred_template=False has_domain_loaded=False
r43 does NOT have deferred template logic in qubes/vm/appvm.py (NOT AFFECTED)
```

### Lead 8 — `Q44-G-0061-02` (`work/h08_q44_g_0061_02.log`)
```text
COMPILE (gcc -Wall -Wextra -fsanitize=address,undefined) rc=0
Testing real unmodified python/qubesdb.c + client/qdb-client.c (QDB_MAX_PATH=64)
usb_overlong=/qubes-usb-devices/1-123456789012345678901234567890123456/connected-to (len=70)
READ [stale_0] len=70 preset_errno=0 -> RAISED Error: Error(0, 'Error')
LIST [stale_0] len=70 preset_errno=0 -> RAISED Error: Error(0, 'Error')
READ [stale_ENOENT] len=70 preset_errno=2 -> RETURNED None (no exception!)
LIST [stale_ENOENT] len=70 preset_errno=2 -> RETURNED None
READ [stale_EPIPE] len=70 preset_errno=32 -> RAISED DisconnectedError: DisconnectedError('QubesDB disconnected')
LIST [stale_EPIPE] len=70 preset_errno=32 -> RAISED DisconnectedError: DisconnectedError('QubesDB disconnected')
READ [stale_EINTR] len=70 preset_errno=4 -> RAISED InterruptedError: InterruptedError(4, 'Interrupted system call')
LIST [stale_EINTR] len=70 preset_errno=4 -> RAISED InterruptedError: InterruptedError(4, 'Interrupted system call')
READ [stale_EACCES] len=70 preset_errno=13 -> RAISED Error: Error(13, 'Permission denied')
LIST [stale_EACCES] len=70 preset_errno=13 -> RAISED Error: Error(13, 'Permission denied')
```

### Lead 9 — `Q44-G-0107-01` (`work/h09_q44_g_0107_01.log`)
```text
================ TREE: r44 ================
AFTER qubes.FeaturesRequest: stored=['supported-rpc.evil/slash', 'supported-rpc.evil:colon', 'supported-rpc.evil@at', 'supported-rpc.qubes.Normal']
admin.vm.feature.List returned: ['supported-rpc.qubes.Normal', 'supported-rpc.evil/slash', 'supported-rpc.evil:colon', 'supported-rpc.evil@at']
  admin.vm.feature.Get +supported-rpc.qubes.Normal -> OK('1')
  admin.vm.feature.Remove +supported-rpc.qubes.Normal -> OK(None)
  admin.vm.feature.Get +supported-rpc.evil/slash -> RAISED ProtocolError: Argument contains characters outside safe set: abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-+_.
  admin.vm.feature.Remove +supported-rpc.evil/slash -> RAISED ProtocolError: Argument contains characters outside safe set: abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-+_.
PERSISTED in qubes.xml after reload: ['supported-rpc.evil/slash', 'supported-rpc.evil:colon', 'supported-rpc.evil@at']

================ TREE: r43 ================
AFTER qubes.FeaturesRequest: stored=['supported-rpc.evil/slash', 'supported-rpc.evil:colon', 'supported-rpc.evil@at', 'supported-rpc.qubes.Normal']
  admin.vm.feature.Get +supported-rpc.evil/slash -> OK('1')
  admin.vm.feature.Remove +supported-rpc.evil/slash -> OK(None)
PERSISTED in qubes.xml after reload: []
```

### Lead 10 — `Q44-G-0111-01` (`work/h10_q44_g_0111_01.log`)
```text
================ TREE: r44 ================
SUPPORTED_ASSIGNMENT_MODES=frozenset({<AssignmentMode.REQUIRED: 'required'>})
CASE1_HVM_EMPTY_XL_PCILIST: rpc_called=False detachDevice_called=False
CASE2_GUEST_VETO: RAISED CalledProcessError(rc=1), detachDevice_called=False
CASE3_GUEST_HANG: HUNG PAST 0.25s (no timeout in pci.py:516), detachDevice_called=False
QubesVM.run_service_for_stdio: uses_PIPE=True has_timeout_param=False
```
(`r43` output is identical except `SUPPORTED_ASSIGNMENT_MODES=N/A`.)

### Lead 11 — `Q44-G-0022-02` (`work/h11_q44_g_0022_02.log`)
```text
================ TREE: r44 ================
BASELINE: mapped_attacker=True mapped_victim=True loop_exc=[]
TEST_A_60_CHANGEPROP_ON_DEAD_WIN: add_reader_WindowErrors=58 (remaining stranded in libxcb queue!)
TEST_A_VICTIM_AFTER_BURST: victim_disconnected=True total_WindowErrors=59 sample=['WindowError: ', 'WindowError: ', 'WindowError: ']
TEST_A_STRANDED_ERRORS_STILL_IN_LIBXCB_QUEUE_AFTER_VICTIM_DEATH: 1
TEST_B_PURE_SOCKET_RACE (up to 30 attempts): race_hits=0 vic2_disconnected=False excs=[]

================ TREE: r43 ================
BASELINE: mapped_attacker=True mapped_victim=True loop_exc=[]
TEST_A_60_CHANGEPROP_ON_DEAD_WIN: add_reader_WindowErrors=59 (remaining stranded in libxcb queue!)
TEST_A_VICTIM_AFTER_BURST: victim_disconnected=True total_WindowErrors=60 sample=['WindowError: ', 'WindowError: ', 'WindowError: ']
TEST_A_STRANDED_ERRORS_STILL_IN_LIBXCB_QUEUE_AFTER_VICTIM_DEATH: 0
TEST_B_PURE_SOCKET_RACE (up to 30 attempts): race_hits=0 vic2_disconnected=False excs=[]
```

### Lead 12 — `Q44-G-0020-02` + `Q44-G-0008-02` (`work/h12_q44_g_0020_02_0008_02.log`)
```text
================ TREE: r44 ================
MIC_NETVM_DETACH: BLOCKED with QubesVMError(QubesVMError('Failed to detach audio input from sys-audio to work: pulseaudio agent not running')) qdb_writes=[]
MIC_NETVM_ATTACH: BLOCKED with QubesVMError(QubesVMError('Failed to attach audio input from sys-audio to work: pulseaudio agent not running')) qdb_writes=[]
MIC_AUDIOVM_HANG: HUNG PAST 0.25s (unguarded run_service_for_stdio in mic.py)
XSIDE_C [r44]: {'lock_open': [(747, 'g->inter_appviewer_lock_fd = open("/run/qubes/appviewer.lock",')], 'run_clipboard_rpc_line': 1184, 'waitpid_lines': [1252]}
```
(`r43` output is identical at `xside.c` lines `747`, `1103`, `1171`.)
