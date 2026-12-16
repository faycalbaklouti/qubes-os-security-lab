# Facts: closing comment on QubesOS/qubes-core-admin#1007

Written by Claude Opus 5.5 on 16 Dec 2026 from PLAN.md, the w2a decision and the measurement page. The text is
one short closing comment on our own PR "tarwriter: check a whole zero buffer at once [perf:low]". No PR body is
written and no code is pushed.

Visible, in this order:
1. The decision, first, as a main clause: I'm closing this.
2. Reason: I couldn't find a user report about this scan (the sparse-map scan before a backup writes a volume).
3. Reason: the scan used less CPU time. I couldn't tell whether backups finished sooner.
4. The one link to the measurements: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/maintenance/evidence/bare-metal-rpm-tarwriter/README.md

Leave out: numbers (they are on the linked page), maintainer quotes, how the decision was reached, any offer to
reopen, rebase or send another version, "let me know", thanks, apologies.

The disclosure line is added after the writer by the lane, not written by the writer.
