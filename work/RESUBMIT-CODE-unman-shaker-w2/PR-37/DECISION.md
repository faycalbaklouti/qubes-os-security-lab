# unman/shaker#37: keep the code, rewrite the commit message

Decision: keep the code exactly as it is (tree `a01e116d5559090dd364cc82c81855f51ef7b334`) and replace the commit message with one in the repository's subject style. Queue kind `pr-revision`: one force-push of a commit with the same tree and a new message, then the body edit by the prose step. No reply: nobody asked for a change.

Written by Claude Opus 5.5 on 15 Dec 2026 (this lane; the writer gate replaced Claude Fable 5.2 while its access is constrained).

## State of the PR (15 Dec 2026, 15:25 UTC)

- https://github.com/unman/shaker/pull/37, open, head `8958e89375eba105636c5096f717fbc33a2aae80` on our fork's `gh-cli-signing-key`, base `main` `963a992539822518245dfb40533f909e33cac51e` (unchanged since 1 Nov; `git ls-remote` at 15:25 UTC).
- One commit, author and committer faycalbaklouti noreply, signed, no trailer. No review, no comment (snapshot of 13:08 UTC; the last update, 12 Dec 13:43, was ours).
- Our records: `docs/submissions.md` row 252; proof `proofs/unman__shaker__gh-signing-key` (12 Dec); `RESUBMIT-ATTRIB` names no patch author (an unrecorded session), so this lane wrote the change again from main and got the identical tree.

## Owner and duplication (C1.2, C3.7)

- Owner: the two vendor files each formula ships. `install.sls` copies `gh.asc` to `/etc/pki/rpm-gpg/` and imports it with `rpm --import` before `pkg.installed`; `gh-cli.repo` is dnf's definition of GitHub's repository, whose `gpgkey` line dnf uses when the signing key isn't in the rpm database.
- Places the patch changes: `qubes-doc/gh.asc`, `qubes-doc/gh-cli.repo`, `qubes-builder/gh.asc`, `qubes-builder/gh-cli.repo`. Nothing in `install.sls`.
- The two copies stay two: `qubes-doc.spec` and `qubes-builder.spec` each package their own directory into a separate RPM, so one shared copy would need a new package dependency (C3.2). `git grep` for the old key ID, `cli.github.com`, `gh-cli`, `gh.asc` and `githubcli` on main finds only these four files and the two `install.sls` states that use them.

## Why keep the code

- Both hunks are needed. The new `gh.asc` alone fixes the formula's own flow, because the import runs first. But the old `gpgkey` line still names the expired key, so whenever the key isn't already in the rpm database dnf fetches the expired key and fails ("Import of the key didn't help, wrong key?"). With the PR's `gh-cli.repo`, dnf imports the new key from GitHub's URL and installs gh. Shown on Fedora 42, 43 and 44 (`logs/container-matrix-20261215.log`, variants `main-noimport` and `pr-noimport`).
- It is the smallest change that fixes the symptom: two changed configuration lines plus GitHub's key file. No change to the states, no spec `Version` or `%changelog` (the maintainer's, C2.8).
- It follows the maintainer's own approach. https://github.com/unman/shaker/commit/7223795 added `gh-cli.repo` as GitHub published it and the key next to it. Today GitHub's file differs from main's only in the `gpgkey` line, and the PR makes both files byte-identical to GitHub's (sha256 checked on 15 Dec). unman updates other vendor keys by replacing the key file (https://github.com/unman/shaker/commit/e3984da).
- Rejected options (PLAN.md): only the key file (leaves a fallback that can't work), dropping the bundled key (changes the formula's design), only the new certificate (no longer checkable against GitHub's file with one checksum), `gpgkey` pointing at the local file (differs from GitHub's file and the maintainer's way of copying it).

## Why a new commit message

- unman merges pull requests with merge commits that keep the contributor's commit as written (49ae740 merged f7d15a3 unchanged), so our subject would land in his history.
- None of the 318 commits on main (312 of them his) uses a `component:` prefix; 241 read `<Component> - <summary>`, and his key updates read "Syncthing - update signing key" (e3984da). C5.1 takes the prefix and case from the repository's log. `style-check --kind commit-msg --repo unman/shaker`: old message 1 warning ("an unprefixed subject is a capitalized sentence"), new message 0 warnings.
- The cost is one force-push of the same tree on a PR without a review. GPT 6.3 Astra preferred keeping the published commit; Gemini 4 Neon preferred the new message. The repository's history decided (round-1 RESPONSES.md).

New subject: "Doc, Qubes-builder - update GitHub CLI signing key". The PR title becomes that subject plus `[bug:mid]`.

## Size (C3.1, C6.4)

`git diff --shortstat 963a992`: before `4 files changed, 160 insertions(+), 108 deletions(-)`, after the same. Changed non-test code lines: 2 (the `gpgkey` lines); the rest is key data. No tests in the repository.

## Scope note (C0.2)

Non-security. The failure was found by running the formulas, and no user reported it (unman/shaker issues checked 15 Dec). The PR was opened on 12 Dec; this lane brings it in line with the 14 Dec rules as asked. The stop on non-security submissions of 14 Dec applies to new items, so nothing new is opened. The two other name problems Salt reports (`pacman-key`, and `nodejs` on Fedora 44) are a separate tracker note (`../TRACKER-NOTES.md`), not part of this PR.
