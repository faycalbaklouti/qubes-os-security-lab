# Official advisories newer than QSB-128 / XSA-548 (checked 2026-12-12 ~07:10 UTC, read-only)

Sources: `QubesOS/qubes-secpack` `main` at `808dbca88743` (2026-12-11 18:24 UTC, "QSB-129: sign"),
https://xenbits.xen.org/xsa/ (index fetched 2026-12-12), https://www.qubes-os.org/security/xsa/ (tracker
statistics end at 2026-12-09; XSA-549..551 not yet listed there). Raw advisory texts and XSA-548..551 patches
saved under `xsa/` in this lane dir.

## Qubes Security Bulletins after QSB-128

| QSB | Date | Covers | Fixed packages (R4.3, dom0) | Tracker finding it covers |
|---|---|---|---|---|
| QSB-129 | 2026-12-11 | XSA-544 (Linux frontends/backends delayed-event UAF, incl. xen-blkback teardown), XSA-546 (xen-netback multicast list race) | kernel `6.18.66-2`, kernel-latest `7.3.7-2`, kernel-612 `6.12.120-2` (security-testing; restart dom0 needed) | `01-HIGH-dom0-kernel-xen-blkback-uaf` (#11315, H10-01) = XSA-544 blkback part (CVE-2026-145927); `00d-CRITICAL-xen-netback-...` (#11328, M4-01 / `11328a`) = XSA-546. Tracker already records both XSAs; it does not yet name QSB-129 in every place (orchestrator: check). |

QSB-129 does **not** cover the #11329 frontend items (netfront RX double fetch, blkfront ring cleanup, usbip):
XSA-544's frontend side is the delayed-event-after-device-removal UAF in `events_base.c`/xenbus, a different
mechanism from `11329a`..`d` (the XSA-544 patches touch only `drivers/xen/events/events_base.c` and
`drivers/block/xen-blkback/xenbus.c`; `11329b` touches `drivers/block/xen-blkfront.c`). No QSB covers #11325 (ioreq P2M UAF) or #11326 (stubdom QEMU).

## Xen Security Advisories after XSA-548

| XSA | Published | Title | Qubes XSA tracker | Matches tracker finding |
|---|---|---|---|---|
| XSA-549 (CVE-2026-142566) | 2026-12-11 20:40 | x86: HVM guest emulated MMIO access may crash Xen | not listed yet | Yes: advisory `02/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash...` item `0012` (vIOAPIC MMIO straddle NULL deref, Trace 40, reported to security@xenproject.org 10 Dec). Official fix `xsa549.patch` changes `hvm_mmio_accept()` in `xen/arch/x86/hvm/intercept.c` to reject the straddling access (return false instead of `domain_crash`), same location as the tracker's `p1-xen-419/0012-x86-hvm-reject-straddling-MMIO-accesses-after-domain.patch`. Host DoS only, so Qubes will very likely mark it "No" (DoS policy), consistent with the tracker's non-QSB placement. |
| XSA-550 (CVE-2026-142567) | 2026-12-11 20:41 | x86: Compat XENMEM_increase_reservation can hit BUG() | not listed yet | Yes: `#11327` `W2-1-01`, tracker patch `11327-03-xen-419-compat-memory-increase-reservation-xlat.patch` (`xen/common/compat/memory.c`), in the retracted-QSB page `00f`. Official fix differs (skips copy-out for translated guests). Host DoS only. |
| XSA-551 (CVE-2026-142568) | 2026-12-11 20:41 | x86/pv: NULL cpu_policy pointer dereference during emulation | not listed yet | Yes: `#11327` `W22-02`, tracker patch `11327-05-xen-419-pv-sw-interrupt-addr-size.patch` (`pv/emul-priv-op.c` addr_size + cpu_policy). Official fix is wider (also `emul-gate-op.c`, `ro-page-fault.c`, `x86_emulate/decode.c`). Host DoS only; PV guest (in Qubes only stubdomains are PV). |
| XSA-540, XSA-541 | embargoed, public 2026-12-15 12:00 | (preleased) | - | unknown until release |

XSA-549/550/551 credits: "discovered by an automated scan run by AMD. It was subsequently reported by Anthropic's
OSS-Scanner service." (same as XSA-548). Tracker should not claim credit for them.

XSA-544..548 (published 2026-12-09/10) were already handled by the tracker (`00d`, `01-HIGH`, `00f`, `11327-04`,
`advisories/README.md:49`). Qubes XSA tracker: 544/546 Yes (QSB-129); 545, 547, 548 No.

## Lab impact
Installed `xen-hypervisor-4.19.6-7.fc41` (running, built 2026-12-04) has none of XSA-548..551 (Qubes has not
published a newer Xen package in r4.3 `security-testing` as of this check: newest is `4.19.6-7`).
