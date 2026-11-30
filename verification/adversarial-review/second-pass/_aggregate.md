# Aggregated hostile-review verdicts

## File status

- k1-fable-m: rows=2 complete=True bytes=11811
- k1-gemini: rows=2 complete=True bytes=14447
- k2-fable: rows=2 complete=True bytes=31218
- k2-gemini: rows=2 complete=True bytes=14911
- k3-fable: rows=3 complete=True bytes=32145
- k3-gemini: rows=3 complete=True bytes=22444
- k4-fable: rows=9 complete=True bytes=36502
- k4-gemini: rows=9 complete=True bytes=25985
- k5-fable-b: rows=2 complete=True bytes=8963
- k5-gemini: rows=4 complete=True bytes=18488
- k6-gemini: rows=18 complete=True bytes=41611
- k7-gemini: rows=14 complete=True bytes=33962
- k8-gemini: rows=11 complete=True bytes=26467

## Per-claim verdicts

| Claim | Lane | Verdict | Severity | Reason |
|---|---|---|---|---|
| DOM0-BOM-01 | k3-fable | MOVE-OUT-OF-QSB (to 02-outside-threat-model-worth-fixing) | LOW | Only a dom0 admin changing a template triggers it; a missing safe default, not an attack path; the net qube stays visible and editable. |
| DOM0-BOM-01 | k3-gemini | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fi | LOW | Adding @tag:anon-vm without updating netvm/default_dispvm on template change is a genuine silent UI footgun worth fixing as a safety rail, but every entry path  |
| DOM0-BOM-03 | k4-fable | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth- | Low | Styled text or a local image in one info pane; links do nothing; the UpdateVM already controls all text shown there |
| DOM0-BOM-03 | k4-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | `name`/`evr`/`reponame`/`licence` are already regex-sanitized in `qvm_template.py`, Qt6 caps `QImageReader` to 256 MB in offline `dom0`, and unescaped `_descrip |
| DOM0-BOM-05 | k4-fable | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth- | Low | Cosmetic text in the restore dialogs; the red "Finished with errors!" line cannot be removed; backup integrity checks are unaffected |
| DOM0-BOM-05 | k4-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | Unescaped HTML in `dom0` backup-restore error logs is purely cosmetic and sits on the non-paranoid GUI path already outside Qubes's untrusted-backup boundary. |
| DOM0-BOM-08 | k4-fable | REFUTED (hygiene only; the tracker's own audit rated it LOW  | None | A `..` only moves the qube around its own files; the AssertionError is already caught at `backup_utils.py:119` |
| DOM0-BOM-08 | k4-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | INFO | Zero security impact: `get_path_from_vm()` is never called for `dom0`, the returned path is used inside the same VM that supplied it, `dom0` runs without `pytho |
| DOM0-REM-01 | k3-fable | DOWNGRADE (HIGH to MEDIUM; 01 only with live proof) | MEDIUM | Real installer bug (checkbox never read back since 2023), but harness-only proof; needs a USB keyboard at first boot, a user opt-out and USB access. |
| DOM0-REM-01 | k3-gemini | DOWNGRADE | MEDIUM | Real in-threat-model Firstboot placebo checkbox leaving qubes.InputKeyboard * sys-usb dom0 allow and usbcore.authorized_default=0 despite explicit user opt-out, |
| DOM0-REM-02 | k4-fable | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth- | Low | Truncation and reuse are real, but the outcome is failed or mixed-up Salt runs in a non-default setup; no demonstrated compromise |
| DOM0-REM-02 | k4-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | Default updates (`qubes-vm-update`) never use `disp-mgmt-*`, `qubesctl:100-117` strictly finishes `TemplateVM` (`whonix-workstation-18`) before `AppVM` (`whonix |
| DOM0-REM-03 | k4-fable | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth- | Low | Packaging bug, not a vulnerability; `.onion` repos only work through a Tor UpdateVM, so traffic stays on Tor after the reset |
| DOM0-REM-03 | k4-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | Real RPM `%config(noreplace)` omission, but `.onion` template repos only function when `updatevm` is `sys-whonix`, so reverting to `https://yum.qubes-os.org` st |
| LXV-01 | k8-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | MEDIUM | Missing `offset` bounds in `valid_request()` is real, but unreachable from default HVM `sys-net`/`sys-usb` (stubdom sysfs enforces `0..cfg_size`), `virt_mode=pv |
| LXV-02 | k8-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | Real NetVM vCPU `SCHED_FIFO` DoS, but DoS-only is outside QSB per [Qubes XSA policy](https://www.qubes-os.org/security/xsa/), and `qubes-linux-kernel.patch` int |
| LXV-03 | k8-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | `1 << 32` shift UB and unshifted `emul_mask` are real, but only leave the HVM guest's own already-assigned PCI BAR mapped at its old GPA in its own P2M (zero cr |
| LXV-04 | k8-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | Fires `WARN_ON()` in dom0 on failed VBD ring connect, but Qubes dom0 runs `CONFIG_PANIC_ON_OOPS=y` with `panic_on_warn=0` (`config-qubes:52`), so it only logs a |
| LXV-05 | k8-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | OOM-killing `<vm>-dm` only self-DoSes that HVM guest itself, `peer_server_init(0, 6000)` only affects non-default `sys-gui` reconnect, and `BIR >= 6` requires f |
| LXV-06 | k8-gemini | DOWNGRADE | LOW | Intra-qube `qubes`-group-to-kernel Oops/type-confusion is outside Qubes's cross-VM threat model (`dom0` access already requires TCB `root`/`qubes`), and the pat |
| LXV-07 | k8-gemini | DOWNGRADE | LOW | Missing `u->restrict_domid != UNRESTRICTED_DOMID` check in `IOCTL_EVTCHN_BIND_STATIC` is real upstream, but Qubes 4.3.2 isolates QEMU in per-VM Linux stubdomain |
| LXV-08 | k8-gemini | DOWNGRADE | LOW | Real error-path `gref_size` `-1` underflow (converted to `UINT_MAX` against `unsigned int limit_snapshot` at `gntalloc.c:303` in `6.18.63`) and 4 KiB page leak, |
| LXV-09 | k8-gemini | DOWNGRADE | LOW | `qubes-vmm-xen-r4.3.patch` fixes `0602` and `libxenvchan_write()`, but `0602` union confusion is a harmless `munmap` wrapper on Linux (`tools/libs/gnttab/linux. |
| LXV-10 | k8-gemini | DOWNGRADE | LOW | `libxlDiskSectorSize()` trusts guest XenStore `backend`, but `qubesd` never calls `virDomainBlockStats` (`qubes-core-admin` only polls CPU/memory), impact is li |
| LXV-11 | k8-gemini | CONFIRMED | LOW | Accurately rated `LOW` non-QSB microarchitectural hardening in the report (`zero` `array_index_nospec()` calls in `6.18.63`/`7.3.5` Xen backends, mitigated in p |
| MA-02 | k7-gemini | DOWNGRADE | LOW | Not novel (public Intel 2021 topology & 2023 Qubes Forum/LKML topic); E-cores have private L1D/LFB/SB/registers (blocking L1TF/MDS/RFDS), leaving only a shared- |
| MA-03 | k7-gemini | REFUTED | NONE | Intel's official DDP specification states `DOITM=1` prevents DDP, and Qubes enables `CONFIG_DIT_DEFAULT=y` (`setup_doitm()` sets `MSR_UARCH_MISC_CTRL[0]=1` on a |
| MA-04 | k7-gemini | DOWNGRADE | LOW | Genuine cross-vCPU `XINUSE` bitmap leak on AMD under `opt_eager_fpu=0`, but discloses zero register contents (AMD does not speculate past `#NM`) — only 3–4 coar |
| MA-05 | k7-gemini | REFUTED | NONE | Already evaluated publicly in XSA-453 (`CVE-2024-2193`) and officially marked "Is Qubes affected? No" on the Qubes XSA tracker; no exploitable GhostRace gadget  |
| MA-06 | k7-gemini | DOWNGRADE | LOW | On Zen 4/5 with `CR4.CET`, Xen already sets `SPEC_CTRL_IBRS` (`spec_ctrl.c:2025,2144`) + 32-entry `DO_OVERWRITE_RSB` + SRSO mitigations, and Intel VMX unconditi |
| MA-07 | k7-gemini | DOWNGRADE | LOW | Standard x86 user-mode instructions (`CLFLUSH`/`CLFLUSHOPT` already uninterceptable) and static cache geometry trivially inferred from brand string or sub-ms ti |
| MA-08 | k7-gemini | DOWNGRADE | LOW | Known public hardware power/frequency/bus contention class (`CVE-2022-23823`, `DOITM` already enabled via `config:76@9d37765`); `0626` already blocks guest C-st |
| QSB04-OOB | k5-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | Fortified Fedora builds abort in `__read_chk` (`SIGABRT`) before writing 1 byte OOB, and even `-U_FORTIFY_SOURCE` writes at most +49 bytes past `untrusted_hdr`  |
| QSB04-TRUST | k5-gemini | DOWNGRADE | LOW | Real backend `trustdb.gpg` mutation (QSB-084 class), but Advisory 04 falsely claims default `$anyvm` policy on 4.3 and omits that unimported attacker keys are s |
| QSB05-CLIPBOARD | k5-fable-b | DOWNGRADE | MEDIUM | Real: after a paste into a qube that has not copied since, a qube the user once copied from can refill the global clipboard with its own text for the next paste |
| QSB05-CLIPBOARD | k5-gemini | DOWNGRADE | LOW | Genuine QSB-013 timestamp-guard bypass in `xside.c`, but `qui-clipboard` immediately raises an unspoofable dom0 notification naming the source qube, attacker la |
| QSB05-LEAK | k5-fable-b | MOVE-OUT-OF-QSB | LOW | The path the claim names does not leak. The real leak needs one copy keypress and only grows dom0 guid memory (availability only) |
| QSB05-LEAK | k5-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | Leaking discarded 64 KB `untrusted_data` buffers in `qubes-guid` is strictly dom0/GUIVM memory exhaustion (DoS only), which both Qubes XSA/QSB policy and the re |
| QSB06-FW-RESTART | k6-gemini | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fi | LOW | Transient fail-open window is real on manual `restart` (`SIGTERM`), but unreachable by any attacker without root in the firewall qube. |
| QSB06-FW-STOP | k6-gemini | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fi | LOW | Requires root in the firewall qube or admin self-inflicted `stop`; no external/untrusted domain can trigger `cleanup()`. |
| QSB07-QMEMMAN | k6-gemini | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fi | LOW | Pure availability DoS (running qubes unaffected, recovery via shutting down offending qube); excluded from QSBs by Qubes XSA DoS policy and owner's strict bar. |
| QSB07-QUBESDB | k6-gemini | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fi | LOW | Unreproduced (`SOURCE`-only) pure dom0 memory/availability DoS; excluded from QSBs by Qubes XSA DoS policy and owner's strict bar. |
| VPN-19061 | k6-gemini | REFUTED | NONE | Line 1 explicitly marks the guide Qubes 4.1-only and links #38632; moreover on fc44 (`iptables-nft`), `FORWARD -o eth0 -j DROP` succeeds while `PR-QBS` aborts O |
| VPN-19141 | k6-gemini | DOWNGRADE | LOW | Guide #19141 explicitly warns at line 49 that GUI mode allows Qubes DNS/ICMP and provides strict fail-closed CLI commands immediately below; `SOURCE`-only. |
| VPN-35168 | k6-gemini | DOWNGRADE | MEDIUM | `HIGH` is unjustified for an unreproduced (`SOURCE`-only) claim on a non-default community guide requiring an upstream NetVM restart/re-attach event. |
| VPN-38632 | k6-gemini | CONFIRMED | LOW | Published `LOW` rating in `advisories/03` is proportionate: `type=oneshot` typo is real but mitigated by the guide's own dom0 `qvm-firewall` lock. |
| VPN-F1 | k6-gemini | DOWNGRADE | LOW | Duplicate of `QSB06-FW-STOP`/`RESTART` filed as `HIGH` in `vpn-netvm-leaks.md`; requires root/admin `SIGTERM` inside `sys-firewall`, never externally triggerabl |
| VPN-F10 | k6-gemini | REFUTED | NONE | Duplicate of `VPN-19061`; line 1 explicitly restricts the guide to Qubes 4.1 and points R4.2/R4.3 users to #38632, and its `FORWARD -o eth0 -j DROP` rule fails  |
| VPN-F2 | k6-gemini | DOWNGRADE | LOW | `HIGH` is inflated for defense-in-depth on self-inflicted broken admin scripts; `traces/01` tested an unrecorded synthetic script rather than verbatim #21172. |
| VPN-F3 | k6-gemini | DOWNGRADE | LOW | False as an "R4.3 default" or #19141/#38632 bug: R4.3 disables IPv6 by default (`qubes-antispoof.nft:32-41` drops vif IPv6), and both #19141/#38632 dom0/inet ru |
| VPN-F4 | k6-gemini | DOWNGRADE | LOW | Duplicate of `VPN-19141` rated `HIGH` in `vpn-netvm-leaks.md`; behavior is explicitly disclosed in `19141:49` alongside a strict CLI alternative, with `SOURCE`- |
| VPN-F5 | k6-gemini | DOWNGRADE | MEDIUM | Duplicate of `VPN-35168` rated `HIGH` in `vpn-netvm-leaks.md`; `SOURCE`-only claim on a third-party guide requiring post-boot uplink re-attach. |
| VPN-F6 | k6-gemini | DOWNGRADE | LOW | Unpatched `dnat-dns` keeps VPN DNS IP (which `sys-firewall` `@dns-addr` blocks under `specialtarget=dns`); without any killswitch all traffic already leaks, and |
| VPN-F7 | k6-gemini | DOWNGRADE | LOW | Flowtable offload only affects connections that were already leaking prior to late manual rule insertion; boot-ordered killswitches (`Before=qubes-network.servi |
| VPN-F8 | k6-gemini | DOWNGRADE | LOW | Duplicate of `VPN-38632` rated `MEDIUM` in `vpn-netvm-leaks.md`; mitigated by the guide's own dom0 `qvm-firewall` section and limited to a 2s boot race (`SOURCE |
| VPN-F9 | k6-gemini | CONFIRMED | LOW | Genuine dead-code bug (`ipv6` vs `ip6tables`), accurately rated `LOW` defense-in-depth because `qubes-antispoof.nft:32-41` and `forwarding=0` still block IPv6 w |
| XEN-PATCH-0301 | k7-gemini | DOWNGRADE | LOW | Real missing `+ offset` bug in R4.3 `subpage_mmio_write_emulate()`, but reachable by an untrusted guest ONLY under `dbgp=xhci,share=yes`, which both `xen-comman |
| XEN-PATCH-0602 | k7-gemini | CONFIRMED | LOW | Genuine `gntshr`/`gnttab` union confusion in `0602`, rightly placed in non-QSB Tier 2; benign at runtime on Linux because `osdep_gntshr_unshare` (`linux.c:508-5 |
| XEN-PATCH-0606 | k7-gemini | CONFIRMED | LOW | Real `NULL` `be_path` dereference (`sscanf`) and pre-init `goto out;` bug in `0606`, correctly rated `Low` in non-QSB advisory, though the fix breaks `0606`'s i |
| XEN-PATCH-1009 | k7-gemini | CONFIRMED | LOW | Real missing `break;` in both `tools/console/client/main.c` and `tools/xl/xl_console.c` silently disabling ESC filtering when `-e` is passed; correctly rated `L |
| XEN-PATCH-1017 | k7-gemini | CONFIRMED | LOW | Real unsigned/short-read check bug (`ret = fread(...)` checked with `ret < 0`, leaving stack `igd_host_opregion` uninitialized or `0` and granting 3 iomem pages |
| XEN-PATCH-1200 | k7-gemini | DOWNGRADE | LOW | Real P2M lock deadlock and RCU domain ref leak in out-of-tree `get_mfn_from_pfn()`, but strictly `is_hardware_domain`-only and 100% dead code in Qubes 4.3.2 bec |
| XEN-PATCH-1203 | k7-gemini | DOWNGRADE | LOW | Valid `LOW` hardening fixes for `qmp_next()`, `libxenvchan_write()`, `ioreq.c`, and `eager_fpu`, but Upstream Xen would reject the 6-way bundle and the `UARCH-0 |
| XSW-01 | k1-gemini | DOWNGRADE | MEDIUM | `--paranoid-mode` genuinely fails to block/strip `autostart=True`, `virt_mode=pv`, `internal=1`, `whonix-gw`/`whonix-ws`, and `backup-restore-mgmt`, but post-re |
| XSW-01(paranoidrestorehelpercangiverestoredqubesthebackup-restore-mgmttag;thetagsurvivestherestoreandkeepsadminrights) | k1-fable-m | DOWNGRADE | n/a | Parts 1, 2, 4 and 5 match the code. Part 3 is overstated: restore.py does skip some property names and tag prefixes (features are not filtered at all), but no f |
| XSW-02 | k1-gemini | MOVE-OUT-OF-QSB (target: `advisories/02-outside-threat-model | LOW | All five `net.py` feature handlers are genuinely dead, but `vif-qubes-nat.sh` runs `nft` inside an isolated per-VIF netns (`vifX.0-nat`) that cannot affect othe |
| XSW-02(net.fake-validatorsneverrun,sonet.fake-ipreachesnftprogramtextinthenetwork-providingqubeunvalidated) | k1-fable-m | CONFIRMED | n/a | All four parts match the code at HEAD and in the installed versions. The validators listen on event names that nothing fires, so any printable value is stored a |
| XSW-04 | k3-fable | MOVE-OUT-OF-QSB (to 02-outside-threat-model-worth-fixing) | LOW | Stock templates never carry both features; reaching it takes a dom0 admin action or an unsupported morph, and Tor routing (net qube) stays intact. |
| XSW-04 | k3-gemini | MOVE-OUT-OF-QSB (advisories/02-outside-threat-model-worth-fi | LOW | No untrusted qube can trigger this and official Whonix/Kicksecure templates never carry both features; reaching any clearnet exposure requires non-default Kicks |
| XSW-05 | k2-fable | MOVE-OUT-OF-QSB to `advisories/02-outside-threat-model-worth | LOW | Real silent failure of an opt-in hardening feature, but only for app IDs that no default template ships, with no cross-qube effect, no live demonstration, and a |
| XSW-05 | k2-gemini | MOVE-OUT-OF-QSB (to `advisories/02-outside-threat-model-wort | LOW | Real `bytes == str` bug silently skips `xdg-override` for >37-char app IDs, but requires a rare experimental custom configuration with non-default native softwa |
| XSW-06 | k2-fable | MOVE-OUT-OF-QSB to `advisories/02-outside-threat-model-worth | LOW | Real stale-settings bug in a default-on feature, but it needs a dom0 settings change, lasts for 1 or 2 disposables, cannot be triggered by an attacker, and is b |
| XSW-06 | k2-gemini | DOWNGRADE | MEDIUM | Real default-enabled Qubes 4.3 firewall/tag sync gap on preloaded DispVMs, but bounded to at most 1–2 pre-existing preloaded instances after an in-place firewal |
| XSW-07 | k4-fable | REFUTED (remove from the QSB folder; the typo is cosmetic) | None | The rule only lets other qubes call into sys-usb, so sys-usb gains nothing; the typo changes nothing because `90-default.policy` already denies |
| XSW-07 | k4-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | `sys-usb -> @anyvm` is intentional upstream U2F design (`u2f.Authenticate` only flows `<vm> -> sys-usb`, never `sys-usb -> vault`), `90-default.policy:32-33` al |
| XSW-08 | k4-fable | MOVE-OUT-OF-QSB -> advisories/02-outside-threat-model-worth- | Low | Cosmetic markup (or a blank label) in a name the device already controls; no code execution or policy effect; never shown live |
| XSW-08 | k4-gemini | MOVE-OUT-OF-QSB (`advisories/02-outside-threat-model-worth-f | LOW | USB descriptors with `<>&` do reach `Gtk.Label.set_markup()`, but Pango markup only alters font/color styling (or blanks one label) on strings the USB device al |
| XSW-11 | k4-fable | REFUTED (for this hunk) | None | Qube targets validate the port strictly in qrexec (`libqrexec/exec.c:704-718@205db68abd6d`); the loose dom0 service is a separate file and needs a rare admin po |
| XSW-11 | k4-gemini | DOWNGRADE | LOW | `qvm-connect-tcp` is a client-side wrapper inside the untrusted VM (not a trust boundary), VM targets enforce strict C `validate_port()` (`libqrexec/exec.c:704- |
| XSW-12d | k4-fable | DOWNGRADE (informational; not applicable to 4.3.2) | None | Dead hook in a retired package; its firewall script fails closed, so no leak follows |
| XSW-12d | k4-gemini | REFUTED | INFO | `qubes-app-linux-tor` (`README.md:4@c1a9dc8`) is officially unmaintained since 2015/2020 and is neither built for nor shipped in Qubes OS 4.3.2. |
