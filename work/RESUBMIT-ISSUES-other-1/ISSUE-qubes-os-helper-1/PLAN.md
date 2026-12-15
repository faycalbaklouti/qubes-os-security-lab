# Plan: body of Gizooyx/qubes-os-helper#1

Problem. The body opens with a mechanism list and the style checker finds the security grounds incomplete (what the qube controls, what was shown) and no model line. PR #2 (open, "Fixes #1") carries the explanation and the live dom0 results; it cites #1 for the claim that Salt runs a copied _grains module as root "even with test=True", which holds for a highstate but not for the helper's own dry run (state.sls syncs custom modules only with sync_mods; see FACTS.md).

Facts: FACTS.md in this folder.

Options.
A. Pointer issue: one paragraph with the four grounds (a compromised qube; it controls the tar stream and formula list it returns over qvm-run; files land in dom0, including as root under /srv/salt; precondition: the user runs this community tool in dom0 and copies from that qube; shown live on Qubes OS 4.3.2), one short paragraph on the Salt consequence stated as Salt's documented behaviour with the docs link (next highstate, test=True included, or saltutil.sync_all), then "#2 fixes this". Drop the numbered mechanism list (the advisory has the harness cases).
B. Grounds paragraph, then the four numbered mechanisms, then the pointer.
C. Minimal edit: prepend grounds, keep the rest, add the model line.

Trade-offs. A is shortest and follows the steer that the PR explains; it drops harness detail (setuid bits, SIGPIPE 20/20, \056) that a maintainer could want, but #2's fix covers all of it and the advisory link keeps it reachable. B repeats what #2 changes. C keeps the overstated test=True wording.

Maintainers' preference. Gizooyx hasn't responded to #1 or #2; the last commit is a README update on 13 Aug 2026, so there is no review to calibrate on. The general norms apply: D3.1 (with an open PR the issue stays a pointer) and D4.1 (grounds first). Choice: A, with one link to the advisory for the harness cases.

Follow-up outside this text: PR #2's body says "even with test=True (#1)"; the PR-body lane should narrow it the same way. Recorded in SUMMARY.md.

Decision (to be confirmed by the council): A.
