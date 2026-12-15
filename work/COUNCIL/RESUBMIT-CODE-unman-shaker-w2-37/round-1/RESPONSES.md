# Responses, RESUBMIT-CODE-unman-shaker-w2-37, round 1 (plan)

Author: Claude Opus 5.5 (this lane; the writer gate replaced Claude Fable 5.2). Critics: GPT 6.3 Astra (valid, 3 blocking), Gemini 4 Neon (valid, 0 blocking), Gemini 4 Carbon (timeout after 900 s, no review: not done). The two valid critiques come from two families other than the author's.

Decision: code option A, as both valid critics chose. Commit message option 2 (Neon), not GPT's option 1; the reason is under GPT's CHOICE below.

`git diff --shortstat 963a992..HEAD`: before `4 files changed, 160 insertions(+), 108 deletions(-)` (8958e893), after the same (77d9a251, same tree a01e116d).

## GPT 6.3 Astra, blocking

1. Two install states still fail on Fedora 44 (`nodejs`, `pacman-key`). Accepted, fixed in the record: FACTS.md states it as a limitation and no text will say the states pass. New evidence (containers, 15 Dec, `logs/package-names.txt`): with the PR, every name in both package lists resolves on Fedora 42, 43 and 44 (`dnf --assumeno install`), but Salt checks the result by package name. `nodejs` is a package name on Fedora 42 and 43 and only a provide of `nodejs22` on Fedora 44. `pacman-key` is a command in `pacman` on every release. So the nodejs report is specific to Fedora 44, and pacman-key is an existing formula problem that the signature failure hides on main today. Out of scope: recorded in TRACKER-NOTES.md, not folded into this PR. The live run on the formulas' own templates (point 2) shows the result there.

2. Verification doesn't cover the shipped configurations. Accepted in part.
   - Packaged formulas: done. `qubes-doc.spec` and `qubes-builder.spec` built with rpmbuild on Fedora 44 from main, the PR and the revert; in each arm the packaged `gh.asc`, `gh-cli.repo` and `install.sls` are byte-identical to the tree files (`logs/rpm-payloads.txt`).
   - The formulas' own templates: running now on Qubes OS 4.3.2 (a lab with network): templates `fedora-42` and `fedora-43-minimal` from the Qubes template repository, a fresh clone per arm (as `template-qubes-doc` and `template-qubes-builder` are clones), `qubesctl --skip-dom0 --targets=<clone> state.apply qubes-doc.install` and `qubes-builder.install` with the packaged files of main and of the PR, through the real update proxy. The results go into the next round's context and FACTS.md.
   - Caching configuration: rejected, with evidence. Both `install.sls` files rewrite only lines matching `baseurl.*=.*https://` and `metalink.*=.*https://(.*)basearch` (`upstream-qubes-doc-install.sls`, lines 18-31). The patch changes the `gpgkey` line and the bundled key, which neither pattern matches. With caching on, the gh-cli baseurl goes through the cacher on main and with the PR alike; the cacher is a separate formula.

3. Reverted test missing. Accepted, done: Fedora 42, 43 and 44 containers with the files from `git revert` (both sha256 equal to main's) fail with the signature error on all three (`logs/container-matrix-20261215.log`, variant `reverted`). The live template run has a main and a PR arm; the reverted files are byte-identical to main's, so its main arm is also the reverted result.

## GPT 6.3 Astra, non-blocking

- Keep both copies: agreed. Each spec packages its own directory into its own RPM; sharing one copy would need a new package dependency (C3.2).
- Complete vendor keyring over D: agreed.
- Test A without a pre-imported key: done. With the formula's `rpm --import` step skipped, main's `gh-cli.repo` fails ("Import of the key didn't help, wrong key?") and the PR's installs gh 2.107.0 on Fedora 42, 43 and 44; dnf imports 0x62313325 from the keyring URL (variants `main-noimport`, `pr-noimport`).
- Leave `install.sls`, `Version` and `%changelog` alone: agreed.
- W4/T7 caching wording: accepted: "The caching rules rewrite `baseurl` and `metalink`, and neither matches `gpgkey`."
- S3/T7 fallback wording: accepted. After the formula's import step, Fedora 42 reports "Public key is not installed"; Fedora 43 and 44 fetch the old key again from the `gpgkey` URL and report "Import of the key didn't help, wrong key?". Without the import step all three report the latter.
- T1/W1 body leads with a file name: accepted. The body now opens "Installing gh fails in both formulas because the bundled key has expired."
- S6/T3 repeated file name: accepted, rewritten.
- Keep `[bug:mid]`: agreed, subject to the priority judge.
- Proof link, folded traces, "both templates use Fedora 43": accepted for FACTS.md (qubes-doc clones `fedora-42`, qubes-builder clones `fedora-43-minimal`). The published proof logs carry no host identifier. The 12 Dec proof README's sentence about Fedora 43 is noted for the docs lane in SUMMARY.md.

CHOICE (A, commit option 1): A accepted. Commit option 1 rejected. unman merges pull requests with merge commits that keep the contributor's commit as written (49ae740 "Merge pull request #21 from tlaurion/patch-1" carries f7d15a3 unchanged), so our subject lands in his history. None of the 318 commits on main (312 of them his) uses a `component:` prefix, and his key updates read "Syncthing - update signing key" (https://github.com/unman/shaker/commit/e3984da). C5.1 of the 14 Dec rules takes the subject's prefix and case from the repository's log, and this lane applies those rules to the open PRs. The tree stays a01e116d, so no review or proof is invalidated; the PR has no review and no comment (snapshot of 15 Dec 13:08 UTC). The cost is one force-push.

## Gemini 4 Neon, non-blocking

- a40fd44 mischaracterized: accepted. It changed the deb host and suite, not the key source. Corrected evidence: https://github.com/unman/shaker/commit/7223795 shipped `gh-cli.repo` as GitHub published it then, and today GitHub's file differs from main's only in the `gpgkey` line (`diff` of 15 Dec: line 6), so the PR brings the copy back in line. https://github.com/unman/shaker/commit/e3984da replaced a vendor keyring blob.
- Sibling and duplication analysis: accepted. `git grep` for `23F3D4EA75716059|cli.github.com|gh-cli|gh.asc|githubcli` on main finds only the four files and the `install.sls` states that use them. The two copies stay, as above. Option E (`gpgkey=file:///etc/pki/rpm-gpg/gh.asc`) rejected: the repo file would then differ from GitHub's file and from the maintainer's way of copying it, and the bundled key is imported before `pkg.installed` runs anyway. Option C would also leave caching templates with no import; it is rejected already.
- Commit body D0 points: accepted, body rewritten; `style-check --kind commit-msg --repo unman/shaker`: 0 failures, 0 warnings.
- Overstated failure scope: accepted (see GPT S3/T7 and blocking point 1).
- Lab identifiers: accepted. The published logs have no host line. The current PR body has lab qube names in its folds; FACTS.md tells the prose step to replace them with role names.
- PLAN D0 prose: PLAN.md is internal; the PR body is written from FACTS.md by the prose step.
- C0.2/C8 gate and signing checklist: accepted. Duplicates: no other issue or PR on unman/shaker covers the gh key (open PRs #36, #37, #38 are ours; the issue list has no report about gh, checked 15 Dec). C0.2: non-security, found by running the formulas, not reported by a user; the PR is already open, and this lane brings it in line as asked (the stop of 14 Dec applies to new submissions). C5.3-C5.5: author faycalbaklouti noreply, no co-author trailer, unsigned in the bundle; the judge signs the shape-reviewed tree and pushes with `--force-with-lease` against 8958e893.

CHOICE (A, option 2): matches the decision.

## Gemini 4 Carbon

Timed out after 900 s without a review: counted as not done.
