# Xen with FRED on Intel: a PV guest kernel runs with interrupts off after SYSENTER [bug:low]

A 64-bit PV guest kernel runs with hardware interrupts disabled after a SYSENTER when Xen uses FRED on an Intel host,
which takes `fred=1`. Xen then gets no timer or other maskable interrupt on that CPU until the guest kernel enters Xen
again. A malicious guest kernel can keep the CPU that way. On a debug build, its next
emulated privileged instruction stops the host at an assertion.

This is a denial of service only, so it isn't a security issue under the Qubes OS threat model. FRED on Intel is tech
preview and not security supported in Xen, so Xen would handle it as an ordinary public bug. A default Qubes OS install
isn't affected: R4.4 (in development) doesn't set `fred=1`, R4.3 has no FRED code, and AMD CPUs raise #UD on SYSENTER in
64-bit mode.

The cause is one line in the FRED SYSENTER case of `entry_from_pv()`, which clears IF in the guest frame. In IDT mode Xen
sets IF again before returning to a PV guest, and the FRED exit doesn't. Clearing only VM there fixes it. In an emulated
FRED CPU that one-line change makes the test pass, and reverting it brings the failure back. The usual PV tests still
pass with it.

Proof, tests and logs: `proof-for-publish/xen__x86-fred-sysenter-if/README.md` (to be published with the tracker).

Not sent upstream: non-security findings get a tracker note only (user decision, 14 Dec). If that changes, Xen's own
policy sends a tech-preview bug like this to xen-devel as a public bug report.

Written with AI assistance: Gemini 4 Neon found this, Claude Opus 5.5 verified it and wrote this note, and no person checked the results by hand.
