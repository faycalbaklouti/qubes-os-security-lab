# RESUBMIT-V3-core-vchan-xen-PR-49: held, the final tree needs a shape round

- Target: QubesOS/qubes-core-vchan-xen#49 (`[bug:low]`), kind pr-revision.
- Reason: the code council used its three rounds (plan, patch, patch) and all three blocked. The fixes after round 3, plus one bug found by the end-to-end run, produced tree `4871cd114c07bf424dde0f75be859510c9688324`. No council round or shape round has reviewed that tree. The skill says to hold after round 3.
- What releases it: the orchestrator allows a shape round (`council.py --kind shape`, another family than Claude) on that exact tree. Ship: push as in `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-vchan-xen/PR-49/push.md`. Shrink: back to a writer lane.
- Everything else is ready: bundle, body (style-check clean, prose round clean), proof folder (bare-metal e2e of this tree), push.md.
- This item replaces the held `VCHAN-49-revision` (tree 704a43ed811b). Push only one of them.
