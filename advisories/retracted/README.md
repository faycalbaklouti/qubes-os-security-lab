# Retracted reports

These pages were once listed as active advisories. Each one was later retracted, either because the claimed impact was never shown end to end or because a Qubes maintainer explained that the behavior is intended. **This audit did not demonstrate the security impact originally claimed on any of these pages.** They are kept here so the history stays public. Their wording before the rewrite of 15 December 2026 is at commit [`32f9e19e`][before].

Until 12 December 2026 they sat in the ranked folders under their old names (for example `00b-CRITICAL-...`), and GitHub listed them above the real reports. Each file now starts with `RETRACTED-` and its old name, so a search for the old name still finds it. Links to the old paths, such as those in the original GitHub issues, no longer resolve. Use this index instead.

| Page and upstream issue | Why it was retracted |
|---|---|
| [`RETRACTED-00b`][r00b] QEMU stubdomain VRAM and mapcache. Issue [qubes-issues#11326][i11326], closed by this audit. | Source reading and standalone models only. No guest-triggered crash in the real QEMU 9.0.2 device model and no stubdomain-to-Xen chain. Patches 11 and 12 are withdrawn. |
| [`RETRACTED-00c`][r00c] Xen grant P2M type and vCPU time area. Issue [qubes-issues#11327][i11327], closed by this audit. | Models only, and three of the "post-fix" model runs still crashed. Upstream later fixed the grant part as XSA-543 ([QSB-126][qsb126]). The time-area race followed as [XSA-552][xsa552] on 15 December 2026. Both advisories credit an automated scan run by AMD. |
| [`RETRACTED-00e`][r00e] netfront, blkfront and usbip "reverse boundary". Issue [qubes-issues#11329][i11329], closed by this audit. | Trace 20 ran the fixed code for both the "pre-fix" and "post-fix" runs, so it proves nothing. Patches 18 to 21 are withdrawn. |
| [`RETRACTED-00f`][r00f] Xen guest-to-host panics. Issue [qubes-issues#11327][i11327], closed by this audit. | Models only. This audit never demonstrated a panic of a running Xen host from a guest. |
| [`RETRACTED-03`][r03] paranoid backup restore tags and duplicate IP. Issue [qubes-issues#11317][i11317], closed by this audit. | The lab staged the privileges by hand and dom0 removed the start-blocking tag by hand. No malicious archive went through a real restore. The narrower source bugs are in [`02-MEDIUM`][m02]. |
| [`RETRACTED-06`][r06] user-made VPN qube forwarding. Issue [qubes-issues#11320][i11320], open. | No leak was demonstrated on a default installation. The bounded observation moved to [`03-MEDIUM`][v03] in the community VPN folder. |
| [`RETRACTED-19`][r19] `sys-gui` device-policy checks. Issue [qubes-issues#11323][i11323], closed as not applicable after marmarek's explanation. | Intended behavior: a restricted interface qube should not get device-management rights, and `devices_denied` only guards against accidental manual attach. |

`RETRACTED-19` came from folder `02`. The other six came from folder `01`.

One more finding was closed upstream as intended behavior on 11 December 2026, with the label `R: not applicable`: the scope of the `ask` prompt in an interface qube ([qubes-issues#11367](https://github.com/QubesOS/qubes-issues/issues/11367)). It is part of a page that still has other active findings. So it is marked "not a bug" inside [`20-MEDIUM-OPTIN`](../02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md) instead of being moved here.

The Xen security team answered on 17 December 2026 that one more report describes intended behavior of the FRED work and is not a security issue: with FRED, `spec-ctrl=ibpb-entry` leaves PV guests without any IBPB. The report never had an advisory page, so the answer is at the top of its [proof page](../../proofs/xen__x86-fred-pv-ibpb-entry/README.md).

[r00b]: RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md
[r00c]: RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md
[r00e]: RETRACTED-00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md
[r00f]: RETRACTED-00f-HIGH-xen-ring-minus-1-guest-host-panics.md
[r03]: RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md
[r06]: RETRACTED-06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md
[r19]: RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md
[i11326]: https://github.com/QubesOS/qubes-issues/issues/11326
[i11327]: https://github.com/QubesOS/qubes-issues/issues/11327
[i11329]: https://github.com/QubesOS/qubes-issues/issues/11329
[i11317]: https://github.com/QubesOS/qubes-issues/issues/11317
[i11320]: https://github.com/QubesOS/qubes-issues/issues/11320
[i11323]: https://github.com/QubesOS/qubes-issues/issues/11323
[qsb126]: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt
[xsa552]: https://xenbits.xen.org/xsa/advisory-552.html
[before]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/32f9e19e33e29ddfcbb71f709588856293f0bab7/advisories/retracted
[m02]: ../02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md
[v03]: ../03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md

Models used: text by Claude Fable 5.2, with edits by Claude Opus 5.5. The [review ledgers](../../verification/adversarial-review/) name the models of the audit passes.
