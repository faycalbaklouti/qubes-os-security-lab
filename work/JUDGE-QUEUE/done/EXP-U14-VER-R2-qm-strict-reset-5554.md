# EXP-U14-VER-R2-qm-strict-reset-5554: done (judge JQ-EXP-U14-VER-R2, 2026-12-14T07:23:30Z)

Posted QubesOS/qubes-manager#487: https://github.com/QubesOS/qubes-manager/pull/487
Title: settings: show and clear the PCI no-strict-reset option [bug:low]
Signed commit: 54f38f00efae626371c39906ca128df7223b0935 on faycalbaklouti/qubes-manager branch fix/settings-no-strict-reset-5554, base main 55a87fe7 (still the live main). GitHub shows it verified (valid). Author and committer are faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; the author date is kept from the lane commit b6776a10. Tree 262ec9fa is identical to the lane's tested commit, and the diff equals the lane patch. Only the subject changed, from 66 to 55 characters.
Status right after posting: policy/qubesos/code-signing success, policy/qubesos/maintainer-tag pending (normal), continuous-integration/pullrequest pending.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-manager__settings-pci-strict-reset-5554/README.md (tracker commit 8f6adc3bc93887fbf534cd75bd009f12bdb7ac54).

Priority [bug:low] and why: see judgements/QubesOS__qubes-manager__487.md in the judge lane dir. It is GUI-only, a niche option with a CLI that works, and no attacker is involved.

Duplicate decision: re-checked live right before posting. No PR in QubesOS/qubes-manager mentions 5554; the only "strict reset" PR is #55 (2018, the original feature); the #5554 timeline has no linked PR; none of our earlier submissions covers it (qubes-issues#11357 is the core-side bug, closed). Pacing: our last new qubes-manager PRs (#485, #486) opened 2026-12-13 00:55 UTC, more than 24 h earlier. Our open qubes-manager PRs (#484, #485, #486) have no unanswered maintainer review. No invisiblethingslab.com steer since 2026-12-13 00:25 UTC.

What changed against the lane text: the table has two columns, the third run is a log link instead of a fold, sentences are split, and the subject is shorter. Verified through the API: the body matches the posted text exactly, the last line is "Written with AI assistance.", it renders 1 table, 3 folds and 2 images, and both image URLs return the PNGs.
