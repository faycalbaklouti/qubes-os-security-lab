# Facts for the prose step: closing note on QubesOS/qubes-core-admin#1007

Written by Claude Fable 5.2 on 14 Dec 2026 from PR-1007/DECISION.md, the live PR (PR-1007/gh-recheck/, read at
16:40 UTC) and the two published proof pages. The text to write is one closing comment (kind: reply,
qubes-description-quality D5.1). No PR body is written, because no revision is sent.

Placement: V = visible in the comment, P = stays in the proof pages and this lane, X = leave out.

| # | Fact | Place |
|---|---|---|
| 1 | Decision: I'm closing this PR; no revision follows. | V, first |
| 2 | Reason: I found no user report that names this scan as the cause of slow backups. | V |
| 3 | Reason: I measured a faster scan, but not a shorter backup. | V |
| 4 | The measurements stay public: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/maintenance/evidence/bare-metal-rpm-tarwriter/README.md | V, the one link |
| 5 | Symptom: before `qvm-backup` writes a volume, the sparse-map scan compares every 512-byte block with a zero block in Python, also in all-zero parts. | P |
| 6 | Who and when: every backup of a volume; nobody has reported it. | P (the "nobody reported" half is fact 2) |
| 7 | The change: a full all-zero 400 KiB buffer is checked with one comparison; the sparse map and the tar stream are the same. | P |
| 8 | Scan CPU time, median of 7 runs per build on bare-metal Qubes OS 4.3.2: fedora-44-xfce root volume (20 GiB, 6.1 GB of data) 7.97 s before, 4.48 s after; empty 20 GiB volume 7.45 s before, 2.30 s after. | P |
| 9 | One `qvm-backup` per build of a qube with a 2 GiB private volume: 15.0 s before, 15.4 s after. Single runs, not a speed claim. | P |
| 10 | Maintainer statements of 11 Dec on small gains and minor PRs (#999 inline comment, desktop-linux-manager#364, vmm-xen#230) and marmarek's request on qubes-devel to put user-reported problems first. | X in the comment (no quoting maintainers back at them); they are the lane's reasons, in DECISION.md |
| 11 | The 2016 commit 36eb7f92, where the author called the Python implementation's speed acceptable. | X |
| 12 | How the decision was reached (plan, council rounds). | X |
| 13 | A smaller revision is possible (PLAN.md, option B). | X: no offer, no condition (D0 T4, T5) |

## Limits the text must respect

- Say "the scan", never "backup time" or "backups are slower". Fact 9 is two single runs.
- No numbers in the comment. They are on the linked page.
- No sentence that offers to reopen, rebase or send another version.
- The comment ends with the disclosure for a comment: `Written with AI assistance (<steps and models>).` Steps
  and models this lane can vouch for: withdrawal decided by Claude Fable 5.2; reviewed by GPT 6.3 Astra, Gemini 4
  Neon, Gemini 4 Carbon and Claude Opus 5.5; text by the model of the prose step. Which model wrote the patch (the
  commit of 8 Dec) is not recorded in this lane (the commit names a tool, not a model); the comment does not need it.

## References

- PR: https://github.com/QubesOS/qubes-core-admin/pull/1007, head 5ba01b24ab92f134361ab7dab3862e8048f7c83d. The
  commit stays reachable there after closing.
- Scan benchmark and backup run (the link of fact 4), and the full restore run:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/965608b557758d3f4cb51a2fe4aedaa5e39251ba/proofs/QubesOS__qubes-core-admin__1007/README.md
- No issue is linked to the PR.

## The live body

Nobody has quoted the PR body, and nobody but the coverage bot has commented. Its two folds contain lab qube and
build names, which the description rules keep out of public text, folds included (D2.5, D6 row 8): `e2e-px2-a`,
`vm-e2e-px2-a-private`, `vm-e2e-px2-empty-private`, `px2base1007`, `px2pr1007`, `/var/tmp/e2e-px2/bk1007/`. No
host name, address or secret is in it. My recommendation: the judge maps these to role names in place (`work`,
`vm-work-private`, `vm-empty-private`, `main build`, `PR build`, `/var/tmp/backup-test/`) in one silent edit
before closing, and changes nothing else in the body.

## Before posting

Re-read #1007 and search QubesOS/qubes-issues for a user report about a slow scan before a backup. A maintainer
comment in favour of the change, or such a report, stops the closing (DECISION.md, last section).
