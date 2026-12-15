# Facts for the text of unman/shaker#37 (code kept, new commit message, 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (commit `77d9a2510e431b862619cef1e1c30dd7d67adc21`, tree `a01e116d5559090dd364cc82c81855f51ef7b334`), the proof pages and their logs, and the repository at `main` `963a9925`. The thread was read at 15:25 UTC: open, no comment, no review.

Each line is one fact with a suggested place: V visible, F fold, P proof page only, X drop. The letter in brackets is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference. Write the body again from these facts (D2.9): don't edit the old body, which names lab qubes (`e2e-k1b-gh`, `e2e-k1b2-ghtpl`) in its folds and says both formulas create Fedora 43 templates (qubes-doc clones `fedora-42`).

## Proof pages

- P2, new: PROOF_URL (the publisher replaces this with the permalink of `proofs/unman__shaker__gh-signing-key-fedora-42-43/README.md`). The live run on clones of `fedora-42` and `fedora-43-minimal`, and the container checks on Fedora 42, 43 and 44.
- P1, 12 Dec, Fedora 44 qubes on bare metal: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0b44445409c57751f380ec0a5dd11177873c169b/proofs/unman__shaker__gh-signing-key/README.md

Use P2 as the one proof link in the visible text.

## The change as it is now

- Commit `77d9a251` on `main` `963a992`, tree `a01e116d`, unsigned in the bundle (the judge signs). Same tree as the PR head `8958e893`; only the commit message is new.
- Diff against `main`: 4 files, `+160/-108`. In both formulas `gh.asc` becomes GitHub's keyring file and the `gpgkey` line of `gh-cli.repo` points at it. Both files are then byte-identical to what GitHub publishes: `gh.asc` sha256 `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` = https://cli.github.com/packages/githubcli-archive-keyring.asc, `gh-cli.repo` sha256 `29481151c94b18968d47dc5987c7ccc9c663a94fb819cc1cc9385b5d2f5d3a93` = https://cli.github.com/packages/rpm/gh-cli.repo (both fetched 15 Dec).
- Commit subject: "Doc, Qubes-builder - update GitHub CLI signing key". The PR title is that subject plus `[bug:mid]`. Commit message: `PR-37/commit-msg.txt`.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | Applying `qubes-doc.install` or `qubes-builder.install` fails: dnf rejects the GitHub CLI package with `Transaction failed: Signature verification failed.`, and nothing from the state's package list gets installed. | V [S] | P1 result table; P2 |
| 2 | That happens for everyone who uses either formula: the `3isec-qubes-doc` and `3isec-qubes-builder` packages run these states when they are installed, on templates cloned from `fedora-42` (qubes-doc) and `fedora-43-minimal` (qubes-builder). | V [S] | `qubes-doc.spec`, `qubes-builder.spec` `%post`; `clone.sls` of both |
| 3 | The bundled `gh.asc` holds only GitHub CLI key `23F3D4EA75716059`, which expired on 2026-09-05. GitHub signs current gh packages (2.107.0 on 15 Dec) with key `5612B36462313325`, created 2026-04-07. | V [C] | P1 key table; `gpg --show-keys` in P2 |
| 4 | The `gpgkey` line of `gh-cli.repo` names the same expired key on keyserver.ubuntu.com, so dnf's own key import fails too: "Import of the key didn't help, wrong key?" | V [C] | P2 container logs (`main-noimport`) |
| 5 | The change replaces `gh.asc` with GitHub's keyring file and points `gpgkey` at the same URL, in both formulas. Both files are then exactly the ones GitHub publishes, which a reviewer can check with one sha256 each (fact under "The change"). | V [W] | the diff |
| 6 | The formula took the same approach when gh was added: https://github.com/unman/shaker/commit/7223795 shipped GitHub's `gh-cli.repo` and the key next to it. Today GitHub's file differs from main's only in the `gpgkey` line. | F or one clause [W] | `diff` of 15 Dec |
| 7 | GitHub's keyring file still carries the expired key next to the new one, so `rpm --import` prints a warning about the expired certificate and exits 0. | F | P2 logs |
| 8 | Both hunks matter: with the formula's `rpm --import` the new `gh.asc` is enough, but when the key isn't in the rpm database dnf uses the `gpgkey` line, which on main still names the expired key. | F [W] | P2 `pr-noimport`, `main-noimport` |
| 9 | LIVE RESULT, filled in after the template run (see "Verification"). | V [T] | P2 |
| 10 | The two failures Salt still reports after the change are names, not the key: `pacman-key` (qubes-builder) is a command in the `pacman` package on every Fedora release, and on Fedora 44 `nodejs` (qubes-doc) is only a provide of `nodejs22`. dnf installs both; Salt checks by package name. On `fedora-42`, the qubes-doc template, `nodejs` is a package name. | V [L], one sentence | P2; `logs/package-names.txt` |
| 11 | Not run: the formulas' `create` and `clone` states (the run cloned the templates the same way), Salt's caching-proxy branch (it rewrites only `baseurl` and `metalink` lines, so it doesn't touch the key), Whonix or other templates. | F [L] | `install.sls`; P2 |
| 12 | No issue reported this; it showed up when the formulas were applied. | X | |
| 13 | How the 12 Dec run reached the network (a SOCKS proxy on a host without NetVM). | X (P1 only) | P1 |

## Verification (fill in from the live template run)

- Live, Qubes OS 4.3.2 (lab with network, updates through the Qubes update proxy), 15 Dec: templates `fedora-42` (`4.3.0-202512180242`) and `fedora-43-minimal` (`4.3.0-202605241507`) from the Qubes template repository; per arm a fresh clone, as the formulas' `clone.sls` makes `template-qubes-doc` and `template-qubes-builder`; `/srv/salt/qubes-doc` and `/srv/salt/qubes-builder` from the RPMs built from main and from the PR; `qubesctl --skip-dom0 --targets=<clone> state.apply qubes-doc.install` and `qubes-builder.install`. Results: TO FILL.
- Containers, 15 Dec, Fedora 42 (rpm 4.20.1), 43 (rpm 6.0.2) and 44 (rpm 6.0.2): the formula's two steps (`rpm --import`, then `dnf install gh`). Main and the reverted files fail on all three; the PR installs gh 2.107.0 on all three, with and without the import step. (F)
- The RPMs built from `qubes-doc.spec` and `qubes-builder.spec` carry these exact files (sha256 equal to the tree). (F)
- 12 Dec, P1: Fedora 44 qubes on bare-metal Qubes OS 4.3.2; main fails, the PR installs gh 2.107.0, for both formulas. (F or link)

## Trailer facts

- No `Fixes` line: no issue exists.
- Models (from the records; the judge writes the line): finding: not recorded; verification: the 12 Dec runs by sessions the records don't name, this lane's runs of 15 Dec by Claude Opus 5.5, and the reviews of tracker advisory 56 by Claude Fable 5.2 and Gemini 4 Carbon (RESUBMIT-ATTRIB); patch: commit 8958e893 by a session the records don't name, written again from main by Claude Opus 5.5 on 15 Dec with an identical tree; review: GPT 6.3 Astra and Gemini 4 Neon (council rounds 1 to 3; Gemini 4 Carbon timed out in round 1); text: the prose step.
- `Written with AI assistance.` is not required by unman/shaker's policy, but our rule puts the `Models used:` line on every PR.
