# Scope for prose review

This is a new page in the audit tracker, not an issue, PR description,
security advisory, or proposed code change. There is no before rendering
of the page. The combined diff adds only this Markdown file. Check
clarity, whether each evidence tier is named, and whether the rendered
index and disclosures can be scanned on desktop and phone.

The two Qubes snapshots are Xen 4.22.0 for 4.4 development (`r44`) and
4.19.6 for 4.3 (`r43`). Branch statements describe the audited revisions,
not today's installed package or branch tip.

Accepted scope: six B1 notes (Credit2, libxl soft reset, debug console,
early device-group result, reserved-memory map, console timestamps),
one B2 note (MSI interrupt allocation) and two B3 notes (legacy SSBD
and instruction emulation). B4 contributes a correction only. Distinct
source leads for the same bug should not be counted again.

The soft-reset leak can be reached by an unprivileged HVM guest, but
libvirt tears down the domain after a failed reset. It loses at most one
small configuration copy per administrator-initiated start. The
accepted source reading found the PVH guard before the copy.

Use the observed B2 result only. The boot tests showed an availability
problem on the device-model path, not a guest-only effect. For B3, the
legacy SSBD results used emulated CPU models. The instruction-emulation
checks observed retained bits in the guest's own register in a debug
build, not host data. Stock builds rejected the tested path.

For B4, separate (1) the earlier tracker statements, (2) the upstream
fix and its absence from the audited Qubes source snapshots, and (3)
the missing live evidence for a stale-access impact on Qubes. The
correction is not a new security claim. Do not request or supply
reproduction procedures or hypothesize alternate ways to reach a defect.
