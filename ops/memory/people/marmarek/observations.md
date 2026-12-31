---
description: Observations - marmarek
provenance: "inferred, not a user decision"
---
## Explicit

- [2026-12-31] qubes-gui-daemon#209, review 6573601215: Marek suggested keeping modifier state in sync even without input focus and excluding non-modifiers when unfocused. He flagged two possible regressions: Shift+click on an unfocused window becoming a plain click, and a spurious modifier release when dragging between windows of one qube across another qube or dom0.
- [2026-12-28] qubes-issues#11500, 8149814797: Marek proposed “Feature request: support @dispvm:uuid:... syntax” for the issue only, not core-qrexec#275. He saw `uuid:` as direct-name only.
- [2026-12-27] qubes-desktop-linux-common#79, another’s PR: Marek asked to drop dom0 from the clipboard tool name, use a local name for sys-gui. He suggested X timestamps (wrap can yield zero).
- [2026-12-25] qubes-core-qubesdb#80: Marek said he’d take only the first commit, calling the rest too complex. On 2026-10-20 he had called the first two acceptable and questioned the third.
- [2026-12-30] qubes-issues#11505, 8218045879: Marek said gui-daemon must present well-behaved clients to dom0/sys-gui window managers. #11505 breaks this rule. #11506 (xfwm4) does not.
- [2026-12-30] #11505, 8218045879: Marek said dropping override-redirect risks breaking apps. Wayland likely needs compositor updates and possibly Mesa updates for opt-in GPU acceleration.
- [2026-12-25] #80: He suggested a buffer limit high enough for normal qubes and logging when exceeded. Reconnection was optional.
- [2026-12-24] qubes-issues#11459, 8031785037: Marek asked to keep memory ballooning out of the thread. <!-- status: open vs 2026-12-24 data exchange account below. -->
- [2026-12-24] #11459, 8031785037: Inferred account says the off-topic subject was data exchange between cooperating qubes. <!-- status: open vs 2026-12-24 ballooning account above. -->
- [2026-12-24] #11459: Marek cited XSA-220 as not affecting Qubes because it concerned mainly isolation within a VM. See [[notes/facts/security-impact-evidence-gate.md]].
- [2026-12-24] #11459: We dropped the ballooning reply and addressed XSA-220. For Qubes closure and the separate Xen report see [[notes/facts/2026-12.md]].
- [2026-12-17] Status room: Marek wanted openQA to fail visibly on relevant package version mismatches between dom0 and templates. He suggested parsing `sut_packages.txt`.
- [2026-12-21] QubesOS/openqa-tests-qubesos#71, discussion_r5009616924: Marek requested `record_info` and a successful early return when no versions can be compared.
- [2026-12-21] #71: Arch-only runs use a different format. Windows-only runs may lack versions. The objection was not an upload failure or a request for an Arch parser.
- [2026-12-16] GitHub: Approved without comment and merged two revised [bug:low] PRs, qubes-app-linux-pdf-converter#67 (20:43Z) and qubes-app-linux-img-converter#27 (20:53Z).
- [2026-12-16] GitHub watcher/API, PDF #67: #11393 and #11397 closed. Marek marked #11397 completed.
- [2026-12-16] Agent report, qubes-gui-daemon#193: Marek cited ICCCM on iconic to withdrawn transitions and asked for synthetic UnmapNotify and a separate `handle_unmap`.
- [2026-12-16] Agent report: On merged core-admin-linux#254, Marek told deeplow he was considering an R4.3 backport after more testing in main.
- [2026-12-16] 16:20Z, status room: Asked about less dense rewrites, Marek said “it is definitely better now”. The user noted complex issues still had larger paragraphs.
- [2026-12-16] 19:59Z, qubes-desktop-linux-manager#366: Asked about escaping notification descriptions alongside device names for Pango markup, Marek said “It's okay to add it here”.
- [2026-12-16] #11316 (2026-12-02, major security): Marek’s gui-daemon#189, not ours, fixed 1x1-SHM override_redirect borders. Bot labels: R4.3 stable for dom0 and Debian, Fedora and forky VMs.
- [2026-12-16] 15:27Z, qubes-core-admin#1029, libxl and stubdomain fix vs netvm guard: “I would insist on a proper fix here. Preferably also sent upstream (but parallel PR to our repo is okay too).”
- [2026-12-16] #1029: A patchless xen-devel report plus Qubes PRs was the initial plan. The 17:34Z reply superseded it. See [[people/human/observations.md]].
- [2026-12-16] 23:05Z, status room, qubes-vmm-xen#231 (NIC hotplug, #1029): Asked about waiting for upstream, Marek said “this one is rather specific to stubdomains, so it's okay to keep it in”.
- [2026-12-16] 23:05Z: The user added “1 at least is, the domid deadlock one” (#226, Qubes sequential-domid patch). No action requested. See AGENTS.md for the general upstream rule.
- [2026-12-17] 15:29 UTC, qubes-linux-kernel#1438: Marek asked if the deferred grant race allowed a reliable test and suggested qubes-core-admin’s qubes/tests/integ/network.py.
- [2026-12-17] #1438: Reply held for Gemini re-review of round 4 changes. For the 2026-12-18 reply linking core-admin#1048 see [[notes/facts/2026-12.md]].
- [2026-12-18] #1438: When offered a standalone reproducer, Marek answered “Test in the repo better”.
- [2026-12-13] Marek moved 20 [bug:low] reports from P: default to P: minor. Andrew David Wong moved one more on 2026-12-14. All used Bug rather than the Minor template Marek added 2026-12-12.
- [2026-12-19] On qubes-core-admin#1045, Marek said he generally prefers minimal fixes on stable branches, even at the cost of a corner-case delay.
- [2026-12-19 to 2026-12-20] Marek requested changes on qrexec#263 (why not self.target for the remote case?) and core-agent-linux#712 (why pass --gpgdir?).
- [2026-12-20] fwupd#11617: Marek asked for a standalone PKCS#7 metadata check in dom0 before fwupd, not necessarily OpenSSL. He said `jcat-tool verify` accepts hashes alone as a signature.
- [2026-12-22] Matrix: Marek asked to verify qubes-desktop-linux-common#81 because refactoring desktop-file handling could affect security.
- [2026-12-23] 21:07 UTC, Matrix: The agent reported that Marek requested review of the 23-patch Xen TrenchBoot Secure Launch v4 series for future Anti-Evil-Maid support.
- [2026-12-23] 23:04:52 UTC: Marek approved and merged QubesOS/qvm-create-windows-qube#102, “install.sh: Verify signature of HEAD instead of root commit [sec:mid]”.
- [2026-12-23] 22:49:15 UTC: Marek approved QubesOS/qubes-app-yubikey#25, “yk-auth: refuse login when the key cannot be used [bug:mid]”.
- [2026-12-24] The TrenchBoot reply was posted and read back in Marek’s Matrix thread, event $ZrFAOSf9snHG0wQOwIXBIsl35_GvRfa4hUBTAbDpfUM.
- [2026-12-11] qubes-core-admin#999: Marek preferred loading the firewall on domain load to optimizing it away. He objected to extra passes over rules and duplicating save() logic.
- [2026-12-26] The agent reported that watch_qubes.py identified Marek as the maintainer who merged qubes-core-admin#1045 and #1018.
- [2026-12-26] openqa-tests-qubesos#71: `tests/check_packages_versions.pm:46`. Agent reported changes requested on 2026-12-24. The 2026-12-27 note repeats discussion_r5009616924.
- [2026-12-27] The qubes-vmm-xen#231 description credits Marek with requesting the HVM stubdomain NIC hotplug fix in libxl on qubes-core-admin#1029.

