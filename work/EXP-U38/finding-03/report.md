# finding-03: dom0 runs a Fedora base that stopped receiving updates a year ago (tracker-only note)

Not a submission. This is the context for finding-01 and the record of the gaps that are not reachable from a qube.

Fedora 41 reached end of life on 2025-12-15. Qubes' documentation says dom0 can keep an EOL base because qubes only reach Xen, device backends and Qubes tools, which Qubes updates itself. This lane checked that statement package by package (`../classification/`, `../cve/`):

- It holds for most third-party code that sees qube data: the X server and GTK text stack only get checked, simple data (pixels, printable ASCII, display-safe Unicode); audio is raw PCM; updates and backups are authenticated before anything else parses them.
- It does not hold for the Qubes Template Manager, which hands UpdateVM-controlled HTML to Qt's rich-text engine and so to Qt SVG, Qt PDF (PDFium), libpng and FreeType (finding-01). It also does not hold where Qubes code passes qube text into markup by mistake (finding-02, already reported).
- Unfixed but not reachable from a qube: the Qubes rebuild of the X server is 21.1.23 and lacks the 21 X.Org fixes of 21.1.24 to 21.1.26 (all need a malicious X client or monitor); GLib 2.82.5 lacks 24 fixes in functions dom0 does not use on qube data; OpenSSL 3.2.6 lacks 80 fixes, none on a default qube path.

Existing upstream discussion of dom0's base: QubesOS/qubes-issues#1919 ("Change the OS used in dom0", open, maintainers asked to keep comments to what developers need), #1086 (2015, closed), #6982 ("Fedora 37+ in dom0", closed 2021). #9965 is about the Qubes release EOL widget, not the Fedora base.

Proposed action: none upstream from this lane. The orchestrator may mention the reachable list when finding-01's fix is sent, and keep this table for the next dom0 base-release review.
