# PLAN: proof page for the unchecked interrupt bind in Xen

Problem: the queued Qubes OS issue for this bug links only the raw Trace 48. Its judge asked for a proof page that says what breaks and who can trigger it, what the test ran on, the before and after results with the decisive trace lines, links to the trace and the patch at fixed commits, and the model of each step.

## Options

A. One README in a new folder `proofs/xenproject__xen__pt-irq-device-intx-bounds/`. Trace 48 and the patch stay where they are and are linked at commit `583df300` (the commit the issue links). The decisive lines go in one fold, setup and status in small tables, the model table last.

B. As A, but copy Trace 48 and the patch into the proof folder, as the EXP-U39 proof folders keep their own `traces/` and `poc/`.

C. Put the whole trace on the page in folds.

## Trade-offs

- A: one copy of each artifact, stable links, smallest diff. The reader needs one click for the full log.
- B: a self-contained folder, but two published files would exist twice and could drift. A permalink already gives the reader the same file.
- C: the page turns into a 466-line log. The user's 15 Dec decision is "Decisive lines only", with the full logs one link away.

## Preference and choice

The user's 15 Dec rule (decisive lines only, full logs linked), the brief (README with links at fixed commits) and the layout of the existing `proofs/xenproject__xen__*` pages (title `Xen: <problem>`, a lead, a results table, setup, cause, what wasn't tested, models) all point to A. Choice: A.

## What goes where

- First: what breaks (Xen trusts the numbers of a stub domain's interrupt bind, and a compromised stub domain can clear bits of Xen's heap; a host crash was shown), who is affected (HVM qubes with PCI devices, `sys-net-dm` and `sys-usb-dm` by default), what to do (no fix, no workaround).
- Visible: lead, results table, setup table with the KSM state, cause, fix, status table, what wasn't tested, model table.
- Folded: trace lines 201-206, 259-260 and 460-465, byte for byte.
- Linked: Trace 48 and `staging-03` at `583df300`, Advisory 37, the reviews of 4 and 6 Dec, the R4.3 patch `0012`, the xen-devel RFC.
- Left out: exploit steps and the test program, the other bugs of Advisory 37, lane names and internal finding IDs.

The brief runs the council on the result (prose rounds on `docs.patch`), not on this plan.
