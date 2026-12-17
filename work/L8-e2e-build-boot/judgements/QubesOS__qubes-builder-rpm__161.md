# Clarity judgement: QubesOS/qubes-builder-rpm#161

Live PR checked 2026-12-12 (read-only GET): open, ready, head `5c45ce3`, base `0839bbf`, title `[low priority] template_rpm: use HTTPS, repo_gpgcheck=1, new Chrome key`. No comments, reviews or inline comments, so no maintainer-quoted text to preserve. Live body is the short original without traces; the planned body adds the e2e paragraph and two trace folds.

## Problems in the planned body

1. The first two lines describe the file contents, not what breaks. A maintainer's first question ("so what?") is answered only in paragraph 5: current Chrome RPMs fail signature verification with the bundled key, so users who enable the repo can't install Chrome.
2. Two "Tested" statements. The old "Tested in a Fedora 44 container (`dnf install google-chrome-stable` passes...)" sentence is superseded by the e2e run and contradicts it in form: the traces show `dnf download` + `rpmkeys --checksig`, not `dnf install`. Dropped; kept `bash -n`. The e2e run's environment isn't recorded as container or VM, so the final says "on Fedora 44" only.
3. The e2e paragraph is one 150-word sentence chain full of SHAs and backticks (stat soup). Replaced by a 3-row before/after table with the decisive verbatim results (`digests SIGNATURES NOT OK, rc=1` vs `digests signatures OK, rc=0`, `http://` vs `https://` + `repo_gpgcheck=1`). That's visible above the fold now.
4. Inaccurate key description: "a retired 2007 1024-bit DSA key lacking Google's current RSA-4096 subkeys". The trace shows the old file holds both the 2007 DSA key and Google's RSA-4096 key `7721F63BD38B4796`, missing only its two newest subkeys `FD533C07C264648F` and `1D09C015006FEAB8`. The diff drops the DSA block and adds those subkeys. Rewritten to match exactly.
5. Missing untested scope: the proof README's "Scope Not Covered" (no full `qb template all` template build) wasn't in the body. Added.
6. Unanswered question: both traces show `yumInstall: command not found` / `cleanup: command not found`, which looks like a failure. Added one sentence: the script ran outside the builder, and those lines are from the RPM Fusion steps, which this PR doesn't touch.
7. "repo_gpgcheck=0" in the planned text: the stock file has no `repo_gpgcheck` line (dnf default off). Final says "doesn't check the metadata signature" / "no `repo_gpgcheck`".
8. The fold summary said "After + regression", but there's no separate regression run (only the patched run). Renamed to "After". No regression claim made.

## Kept unchanged

Both trace blocks byte-identical (checked), both raw-log permalinks, proof README permalink at `be7ffed`, versions (dnf5 <public-ip>, rpm 6.0.2, gnupg2 2.4.9), base/head SHAs (in the table header), `Fixes QubesOS/qubes-issues#11385` (issue open, same topic), `Written with AI assistance.` as last line. KSM note from the proof README is left out: it's irrelevant to a signature check. No security impact claimed (verification fails closed), consistent with the `[low priority]` title.

Final body: 10,061 chars, 2/2 balanced `<details>`, no em dashes. About 14 lines of visible prose above the first fold.
