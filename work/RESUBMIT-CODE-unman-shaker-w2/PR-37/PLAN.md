# PLAN: unman/shaker#37, keep or rewrite (author: Claude Opus 5.5, 15 Dec 2026)

## Problem

Applying `qubes-doc.install` or `qubes-builder.install` fails at `pkg.installed`: dnf rejects `gh` with `Transaction failed: Signature verification failed`. The bundled `gh.asc` holds only GitHub CLI key `23F3D4EA75716059`, which expired on 2026-09-05. GitHub signs current `gh` packages with `5612B36462313325` (fingerprint `7F38 BBB5 9D06 4DBC B3D8 4D72 5612 B364 6231 3325`, created 2026-04-07, no expiry). `gh-cli.repo`'s `gpgkey` also points at the expired key, so dnf's own fallback import fails too ("Import of the key didn't help, wrong key?").

Owner of the state: the two vendor files each formula ships. `gh.asc` is imported by `install.sls`'s `rpm --import` state before `pkg.installed`, and `gh-cli.repo` is dnf's repo definition with the `gpgkey` fallback. Both formulas carry identical copies. Places this patch changes: those four files, nothing in `install.sls`.

## Options

A. Keep the PR: replace both `gh.asc` with GitHub's keyring https://cli.github.com/packages/githubcli-archive-keyring.asc (byte-identical, sha256 `cec6e9ed...`, re-fetched 15 Dec), and set `gpgkey` in both `gh-cli.repo` to the same URL. Both files then equal what GitHub publishes (`gh-cli.repo` sha256 `29481151...` = https://cli.github.com/packages/rpm/gh-cli.repo on 15 Dec). The diff is 4 files, +160/-108: 2 changed config lines, the rest key data.
B. Shrink to `gh.asc` only and leave `gpgkey` at the expired key. The container check below shows this is enough for the formula's own flow, because `rpm --import` runs before `pkg.installed` and imports the new key. But dnf's fallback then still points at a key that can't verify any current package, and the repo file is no longer GitHub's.
C. Drop the bundled key and the `rpm --import` state and rely on `gpgkey` alone. This changes the formula's design (a pinned key shipped in the package): beyond the bug.
D. Bundle only the new certificate (strip the expired one). The file is smaller, but no longer byte-identical to GitHub's, so a reviewer can't check it with one sha256.

Preference: A. Evidence: unman's own key updates replace the vendor key file, and with it the repo line that names the source. a40fd44 "i2p - update i2p.list and signing key" changed the keyring and the deb line together, and e3984da "Syncthing - update signing key" replaced the vendor keyring blob. His `gh-cli.repo` was GitHub's published file, and GitHub now publishes it with the new `gpgkey` line, so A keeps both files as exact copies of GitHub's. Left out on purpose: spec `Version`/`%changelog` (the maintainer bumps those, qubes-code-quality C2.8).

Re-derived from main `963a992` in this lane (edit tool for the two `gpgkey` lines, GitHub's keyring file copied into both formulas): tree `a01e116d5559090dd364cc82c81855f51ef7b334`, identical to the PR head `8958e893`.

## Options for the commit message

1. Keep commit `8958e893` ("qubes-builder, qubes-doc: update GitHub CLI signing key") and push nothing. style-check warns: "an unprefixed subject is a capitalized sentence".
2. Same tree, message in the repository's subject style, one force-push:

```
Doc, Qubes-builder - update GitHub CLI signing key

The bundled gh.asc only has GitHub CLI key 23F3D4EA75716059, which
expired on 2026-09-05. GitHub signs current gh packages with
5612B36462313325, so dnf rejects them and installing gh fails.

Replace gh.asc with https://cli.github.com/packages/githubcli-archive-keyring.asc
and point gpgkey in gh-cli.repo at the same URL, matching the
gh-cli.repo that GitHub publishes.
```

Evidence for the prefix: unman names these formulas "Doc - ..." (7223795 "Doc - include gh for GitHub CLI") and "Qubes-builder" (4907bb0), and writes key updates as "Syncthing - update signing key" (e3984da). The proposed message passes `style-check --kind commit-msg --repo unman/shaker` with 0 warnings. Trade-off: one force-push on a PR that has no review or comment yet (15 Dec). Preference: 2. The PR title becomes the new subject plus `[bug:mid]` in the prose step's body and title edit.

## Tests and proof

The repository has no CI and no unit tests (Salt formulas packaged by `qubes-doc.spec` and `qubes-builder.spec`). So the checks are:
- live, 12 Dec, Qubes OS 4.3.2 bare metal, on this exact tree, with Fedora 44 qubes: `qubesctl ... state.apply qubes-doc.install` and `qubes-builder.install` fail at `gh` on main; with the PR, `gh` 2.107.0 is installed (proof `proofs/unman__shaker__gh-signing-key`);
- this lane, 15 Dec, containers, the formula's two steps (`rpm --import /etc/pki/rpm-gpg/gh.asc`, then `dnf install gh`) on Fedora 42 (rpm 4.20.1, the base of `template-qubes-doc`), Fedora 43 (rpm 6.0.2, the base of `template-qubes-builder`) and Fedora 44. Main fails on all three. The PR imports `7f38bbb5...62313325` and installs gh 2.107.0 on all three. Option B's files also install on all three. Reverting the commit gives main's tree `4e788831`.

Must keep working: the caching-proxy branch of `install.sls` (it rewrites `baseurl` only, so it is unaffected); the formulas' other packages; `rpm --import` exit 0 (it warns about the expired certificate that GitHub's file still carries).

Diff size: `4 files changed, 160 insertions(+), 108 deletions(-)` before and after.

## Decision after round 1 (15 Dec 2026)

Code: option A, kept unchanged (tree a01e116d5559090dd364cc82c81855f51ef7b334). Commit message: option 2, reworded after the critics' D0 points (commit 77d9a251, same tree):

```
Doc, Qubes-builder - update GitHub CLI signing key

Installing gh fails in both formulas because the bundled key has
expired. gh.asc holds only GitHub CLI key 23F3D4EA75716059, which
expired on 2026-09-05. GitHub now signs gh packages with key
5612B36462313325, so dnf rejects them. The gpgkey line in
gh-cli.repo also names the expired key.

Ship the current GitHub CLI keyring as gh.asc and set gpgkey to its
URL, as the gh-cli.repo published by GitHub does:
https://cli.github.com/packages/githubcli-archive-keyring.asc
```

Corrected precedent: 7223795 copied the gh-cli.repo that GitHub published at the time; GitHub's file now differs from main's only in the gpgkey line. Evidence added in round 1: reverted arm and no-import fallback runs in Fedora 42, 43 and 44 containers; RPM payloads equal the tree files; every name in both package lists resolves on 42, 43 and 44 (the nodejs and pacman-key reports come from Salt's check by name, see TRACKER-NOTES.md); the live run on fresh clones of fedora-42 and fedora-43-minimal is in progress. Answers to every point: COUNCIL round-1/RESPONSES.md.
