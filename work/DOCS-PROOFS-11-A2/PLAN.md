# DOCS-PROOFS-11-A2: plan for 26 proof READMEs

## Problem

These 26 proof READMEs (Linux Xen drivers, Heads, the Mirage unikernels, screenshooter, rust-vmm, split-dm-crypt, three live checks of unsent items) are what upstream issues, PRs and mails link to, often at a fixed commit. Several no longer say where things stand: many PRs were revised, closed or merged after 12 December, four records describe heads that are no longer the PR, and three pages are bare file lists. Several tables scroll sideways on a phone, and the prose carries lab qube names that embed internal lane IDs.

## Options

A. Light pass: add a status line to each page and fix the worst tables.
B. Rewrite each page in the shape the sibling lanes used on `main` today (DOCS-PROOFS-01-A2 to 05-A2): title that names the record (and the earlier head where the PR moved on), lead with what was shown, a status paragraph with the current upstream state and the newer record, then Result, how it ran, versions, not covered, the model line and the disclosure.
C. Like B, and also move every long trace into folds and every table into lists.

## Trade-offs

- A leaves walls of text and the bare file lists, which the brief asks to fix.
- B gives one consistent shape across the tracker and keeps comparisons in tables, but each status line needs a source, and long verbatim strings must move out of table cells.
- C helps phones most but hides results a table shows at a glance.

## Choice: B

- Status from the GitHub snapshot (18 Dec 04:40 UTC), `docs/submissions.md`, the queue's done and held notes, the newer records, and six anonymous API calls for items outside the snapshot (dnshole#14, firewall#243, #244, ring#45, #47, heads#2295, plus #241).
- Verbatim blocks copied by a script from the base version, never retyped. Two hand-written sketches with lab qube names become prose with role names; logs keep their names, and pages say which suffix maps to which role.
- Anchors linked from posted comments stay word for word (`#both-prs-together-on-current-main`, `#what-was-built`, `#where-it-ran` on 243-244; `#must-keep-working-...`, `#what-was-built`, `#where-it-ran` on dnshole 14).
- Protected `<!-- models: -->` sections stay byte for byte; the closing model line and disclosure come after them.
- Tables measured at 390 px; long hashes and messages move out of cells into lists below.
- Checks: fact guard against `main`, `render_md.py --check`, `style-check --kind issue` (`--sec` on the three pages whose item is `sec`), renders.

Evidence for the readers' preference: the sibling pages applied on `main` today with the same shape (for example `proofs/QubesOS__qubes-core-qrexec__259/README.md`); unman, "The user facing material should be at the head" (QubesOS/qubes-posts#146); lists where tables render badly on mobile (QubesOS/qubes-doc#1589).
