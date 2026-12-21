# PLAN: XEN-QI-2-issue, new issue on QubesOS/qubes-issues, [sec:high], Bug report template

Problem: if QEMU in an HVM qube's device-model stub domain is compromised, a failed ioreq resource call makes Xen free a page that stays mapped read-write in that qube. No fix exists upstream, in R4.3 or in R4.4, and Xen may never issue an XSA for it, so Qubes OS needs its own tracking issue with the real impact and the evidence tier.

Task line (for prose_writer.py): Report that a compromised stub domain can make Xen free a page that stays mapped in its HVM qube, with the security grounds first, what was shown and on which Xen, the limits of that evidence, the upstream status and the 16 Dec report to the Xen security team, and no workaround.

What the reader must learn first (Brief summary, in this order):
1. Security grounds: attacker is a compromised QEMU in the stub domain of an HVM qube (sys-net-dm and sys-usb-dm exist in every default install); it uses two calls Xen allows any device model on its own ioreq server; boundary is stub domain isolation, into Xen's page allocator and whichever domain gets the freed page next; precondition is a QEMU compromise first, not demonstrated; shown on upstream Xen staging: the page count dropped from 32752 to 32751 while GFN 0xfeff0 stayed mapped as RAM read-write.
2. One plain sentence of what breaks: the qube can reach that page after Xen gives it to another domain.

Facts that carry the severity: the same freed but still mapped page as #11325, where reading and writing another qube's memory was shown live on Qubes OS 4.3.2; stub domains in every default install; no fix in any branch; Xen's contributor guide treats device-model privilege defects as ordinary bugs, so an XSA may not come.

Limits stated plainly (they set the evidence tier): shown on upstream Xen only, with an XTF test domain given device-model rights standing in for the compromised QEMU; on R4.3 known from the source and the disassembly of the 4.19.6 build, not from a run; reuse of the freed page not tried for this path.

Placement: the six template headings only. Steps to reproduce: the proof link and the names of the scripts and the XTF test, no exploit steps. Additional information: the code pointer (function, file, branch heads), the Xen security report and its acknowledgement, #11325, "No workaround known".

Left out: how the bug was found, lab and host wording, build flags beyond release and debug, the mechanism beyond one sentence, the alternative title, a ben-grande mention (upstream Xen code, not his area).

Options:
- A. Mechanism first: function names and reference counts in the Brief summary. Exact for Xen developers, but five code names before the effect (W11) and the user-visible risk comes last.
- B. Grounds and effect in plain words first; the code pointer only under Additional information. Matches description skill D4.1 (grounds before any code name, shaped like a QSB Impact), D3.7 (Additional information points: cause pointer, related issues, workaround) and templates.md (a summary of about 36 to 64 words in human reports).
- C. Short pointer issue that links the proof page for everything. Too thin: the user asked for impact and risk in the issue itself so the team can set severity.

Choice: B. The maintainers' own security texts (QSB Impact sections) open with attacker, effect and limits, and their issues keep code pointers to Additional information.
