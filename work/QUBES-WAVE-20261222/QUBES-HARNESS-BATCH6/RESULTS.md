# QUBES-HARNESS-BATCH6 Verification Results

Host: `<lab-host>` (`Linux 6.8.0-155-generic x86_64`, `gcc 13.3.0`, `Python 3.12.3`, `nftables v1.0.9`, `conntrack v1.4.8`, `iproute2-6.1.0`, `strace 6.8`).
Pinned source trees verified (all confirmed `git status --porcelain` clean before and after):
- `r44`: `qubes-desktop-linux-common@992d022` (`mm_992d022c`), `qubes-core-admin@f4313e5` (`mm_f4313e56`), `qubes-core-agent-linux@8966e19` (`mm_8966e19c`), `qubes-core-qrexec@b36b251` (`mm_b36b2519`), `qubes-core-qubesdb`, `qubes-linux-utils`
- `r43`: `qubes-desktop-linux-common@3667bff` (`R4.3.0`), `qubes-core-admin@d092db8` (`v4.3.55`), `qubes-core-agent-linux@e1cf558` (`v4.3.48`), `qubes-core-qrexec@205db68` (`v4.3.15`), `qubes-core-qubesdb`, `qubes-linux-utils`

Note on verdict accounting: All 12/12 items were executed with deterministic, defensive, source-bound harnesses inside `work/` across both `r44` and `r43` and reproduced the claimed code behavior. Two items (`#6 Q43-D-0053-07`, `#7 Q43-D-0053-03`+`Q43-D-0054-02`) are pure duplicates of existing tracker advisories/patches (`ADV:89`, `ADV:11`, `s5b` patch `1/7`, unsubmitted upstream, unfixed in `r44` and `r43`). Five net-new `reproduced-harness` items also carry explicitly documented partial overlaps with earlier tracker records (`#3 Q43-D-0088-03` proves cross-qube `sys-firewall` crash and `nftables` injection on halted restored VMs over the `ADV:02` dead `feature-pre-set:net.fake-*` validator that `ADV:02` had dismissed as single-qube only; `#8 Q43-D-0063-01` proves permanent `xc.domain_setmaxmem > dom.mem_max` host RAM theft and guest-driven `MEM_OVERHEAD_FACTOR` phantom deficit beyond `qmemman-balance-guards`/`1006-withdraw`; `#9 Q43-D-0093-03` proves dropped `MS_NODEV|MS_NOEXEC|MS_NOSUID` on both `r44`/`r43` and `2^N-1` exponential mount multiplication on `r43` beyond `ADV:41`/`S6-01`; `#10` combines net-new `Q44-G-0159-02` with `Q44-G-0159-03`'s `ADV:07`/`#704` overlap plus net-new post-DNAT `dst4` and duplicate-`dsthost` gaps; `#12` combines `Q44-G-0150-03`'s `kdialog` Qt RichText HTML injection + `zenity` Pango markup overlap with `Q44-G-0156-01`'s net-new 128-byte `_IONBF` stage-split root cause and single-sender column-0 `dom0` log forgery beyond `exp-u36`).

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r44_affected` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0163-01` + `Q43-D-0099-01` | `reproduced-harness` | Yes (`qubesappmenusext/__init__.py:100,107,243-262`) | Yes (`qubesappmenusext/__init__.py:100,107,229-248`) | `source-bound-python-harness` + `source-bound-asan` (real `QubesAdminAPI`, `AppmenusExtension`, `qubesappmenus.main`, ASan `libqrexec/exec.c`) | `[r44] Path A (regular VM): qrexec_cmd='user:qvm-appmenus --remove --quiet -- oldvm;printf_HARNESS_SPLIT_MARKER' \| sh_stdout=['QVM_APPMENUS_RAN:--remove --quiet -- oldvm', 'SECOND_SHELL_CMD_EXECUTED:']`; `[r44] Path B libqrexec ASan (rel): find_rc=0 service_name='qubes.RemoveAppMenusFor' arg='../outside_test_subdir'`; `[r44] Path B qvm-appmenus --remove: outside_rel_deleted=True abs_outside_deleted=True`; `menu-update-pending-for='dom0': raised=AttributeError("'AdminVM' object has no attribute 'guivm'")` (`work/test_01_menu_remove_pending.log`) | Caller with `admin.vm.feature.Set` (scoped GuiVM/MgmtVM lacking `qubes.VMShell`/`admin.vm.Console`, or `@tag:backup-restore-mgmt` under default `85-admin-backup-restore.policy`) gets dom0-initiated shell execution inside any regular target VM on next boot (Path A) or arbitrary directory `shutil.rmtree` inside a GuiVM/VM advertising `supported-rpc.qubes.RemoveAppMenusFor` (Path B), or persistently aborts VM startup via `menu-update-pending-for=dom0`. | End-to-end boot of a restored/managed AppVM and GuiVM on live Qubes OS confirming `qrexec-client` dispatch on `domain-start`. |
| 2 | `Q43-D-0088-01` | `reproduced-harness` | Yes (`net.py:403-405`, `dispvm.py`) | Yes (`net.py:407-409`, `dispvm.py`) | `source-bound-python-harness` (real `Qubes`, `NetVMMixin`, `DispVM`) | `Control (qrexec_running=True, netvm->None): pre_deferred='sys-firewall' detach_calls=1 post_deferred=None`; `Bypass 1 (qrexec_running=False, netvm->None): vm.netvm=None pre_deferred='sys-firewall' detach_calls=0 post_deferred='sys-firewall'`; `Bypass 2 (qrexec_running=False, netvm->sys-whonix): vm.netvm='sys-whonix' detach_calls=0 attach_calls=0 post_deferred='sys-firewall'` (`work/test_02_netvm_unpause_bypass.log`) | Default Qubes OS isolation break across pause/unpause: a compromised guest that stops `qrexec-agent` (removing `/var/run/qubes/qrexec.<vm>`) causes `is_fully_usable()` to return `False` on `domain-unpaused`, permanently skipping `apply_deferred_netvm()` / `detach_network()` so its live Xen `vif` remains connected to its old NetVM while `qvm-prefs` reports `netvm=None` or `sys-whonix`. | Live Xen/libvirt `qvm-pause` -> `qvm-prefs netvm ""` -> `qvm-unpause` test with guest `qubes-qrexec-agent` stopped to confirm `virsh domiflist` and continuing packet forwarding. |
| 3 | `Q43-D-0088-03` | `reproduced-harness` (partial overlap: dead `feature-pre-set:net.fake-*` root cause in `ADV:02`; **net-new** cross-qube `sys-firewall` crash & `nftables` rule injection on halted VMs, refuting `ADV:02`'s single-qube assumption) | Yes (`net.py:686-711`, `firewall.py:475-499`) | Yes (`net.py:690-715`, `firewall.py:475-499`) | `source-bound-python-harness` + `source-bound-shell-harness` (real `QubesAdminAPI`, `NetVMMixin`, `NftablesWorker`, kernel `nft` in `unshare -Urn`) | `Handler metadata: events=('feature-pre-set:net.fake-ip',) sig=(self, event, name, newvalue, oldvalue=None)`; `/connected-ips after crash token on halted VM: b'10.137.0.4 not-an-ipv4-addr'`; `update_connected_ips(crash token): raised=RuleApplyError`; `update_connected_ips(structural token): nft_rc=0 active_rules=[..., 'iifname != "vif*" ip saddr { 10.137.0.4, 192.0.2.1 } accept', 'oifname != "vif*" ip daddr { 10.137.0.4, 192.0.2.1 } accept']` (`work/test_03_net_fake_validators_and_nft.log`) | Even while a restored or managed qube stays **halted**, setting `net.fake-ip` (allowed by default `85-admin-backup-restore.policy` during `--paranoid-mode` restore) injects unvalidated ASCII into `sys-firewall` `/connected-ips`, crashing `qubes-firewall` globally or injecting `nftables` statements (`192.0.2.1}accept;#`) that neutralize QSB-056 `prerouting`/`postrouting` `drop` rules for every qube behind `sys-firewall`. | Live `--paranoid-mode` restore of a halted qube with crafted `net.fake-ip` on Qubes OS confirming `sys-firewall` `qubes-firewall` service crash / ruleset alteration. |
| 4 | `Q43-D-0088-04` | `reproduced-harness` | Yes (`net.py:550`) | Yes (`net.py:554`) | `source-bound-python-harness` + `source-bound-shell-harness` (real `NetVMMixin`, `NftablesWorker`, kernel `nft` in `unshare -Urn`) | `vm1.ip=10.137.0.3 vm1.visible_ip=198.51.100.42 peer.ip=10.137.0.4`; `QubesDB /connected-ips='198.51.100.42 10.137.0.4' (contains_real_vm1_ip=False, contains_fake_ip=True)`; `QSB-056 check: real_vm1_ip_protected=False external_ip_198_51_100_42_blackholed_for_all_peers=True` (`work/test_04_reload_connected_ips_visible_ip.log`) | `reload_connected_ips()` publishes `vm.visible_ip` (`net.fake-ip`) instead of `vm.ip` to `sys-firewall` `/connected-ips`, even though `vif-qubes-nat.sh` NATs `vm` traffic back to `vm.ip` before root-netns `qubes-firewall`: (1) omits `vm.ip` from `qubes-firewall` QSB-056 `prerouting`/`postrouting` leak-drop sets, and (2) blackholes any valid external IPv4 placed in `net.fake-ip` (e.g., DNS/VPN/gateway IP on a halted restored VM) for all peer qubes behind `sys-firewall`. | Live `sys-firewall` forwarding check showing cross-qube blackholing of an upstream IP set as `net.fake-ip` on a halted peer qube. |
| 5 | `Q43-D-0054-01` | `reproduced-harness` | Yes (`api/admin.py:1542`, `ext/admin.py:30`, `libvirt/xen.xml`) | Yes (`api/admin.py:1176`, `ext/admin.py:30`, `libvirt/xen.xml`) | `source-bound-python-harness` (real `85-admin-backup-restore.policy`, `QubesAdminAPI`, `AdminExtension`, Jinja2 `libvirt/xen.xml`) | `85-admin-backup-restore.policy allow_all_7=True`; `QubesAdminAPI+AdminExtension stored_all_7=True prohibited_blocked=True`; `Stored gui-secure-paste-sequence='Return' gui-override-redirect='allow'`; `Rendered HVM libvirt emulator cmdline: cmdline="-qubes-audio:audiovm_xid=0 -qubes-audio:audiovm_xid=0 -sandbox off"` (`work/test_05_paranoid_feature_set.log`) | Untrusted backup restored with `qvm-backup-restore --paranoid-mode` (default `85-admin-backup-restore.policy` allows `admin.vm.feature.Set *`) can set `gui-secure-paste-sequence` (e.g., `Return`/`BackSpace` to silently siphon the global Qubes clipboard when the user types in the restored qube), `gui-override-redirect=allow`, `gui-allow-fullscreen=1`, `rpc-clipboard=1`, and HVM stubdom `qemu-extra-args` (`-qubes-audio:audiovm_xid=0`). | Live `--paranoid-mode` restore and startup of a restored qube verifying `guid-conf.<xid>` paste-key binding and HVM stubdom `dm_args`. |
| 6 | `Q43-D-0053-07` | `duplicate` (harness-confirmed; `ADV:89-LOW-OPTIN-limited-gui-domain-sees-names-and-activity-of-other-qubes.md`, unsubmitted upstream, unfixed in `r44` and `r43`) | Yes (`api/admin.py:1082`; sibling `admin.vm.Stats` filtered in `r44`) | Yes (`api/admin.py:816`; neither `pool_volume_list` nor `vm.Stats` filtered in `r43`) | `source-bound-python-harness` (real `QubesAdminAPI` + `AdminExtension` + `qrexec.policy.parser`) | `admin.vm.List visible VMs to sys-gui-ro: ['managed-work', 'sys-gui-ro'] (secret_vault_hidden=True)`; `admin.pool.volume.List leaked secret-vault volumes: ['appvms/secret-vault/root', 'appvms/secret-vault/private', 'appvms/secret-vault/volatile']`; `has_pool_volume_list_filter=False` (`work/test_06_pool_volume_list_scope.log`) | Opt-in GUI domain configured with `admin-global-permissions: ro` (`admin-global-ro`) calls `admin.pool.volume.List` and learns the names and volume layout of all out-of-scope qubes (e.g. `secret-vault`) hidden by `admin.vm.List`. | Already live-verified on Qubes OS 4.3.2 in `ADV:89`. |
| 7 | `Q43-D-0053-03` + `Q43-D-0054-02` | `duplicate` (harness-confirmed; `0053-03` in `ADV:11-LOW-dom0-qubesd-startup-and-save-failures.md` [plus minor `kernel=".."` note]; `0054-02` in `s5b` `[PATCH 1/7]` / `exp-u36:114`, unsubmitted upstream, unfixed in `r44`/`r43`) | Yes (`api/admin.py:370,1560`, `ext/vm_config.py`, `ext/custom_persist.py`) | Yes (`api/admin.py:309,1192`, `ext/vm_config.py`, `ext/custom_persist.py`) | `source-bound-python-harness` (real `QubesAdminAPI`, `VMConfig`, `CustomPersist`, `lxml.etree` `app.save()`) | `Q43-D-0053-03: property.Set(0x0b) raised='ValueError: All strings must be XML compatible...' kernelopts_in_mem_has_0x0b=True`; `subsequent unrelated tag.Set save_failed=True kernel_dotdot_accepted=True`; `Q43-D-0054-02: retained_in_mem=4/4 persisted_to_qubes_xml=['custom-persist.bad', 'vm-config.-opt', 'vm-config..', 'vm-config.kkk...']`; `on_domain_qdb_create vm_config_written=['/vm-config/-opt', '/vm-config/.'] custom_persist_startup_err="QubesValueError..."` (`work/test_07_property_ctrl_and_feature_mem.log`) | Caller with `admin.vm.property.Set` or `admin.vm.feature.Set` (including paranoid backup restore) wedges all subsequent `qubes.xml` saves in `qubesd` with `\x0b`/`\x0c`, or persists rejected `vm-config.*` / `custom-persist.*` features on the next save so `/vm-config/-opt` / `/vm-config/.` bypass validation and invalid `custom-persist.*` / `>52`-byte `vm-config.*` break VM startup. | `vm-config` startup failure already live-verified in `exp-u36`; `\x0b` and `s5b` verified in `qubes-core-admin` pytest suites. |
| 8 | `Q43-D-0063-01` | `reproduced-harness` (partial overlap: downward shrink/transient overshoot noted in tracker `qmemman-balance-guards` & `1006-withdraw`; **net-new** permanent `xc.domain_setmaxmem > dom.mem_max` host RAM theft & single-guest `MEM_OVERHEAD_FACTOR` phantom deficit) | Yes (`qmemman/systemstate.py:142,239,591`) | Yes (`qmemman/systemstate.py:88,178,517`) | `source-bound-python-harness` (real `SystemState`, `algo`, `DomainState`) | `Upward maxmem bypass: dom2 configured mem_max=1024000 KiB (1000 MiB) -> xc.domain_setmaxmem(2, 2534595) (2475.2 MiB, overshoot_above_maxmem=1475.2 MiB, xs_static_max=2533571)`; `Downward shrink & MEM_OVERHEAD_FACTOR: phantom_free_xen_mem=20.16 MiB (<25 MiB) \| dom0 mem_actual_before=1536000 KiB -> fallback domain_set_target_mem(0, 1505121) KiB (shrunk_below_actual=True)` (`work/test_08_qmemman_setmaxmem.log`) | When `do_balance()` times out after 5 sleeps (`0.5s`) and free Xen memory rises during the 5th sleep (deterministically with a colluding donor qube), `qmemmand` calls `xc.domain_setmaxmem()` (and writes XenStore `static-max` when `use_hotplug=True`) far above `dom.mem_max`, enabling permanent `maxmem` bypass via `XENMEM_populate_physmap`; conversely, when `free_xen_mem < 50 MiB` (triggerable by a single 4000 MiB AppVM exploiting `MEM_OVERHEAD_FACTOR`), fallback shrinks acceptors including `dom0` below `mem_actual`. | Bare-metal KSM-free Qubes Xen 4.19 run confirming PVH/HVM guest `XENMEM_populate_physmap` retention above configured `maxmem` after `xc.domain_setmaxmem` overshoot. |
| 9 | `Q43-D-0093-03` | `reproduced-harness` (partial overlap: `chroot(".")` underneath bind mount covered on `main` in `ADV:41`/`S6-01`; **net-new** dropped `MS_NODEV\|MS_NOEXEC\|MS_NOSUID` on both `r44`/`r43` & `2^N-1` exponential mount multiplication on `r43`) | Partial: Yes for dropped `MS_NODEV\|MS_NOEXEC\|MS_NOSUID` & `chroot(".")` underneath bind mount (`nonroot_dir_fds=2`); No for exponential stacking (`flock` keeps `[1, 1, 1, 1]`) | Yes (all 3 defects, including `[1, 3, 7, 15]` `2^N-1` exponential mount multiplication + `umount2` race failure `exit(1)`) | `source-bound-asan` (real `qfile-unpacker.c` + `unpack.c` compiled with `-Wall -Wextra -fsanitize=address,undefined` in `unshare -m`) | `Single call: underlying_mnt_id=531 bind_mnt_id=532 bind_opts=['rw', 'relatime'] (noexec=False, nosuid=False, nodev=False)`; `Child inside chroot: ... root_mnt_id=531 cwd_mnt_id=531 vfs_noexec=0 vfs_nosuid=0 vfs_nodev=0`; `[r43] 4 overlapping transfers on MS_SHARED parent: mount_counts_after_1..4=[1, 3, 7, 15] exit_codes=[1, 1, 1, 0]` vs `[r44] mount_counts_after_1..4=[1, 1, 1, 1]` (`work/test_09_qfile_unpacker.log`) | Every `qubes.Filecopy` call on R4.3 and R4.4 silently drops `MS_NODEV\|MS_NOEXEC\|MS_NOSUID` (missing `MS_REMOUNT`) and chroots onto the underlying filesystem (`mnt_id=531`) underneath the bind mount (`mnt_id=532`); on R4.3, `N` overlapping transfers to an `MS_SHARED` `/home` multiply mounts as `2^N - 1` (`N=17` exceeds Linux `fs.mount-max=100,000`, DoSing target VM mounts) and fail `umount2`. | Verify `findmnt -o PROPAGATION /home` (`shared`) inside stock Qubes 4.3 AppVM with 5 overlapping `qvm-copy` sessions. |
| 10 | `Q44-G-0159-02` + `Q44-G-0159-03` | `reproduced-harness` (`0159-02` **net-new**; `0159-03` overlaps `ADV:07`/`#11321`/`#704` + **net-new** residual post-DNAT `dst4` and duplicate-`dsthost` `ret_dns` overwrite gaps) | Yes (`firewall.py:173,200-277,556-561`) | Yes (`0`-line diff in `firewall.py`) | `source-bound-python-harness` + `source-bound-shell-harness` + `source-bound-asan` (ASan `qubesdb.h` check + real `NftablesWorker` + kernel `nft` & `conntrack` in `unshare -n`) | `Q44-G-0159-02 (>=3072B RRset, 195 IPs): apply_rules_raised=RealSpecQubesDBError(0, 'Error') blocked_443_conntrack_survived=True`; `(path len off-by-one): len64=64_raised=RealSpecQubesDBError(0, 'Error') \| len65=65_raised=None`; `Q44-G-0159-03 kernel conntrack survivors: tcp_18080_in_2000_20000=True portless_icmp=True post_dnat_dst4_192_168_100_1=True`; `sctp_53_blocked_under_dns_only=False dup_dsthost_first_rr_ip_blocked=False (ret_dns={'rr.example.test': {'198.51.100.2/32'}})` (`work/test_10_firewall_dns_and_conntrack.log`) | For any qube with a `dsthost=` rule, an authoritative DNS RRset `>=3072` bytes (~175+ IPv4 IPs) or an exact 64-byte `/dns/<ip>/<host>` path throws uncaught `qubesdb.Error`, skipping `conntrack_drop` and crashing `qubes-firewall` in `sys-firewall`; separately, tightening firewall rules leaves active string-misordered TCP ports, portless ICMP, SCTP:53, duplicate-`dsthost` round-robin IPs, and post-DNAT `dst4` DNS flows open in kernel `nf_conntrack`. | Live `sys-firewall` test with a local DNS server returning 195 `A` records for a `dsthost=` rule to observe `qubes-firewall.service` exit and surviving TCP flow. |
| 11 | `Q44-G-0146-01` | `reproduced-harness` | Yes (`network/vif-qubes-nat.sh:78,91`) | Yes (`0`-line diff in `vif-qubes-nat.sh`) | `source-bound-shell-harness` + `source-bound-python-harness` (real `vif-qubes-nat.sh` in `unshare -nm` two-netns veth + raw `AF_PACKET` ARP probes with Qubes-template `rp_filter=0`) | `(stock_default, arp_ignore=0): gw_192.168.50.1=('192.168.50.1', 'fe:ff:ff:ff:ff:ff') nonexist_10.137.0.89=None hidden_netvm_ip_10.137.0.88=('10.137.0.88', 'fe:ff:ff:ff:ff:ff')`; `(undetectable_netvm_ips=1, arp_ignore=0): ... hidden_netvm_ip_10.137.0.88=('10.137.0.88', 'fe:ff:ff:ff:ff:ff')` (`work/test_11_vif_qubes_nat_arp.log`) | Compromised AppVM configured with `net.fake-ip` (used to hide internal Qubes `10.137.x.y` topology/VMID, even with `undetectable_netvm_ips=1`) sends ~256-65,536 raw ARP requests on `eth0` and immediately receives a kernel ARP Reply revealing its real hidden `$netvm_ip` (`10.137.0.x`), because `chain antispoof` allows unrestricted `arp daddr ip` and `$netns` runs with `arp_ignore=0` while hosting `$netvm_ip` on `$netns_netvm_if`. | Live Qubes `net.fake-ip` AppVM ARP scan confirming `10.137.0.<qid>` ARP reply from `sys-firewall`. |
| 12 | `Q44-G-0150-03` + `Q44-G-0156-01` | `reproduced-harness` (`0150-03` overlaps unsubmitted `zenity --no-markup` patch + **net-new** `kdialog --sorry` Qt RichText HTML injection; `0156-01` **net-new** 128B `_IONBF` stage-split root cause & single-sender col-0 `dom0` forgery beyond `exp-u36`) | Yes (both `gui-fatal.c:45-46` and `vm-log.c:134,167`) | Partial: `Q44-G-0150-03` Yes (`0`-line diff in `gui-fatal.c`); `Q44-G-0156-01` No (`vm-log.c` absent in `r43`) | `source-bound-asan` (real `gui-fatal.c` + `pack.c` and real `vm-log.c` + `qube-name.c` + `unicode.c` compiled with `-Wall -Wextra -fsanitize=address,undefined` + `strace`) | `Zenity path: ... argv[2]=<<--text>> argv[3]=<<... "<span foreground='red'>SPOOF</span> <a href='https://example.invalid'>link</a>" ...>> has_no_markup=0`; `KDialog fallback: ... file='/usr/bin/kdialog' argv[1]=<<--sorry>> ... tags=['span', 'a'] hrefs=['https://example.invalid']`; `strace write() calls on log fd for msg_len=200: count=2 calls=['write(3, ..., 128) = 128', 'write(3, ..., 93) = 93']`; `Single-sender (4x concurrent 'untrusted-vm' -> shared file://): total_lines=8000 ... col0_forged_as_dom0=586`; `Verbatim forged col-0 line sample: 'dom0 <6> <6>FORGED_EXACT_128_BOUNDARY'` (`work/test_12_gui_fatal_and_vm_log.log`) | `Q44-G-0150-03`: untrusted `qvm-copy` receiver injects single-quoted Pango markup (`zenity`) or Qt RichText HTML (`kdialog`) including clickable `<a href='...'>` links into the trusted sender qube's GUI error dialog. `Q44-G-0156-01` (R4.4 opt-in `qubes.Log` `file://` backend): `setbuf(f, NULL)` makes glibc flush `_IONBF` `fprintf` in 128-byte `write(2)` chunks, letting a **single** untrusted sender qube forge column-0 log entries attributed to `dom0` or `vault` (`586/8000` lines in 1 run). | Live GUI screenshot of `zenity`/`kdialog` rendered markup on `qvm-copy-to-vm.gnome`/`.kde` failure, and R4.4 live `qubes.Log` single-sender `col0_forged` run. |

---

## Verbatim Decisive Harness Outputs

### 1. `Q44-G-0163-01` + `Q43-D-0099-01` (`work/test_01_menu_remove_pending.log`)
```text
================ R44 VERIFICATION ================
[r44] ASan/UBSan libqrexec compile: rc=0 warning_lines=14
[r44] AdminAPI feature.Set: control_prohibited_blocked=True work_vm_feature='oldvm;printf_HARNESS_SPLIT_MARKER' guivm_feature='../outside_test_subdir'
[r44] Path A (regular VM): qrexec_cmd='user:qvm-appmenus --remove --quiet -- oldvm;printf_HARNESS_SPLIT_MARKER' | sh_stdout=['QVM_APPMENUS_RAN:--remove --quiet -- oldvm', 'SECOND_SHELL_CMD_EXECUTED:']
[r44] Path B libqrexec ASan (rel): find_rc=0 service_name='qubes.RemoveAppMenusFor' arg='../outside_test_subdir' resolved_exec_basename='qubes.RemoveAppMenusFor'
[r44] Path B libqrexec ASan (abs): find_rc=0 service_name='qubes.RemoveAppMenusFor' arg='<lanes>/QUBES-HARNESS-BATCH6/work/qapp_wdoq1bbz/abs_outside_dir' resolved_exec_basename='qubes.RemoveAppMenusFor'
[r44] Path B qvm-appmenus --remove: outside_rel_deleted=True abs_outside_deleted=True feature_cleared=True
[r44] menu-update-pending-for='dom0': raised=AttributeError("'AdminVM' object has no attribute 'guivm'") feature_still_present=True
================ R43 VERIFICATION ================
[r43] ASan/UBSan libqrexec compile: rc=0 warning_lines=14
[r43] AdminAPI feature.Set: control_prohibited_blocked=True work_vm_feature='oldvm;printf_HARNESS_SPLIT_MARKER' guivm_feature='../outside_test_subdir'
[r43] Path A (regular VM): qrexec_cmd='user:qvm-appmenus --remove --quiet -- oldvm;printf_HARNESS_SPLIT_MARKER' | sh_stdout=['QVM_APPMENUS_RAN:--remove --quiet -- oldvm', 'SECOND_SHELL_CMD_EXECUTED:']
[r43] Path B libqrexec ASan (rel): find_rc=0 service_name='qubes.RemoveAppMenusFor' arg='../outside_test_subdir' resolved_exec_basename='qubes.RemoveAppMenusFor'
[r43] Path B libqrexec ASan (abs): find_rc=0 service_name='qubes.RemoveAppMenusFor' arg='<lanes>/QUBES-HARNESS-BATCH6/work/qapp_tqmsqqim/abs_outside_dir' resolved_exec_basename='qubes.RemoveAppMenusFor'
[r43] Path B qvm-appmenus --remove: outside_rel_deleted=True abs_outside_deleted=True feature_cleared=True
[r43] menu-update-pending-for='dom0': raised=AttributeError("'AdminVM' object has no attribute 'guivm'") feature_still_present=True
```

### 2. `Q43-D-0088-01` (`work/test_02_netvm_unpause_bypass.log`)
```text
================ R44 VERIFICATION ================
[r44] Control (qrexec_running=True, netvm->None): pre_deferred='sys-firewall' detach_calls=1 post_deferred=None
[r44] Bypass 1 (qrexec_running=False, netvm->None): vm.netvm=None pre_deferred='sys-firewall' detach_calls=0 post_deferred='sys-firewall'
[r44] Bypass 2 (qrexec_running=False, netvm->sys-whonix): vm.netvm='sys-whonix' detach_calls=0 attach_calls=0 post_deferred='sys-firewall'
[r44] Preload DispVM (is_preload=True, qrexec_running=False): use_preload_calls=0
================ R43 VERIFICATION ================
[r43] Control (qrexec_running=True, netvm->None): pre_deferred='sys-firewall' detach_calls=1 post_deferred=None
[r43] Bypass 1 (qrexec_running=False, netvm->None): vm.netvm=None pre_deferred='sys-firewall' detach_calls=0 post_deferred='sys-firewall'
[r43] Bypass 2 (qrexec_running=False, netvm->sys-whonix): vm.netvm='sys-whonix' detach_calls=0 attach_calls=0 post_deferred='sys-firewall'
[r43] Preload DispVM (is_preload=True, qrexec_running=False): use_preload_calls=0
```

### 3. `Q43-D-0088-03` (`work/test_03_net_fake_validators_and_nft.log`)
```text
================ R44 VERIFICATION ================
[r44] Handler metadata: events=('feature-pre-set:net.fake-ip',) sig=(self, event, name, newvalue, oldvalue=None)
[r44] Stored unvalidated features on halted VM: fake-ip='not-an-ipv4-addr' fake-gw='also-invalid-gw' fake-nm='999'
[r44] /connected-ips after crash token on halted VM: b'10.137.0.4 not-an-ipv4-addr'
[r44] NftablesWorker.update_connected_ips(crash token): raised=RuleApplyError: nft failed: b'/dev/stdin:5:45-60: Error: Could not resolve hostname: Temporary failure in name resolution\n    iifname != "vif*" ip saddr {10.137.0.4, not-an-ipv4-addr} drop\n                                            ^^^^^^^^^^^^^^^^\n/dev/stdin:8:45-60: Error: Could not resolve hostname: Temporary failure in name resolution\n    oifname != "vif*" ip daddr {10.137.0.4, not-an-ipv4-addr} drop\n                                            ^^^^^^^^^^^^^^^^\n'
[r44] NftablesWorker.update_connected_ips(structural token): nft_rc=0 active_rules=['iifname != "vif*" accept', 'iifname != "vif*" ip saddr { 10.137.0.4, 192.0.2.1 } accept', 'oifname != "vif*" ip daddr { 10.137.0.4, 192.0.2.1 } accept']
================ R43 VERIFICATION ================
[r43] Handler metadata: events=('feature-pre-set:net.fake-ip',) sig=(self, event, name, newvalue, oldvalue=None)
[r43] Stored unvalidated features on halted VM: fake-ip='not-an-ipv4-addr' fake-gw='also-invalid-gw' fake-nm='999'
[r43] /connected-ips after crash token on halted VM: b'10.137.0.4 not-an-ipv4-addr'
[r43] NftablesWorker.update_connected_ips(crash token): raised=RuleApplyError: nft failed: b'/dev/stdin:5:45-60: Error: Could not resolve hostname: Temporary failure in name resolution\n    iifname != "vif*" ip saddr {10.137.0.4, not-an-ipv4-addr} drop\n                                            ^^^^^^^^^^^^^^^^\n/dev/stdin:8:45-60: Error: Could not resolve hostname: Temporary failure in name resolution\n    oifname != "vif*" ip daddr {10.137.0.4, not-an-ipv4-addr} drop\n                                            ^^^^^^^^^^^^^^^^\n'
[r43] NftablesWorker.update_connected_ips(structural token): nft_rc=0 active_rules=['iifname != "vif*" accept', 'iifname != "vif*" ip saddr { 10.137.0.4, 192.0.2.1 } accept', 'oifname != "vif*" ip daddr { 10.137.0.4, 192.0.2.1 } accept']
```

### 4. `Q43-D-0088-04` (`work/test_04_reload_connected_ips_visible_ip.log`)
```text
================ R44 VERIFICATION ================
[r44] vm1.ip=10.137.0.3 vm1.visible_ip=198.51.100.42 peer.ip=10.137.0.4
[r44] QubesDB /connected-ips='198.51.100.42 10.137.0.4' (contains_real_vm1_ip=False, contains_fake_ip=True)
[r44] QubesDB mapped-ip keys (keyed on real vm1.ip): ['/mapped-ip/10.137.0.3/visible-gateway', '/mapped-ip/10.137.0.3/visible-ip']
[r44] Live nft qubes-firewall rules: ['iifname != "vif*" accept', 'iifname != "vif*" ip saddr { 10.137.0.4, 198.51.100.42 } drop', 'oifname != "vif*" ip daddr { 10.137.0.4, 198.51.100.42 } drop']
[r44] QSB-056 check: real_vm1_ip_protected=False external_ip_198_51_100_42_blackholed_for_all_peers=True
================ R43 VERIFICATION ================
[r43] vm1.ip=10.137.0.3 vm1.visible_ip=198.51.100.42 peer.ip=10.137.0.4
[r43] QubesDB /connected-ips='198.51.100.42 10.137.0.4' (contains_real_vm1_ip=False, contains_fake_ip=True)
[r43] QubesDB mapped-ip keys (keyed on real vm1.ip): ['/mapped-ip/10.137.0.3/visible-gateway', '/mapped-ip/10.137.0.3/visible-ip']
[r43] Live nft qubes-firewall rules: ['iifname != "vif*" accept', 'iifname != "vif*" ip saddr { 10.137.0.4, 198.51.100.42 } drop', 'oifname != "vif*" ip daddr { 10.137.0.4, 198.51.100.42 } drop']
[r43] QSB-056 check: real_vm1_ip_protected=False external_ip_198_51_100_42_blackholed_for_all_peers=True
```

### 5. `Q43-D-0054-01` (`work/test_05_paranoid_feature_set.log`)
```text
================ R44 VERIFICATION ================
[r44] 85-admin-backup-restore.policy allow_all_7=True
[r44] QubesAdminAPI+AdminExtension stored_all_7=True prohibited_blocked=True
[r44] Stored gui-secure-paste-sequence='Return' gui-override-redirect='allow'
[r44] Rendered HVM libvirt emulator cmdline: cmdline="-qubes-audio:audiovm_xid=0 -qubes-audio:audiovm_xid=0 -sandbox off"
================ R43 VERIFICATION ================
[r43] 85-admin-backup-restore.policy allow_all_7=True
[r43] QubesAdminAPI+AdminExtension stored_all_7=True prohibited_blocked=True
[r43] Stored gui-secure-paste-sequence='Return' gui-override-redirect='allow'
[r43] Rendered HVM libvirt emulator cmdline: cmdline="-qubes-audio:audiovm_xid=0 -qubes-audio:audiovm_xid=0 -sandbox off"
```

### 6. `Q43-D-0053-07` [Duplicate of `ADV:89`, harness-confirmed] (`work/test_06_pool_volume_list_scope.log`)
```text
================ R44 VERIFICATION ================
[r44] admin.vm.List visible VMs to sys-gui-ro: ['managed-work', 'sys-gui-ro'] (secret_vault_hidden=True)
[r44] admin.pool.volume.List leaked secret-vault volumes: ['appvms/secret-vault/root', 'appvms/secret-vault/private', 'appvms/secret-vault/volatile'] (total_volumes_returned=12)
[r44] AdminExtension has_admin_vm_stats_filter=True has_pool_volume_list_filter=False
================ R43 VERIFICATION ================
[r43] admin.vm.List visible VMs to sys-gui-ro: ['managed-work', 'sys-gui-ro'] (secret_vault_hidden=True)
[r43] admin.pool.volume.List leaked secret-vault volumes: ['appvms/secret-vault/root', 'appvms/secret-vault/private', 'appvms/secret-vault/volatile'] (total_volumes_returned=12)
[r43] AdminExtension has_admin_vm_stats_filter=False has_pool_volume_list_filter=False
```

### 7. `Q43-D-0053-03` + `Q43-D-0054-02` [Duplicate of `ADV:11` & `s5b` patch `1/7`, harness-confirmed] (`work/test_07_property_ctrl_and_feature_mem.log`)
```text
================ R44 VERIFICATION ================
[r44] Q43-D-0053-03: property.Set(0x0b) raised='ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters' kernelopts_in_mem_has_0x0b=True
[r44] Q43-D-0053-03: subsequent unrelated tag.Set save_failed=True kernel_dotdot_accepted=True
[r44] Q43-D-0054-02: feature.Set rejections=[('vm-config.-opt', 'QubesValueError'), ('vm-config..', 'QubesValueError'), ('vm-config.kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk', 'QubesValueError'), ('custom-persist.bad', 'QubesValueError')]
[r44] Q43-D-0054-02: retained_in_mem=4/4 persisted_to_qubes_xml=['custom-persist.bad', 'vm-config.-opt', 'vm-config..', 'vm-config.kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk']
[r44] Q43-D-0054-02: on_domain_qdb_create vm_config_written=['/vm-config/-opt', '/vm-config/.'] vm_config_oversize_err=_QdbErr(0, 'Error') custom_persist_startup_err="QubesValueError: invalid value format: 'invalid:format:extra:cols:here'"
================ R43 VERIFICATION ================
[r43] Q43-D-0053-03: property.Set(0x0b) raised='ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters' kernelopts_in_mem_has_0x0b=True
[r43] Q43-D-0053-03: subsequent unrelated tag.Set save_failed=True kernel_dotdot_accepted=True
[r43] Q43-D-0054-02: feature.Set rejections=[('vm-config.-opt', 'QubesValueError'), ('vm-config..', 'QubesValueError'), ('vm-config.kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk', 'QubesValueError'), ('custom-persist.bad', 'QubesValueError')]
[r43] Q43-D-0054-02: retained_in_mem=4/4 persisted_to_qubes_xml=['custom-persist.bad', 'vm-config.-opt', 'vm-config..', 'vm-config.kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk']
[r43] Q43-D-0054-02: on_domain_qdb_create vm_config_written=['/vm-config/-opt', '/vm-config/.'] vm_config_oversize_err=_QdbErr(0, 'Error') custom_persist_startup_err="QubesValueError: invalid value format: 'invalid:format:extra:cols:here'"
```

### 8. `Q43-D-0063-01` (`work/test_08_qmemman_setmaxmem.log`)
```text
================ R44 VERIFICATION ================
[r44] Upward maxmem bypass: dom2 configured mem_max=1024000 KiB (1000 MiB) -> xc.domain_setmaxmem(2, 2534595) (2475.2 MiB, overshoot_above_maxmem=1475.2 MiB, xs_static_max=2533571)
[r44] Downward shrink & MEM_OVERHEAD_FACTOR: phantom_free_xen_mem=20.16 MiB (<25 MiB) | dom0 mem_actual_before=1536000 KiB -> fallback domain_set_target_mem(0, 1505121) KiB (shrunk_below_actual=True)
================ R43 VERIFICATION ================
[r43] Upward maxmem bypass: dom2 configured mem_max=1024000 KiB (1000 MiB) -> xc.domain_setmaxmem(2, 2534595) (2475.2 MiB, overshoot_above_maxmem=1475.2 MiB, xs_static_max=2533571)
[r43] Downward shrink & MEM_OVERHEAD_FACTOR: phantom_free_xen_mem=20.16 MiB (<25 MiB) | dom0 mem_actual_before=1536000 KiB -> fallback domain_set_target_mem(0, 1505121) KiB (shrunk_below_actual=True)
```

### 9. `Q43-D-0093-03` (`work/test_09_qfile_unpacker.log`)
```text
================ R44 VERIFICATION ================
[r44] ASan/UBSan qfile-unpacker compile: rc=0 warning_lines=0
[r44] Single call: underlying_mnt_id=531 bind_mnt_id=532 bind_opts=['rw', 'relatime'] (noexec=False, nosuid=False, nodev=False)
[r44] Child inside chroot: CHILD_READY pid=728664 uid=0 euid=0 root_mnt_id=531 cwd_mnt_id=531 vfs_noexec=0 vfs_nosuid=0 vfs_nodev=0 nonroot_dir_fds=2 | rc=0 stderr=''
[r44] 4 overlapping transfers on MS_SHARED parent: mount_counts_after_1..4=[1, 1, 1, 1] exit_codes=[0, 0, 0, 0] leftover_mounts_after_exit=0
================ R43 VERIFICATION ================
[r43] ASan/UBSan qfile-unpacker compile: rc=0 warning_lines=0
[r43] Single call: underlying_mnt_id=531 bind_mnt_id=532 bind_opts=['rw', 'relatime'] (noexec=False, nosuid=False, nodev=False)
[r43] Child inside chroot: CHILD_READY pid=728711 uid=0 euid=0 root_mnt_id=531 cwd_mnt_id=531 vfs_noexec=0 vfs_nosuid=0 vfs_nodev=0 nonroot_dir_fds=1 | rc=0 stderr=''
[r43] 4 overlapping transfers on MS_SHARED parent: mount_counts_after_1..4=[1, 3, 7, 15] exit_codes=[1, 1, 1, 0] leftover_mounts_after_exit=0
```

### 10. `Q44-G-0159-02` + `Q44-G-0159-03` (`work/test_10_firewall_dns_and_conntrack.log`)
```text
================ R44 VERIFICATION ================
[r44] C_QUOTED_LIMITS: QDB_MAX_PATH=64 (max_valid_strlen=63) QDB_MAX_DATA=3072 (max_valid_datalen=3071)
[r44] Q44-G-0159-02 (>=3072B RRset, 195 IPs): apply_rules_raised=RealSpecQubesDBError(0, 'Error') blocked_443_conntrack_survived=True
[r44] Q44-G-0159-02 (path len off-by-one): len64=64_raised=RealSpecQubesDBError(0, 'Error') | len65=65_raised=None
[r44] Q44-G-0159-03 kernel conntrack survivors: tcp_18080_in_2000_20000=True portless_icmp=True post_dnat_dst4_192_168_100_1=True
[r44] Q44-G-0159-03 logic checks: sctp_53_blocked_under_dns_only=False dup_dsthost_first_rr_ip_blocked=False (ret_dns={'rr.example.test': {'198.51.100.2/32'}})
================ R43 VERIFICATION ================
[r43] C_QUOTED_LIMITS: QDB_MAX_PATH=64 (max_valid_strlen=63) QDB_MAX_DATA=3072 (max_valid_datalen=3071)
[r43] Q44-G-0159-02 (>=3072B RRset, 195 IPs): apply_rules_raised=RealSpecQubesDBError(0, 'Error') blocked_443_conntrack_survived=True
[r43] Q44-G-0159-02 (path len off-by-one): len64=64_raised=RealSpecQubesDBError(0, 'Error') | len65=65_raised=None
[r43] Q44-G-0159-03 kernel conntrack survivors: tcp_18080_in_2000_20000=True portless_icmp=True post_dnat_dst4_192_168_100_1=True
[r43] Q44-G-0159-03 logic checks: sctp_53_blocked_under_dns_only=False dup_dsthost_first_rr_ip_blocked=False (ret_dns={'rr.example.test': {'198.51.100.2/32'}})
```

### 11. `Q44-G-0146-01` (`work/test_11_vif_qubes_nat_arp.log`)
```text
================ R44 VERIFICATION ================
[r44] (stock_default, arp_ignore=0): gw_192.168.50.1=('192.168.50.1', 'fe:ff:ff:ff:ff:ff') nonexist_10.137.0.89=None hidden_netvm_ip_10.137.0.88=('10.137.0.88', 'fe:ff:ff:ff:ff:ff')
[r44] (undetectable_netvm_ips=1, arp_ignore=0): gw_192.168.50.1=('192.168.50.1', 'fe:ff:ff:ff:ff:ff') nonexist_10.137.0.89=None hidden_netvm_ip_10.137.0.88=('10.137.0.88', 'fe:ff:ff:ff:ff:ff')
================ R43 VERIFICATION ================
[r43] (stock_default, arp_ignore=0): gw_192.168.50.1=('192.168.50.1', 'fe:ff:ff:ff:ff:ff') nonexist_10.137.0.89=None hidden_netvm_ip_10.137.0.88=('10.137.0.88', 'fe:ff:ff:ff:ff:ff')
[r43] (undetectable_netvm_ips=1, arp_ignore=0): gw_192.168.50.1=('192.168.50.1', 'fe:ff:ff:ff:ff:ff') nonexist_10.137.0.89=None hidden_netvm_ip_10.137.0.88=('10.137.0.88', 'fe:ff:ff:ff:ff:ff')
```

### 12. `Q44-G-0150-03` + `Q44-G-0156-01` (`work/test_12_gui_fatal_and_vm_log.log`)
```text
================ R44 GUI-FATAL VERIFICATION ================
[r44] Q44-G-0150-03 ASan/UBSan gui-fatal+pack compile: rc=0 warning_lines=0
[r44] Zenity path: EXEC_INTERCEPT file='/usr/bin/zenity' argv[0]=<<zenity>> argv[1]=<<--error>> argv[2]=<<--text>> argv[3]=<<bin_12_gui_fatal_r44: Fatal error: A file named "<span foreground='red'>SPOOF</span> <a href='https://example.invalid'>link</a>" already exists in QubesIncoming dir (error type: File exists)>> has_no_markup=0
[r44] KDialog fallback: EXEC_INTERCEPT file='/usr/bin/kdialog' argv[0]=<<kdialog>> argv[1]=<<--sorry>> argv[2]=<<bin_12_gui_fatal_r44: Fatal error: A file named "<span foreground='red'>SPOOF</span> <a href='https://example.invalid'>link</a>" already exists in QubesIncoming dir (error type: File exists)>> has_no_markup=0
[r44] Parsed XML/Pango/QtRichText elements in dialog_msg: tags=['span', 'a'] hrefs=['https://example.invalid']
================ R43 GUI-FATAL VERIFICATION ================
[r43] Q44-G-0150-03 ASan/UBSan gui-fatal+pack compile: rc=0 warning_lines=0
[r43] Zenity path: EXEC_INTERCEPT file='/usr/bin/zenity' argv[0]=<<zenity>> argv[1]=<<--error>> argv[2]=<<--text>> argv[3]=<<bin_12_gui_fatal_r43: Fatal error: A file named "<span foreground='red'>SPOOF</span> <a href='https://example.invalid'>link</a>" already exists in QubesIncoming dir (error type: File exists)>> has_no_markup=0
[r43] KDialog fallback: EXEC_INTERCEPT file='/usr/bin/kdialog' argv[0]=<<kdialog>> argv[1]=<<--sorry>> argv[2]=<<bin_12_gui_fatal_r43: Fatal error: A file named "<span foreground='red'>SPOOF</span> <a href='https://example.invalid'>link</a>" already exists in QubesIncoming dir (error type: File exists)>> has_no_markup=0
[r43] Parsed XML/Pango/QtRichText elements in dialog_msg: tags=['span', 'a'] hrefs=['https://example.invalid']
================ VM-LOG VERIFICATION (R44 vs R43) ================
[r43] Q44-G-0156-01 vm-log.c exists=False
[r44] Q44-G-0156-01 vm-log.c exists=True
[r44] Q44-G-0156-01 ASan/UBSan vm-log compile: rc=0 warning_lines=0
[r44] strace write() calls on log fd for msg_len=24: count=1 calls=['write(3, "untrusted-vm <6> <6>AAAAAAAAAAAA"..., 45) = 45']
[r44] strace write() calls on log fd for msg_len=200: count=2 calls=['write(3, "untrusted-vm <6> <6>AAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 93) = 93']
[r44] strace write() calls on log fd for msg_len=1000: count=8 calls=['write(3, "untrusted-vm <6> <6>AAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 128) = 128', 'write(3, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"..., 125) = 125']
[r44] Single-sender (4x concurrent 'untrusted-vm' -> shared file://): total_lines=8000 unprefixed_lines=586 midline_interleaved=556 col0_forged_as_dom0=586
[r44] Verbatim forged col-0 line sample: 'dom0 <6> <6>FORGED_EXACT_128_BOUNDARY'
```
