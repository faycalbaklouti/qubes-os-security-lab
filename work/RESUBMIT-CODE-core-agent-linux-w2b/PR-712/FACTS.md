# Facts for the text of QubesOS/qubes-core-agent-linux#712 (revision of 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (commit `d2ff8498`, tree `a65edfa3`),
the proof folder and its logs. Nothing here comes from the body now on the PR.

Places: V visible, F fold, P proof folder only, X drop. Reasons for V: S symptom, C cause, W why this fix, T
verification, L limit, R reference. `<PROOF>` is `proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/` once the
judge has published it; in this lane it is `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/`.

## The change as it is now

- Commit `d2ff8498ad7b4d9099a693cff0e2caf6f9d463ab`, tree `a65edfa3e1f2797cc69a39ff010731d0e4d99625`, parent `main`
  `573c5c05`. It replaces the PR's only commit `ba4c3a6e`.
- Diff against `main`: 1 file, 27 insertions, in `archlinux/PKGBUILD.install`, inside `post_upgrade()`. The PR head
  has 4 files, 740 insertions, 1 deletion.
- Subject: "archlinux: stop trusting the published pacman master key". The PR title becomes that subject plus
  ` [sec:high]`; the tag stays as the judge set it on 14 Dec.
- Commit message: `PR-712/commit-msg.txt`. The last line is a bare `QubesOS/qubes-issues#11350`, because the issue
  also needs the builder fix (QubesOS/qubes-builder-archlinux#83). Its first sentence names `private-keys-v1.d`, so
  the PR text needs its own first sentence (D2.1) and opens with the security grounds (D4.1).

## Security grounds (D4.1), each slot from evidence

| Slot | Fact | Source |
|---|---|---|
| Attacker | Whoever controls one of the template's update mirrors. Also a qube based on the template, which can read the secret key from the root volume. | QSB-122 wording for mirrors; `<PROOF>/logs/live/arm-control.log` (key file visible below the ramfs) |
| Boundary | The template and every qube based on it: pacman installs the attacker's package as root. | issue #11350; builder comment on this key directory (arch-chroot-lite lines 22-24) |
| Precondition | A community Arch template built since qubes-builder-archlinux f077e5e (January 2021), its clones or standalones. Community templates are opt-in and have no QSB (marmarek on #11350). | issue #11350 and its comments |
| Shown | Qubes OS 4.3.2, the published template 202608190001: a repository signed with the key from the public template package was installed before the upgrade and refused after it, also after a second upgrade, a restart and in an app qube. | `<PROOF>` README, Result |

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | The templates trust a pacman master key whose secret part is in the public template package. | V [S] | issue #11350 |
| 2 | The key file sits on the root volume below the ramfs mounted on private-keys-v1.d, so a running template hides it and a bind mount shows it. | V [C] | `<PROOF>/logs/live/arm-control.log` (`key files on the root volume below it`) |
| 3 | The change, in the upgrade scriptlet of qubes-vm-core: for each key file found there, sign the keys of the installed keyrings with a master key that exists only in the ramfs, then delete the published key from the keyring and its file. | V [W] | diff |
| 4 | If signing fails, nothing is deleted, updates keep working, one line on stderr says so, and the next upgrade tries again. | V [W], one sentence | `<PROOF>/logs/container/` case 9 |
| 4a | It handles any key file found below the ramfs, not a list of the published fingerprints: a template built the same way by anyone else has the same exposure. The keys added by hand that the runs check stay valid because their signatures come from a master key the repair doesn't delete. | F, or V if asked | diff; shape round 6 (GPT 6.3 Astra) |
| 5 | Why here: qubes-vm-core owns the ramfs line that is meant to keep the key off the disk, and the scriptlet makes such one-time repairs inline. The ramfs test and the two pacman-key calls are those of `populate_keyring()` in qubes-meta-packages. | V [W], only if a maintainer asks | repository; qubes-meta-packages |
| 6 | Why not reset the keyring: it would also drop keys added by hand, and their repositories would stop working. | P, or V if asked | plan round 1 |
| 7 | Live result: the table below. | V [T] | `<PROOF>` README |
| 8 | Keys added by hand stay valid. | V [T], one clause | `<PROOF>/logs/live/arm-patched-hand.log`; container cases 6 and 11 |
| 9 | One transaction with archlinux-keyring works: its own `--populate` fails first ("There is no secret key available to sign with"), as on every published template; then the repair signs the new keyring's keys too. Afterwards 85 keys are valid instead of 83, and the published key is gone, also after a restart. | F | `<PROOF>/logs/live/arm-together.log` |
| 10 | A full `pacman -Syu` of the repaired template upgraded 308 packages and installed 30, exit status 0, every package verified by the repaired keyring; afterwards and after a restart the published key is still gone and the test package refused. Two earlier tries stopped at the database download (connect timeouts in the test lab) before any package changed. | F | `<PROOF>/logs/live/arm-full-upgrade.log` |
| 11 | A normal user can run `pacman-key -l` right after the upgrade, in the template and in an app qube (the trust database is current). | F | `<PROOF>/logs/live/arm-patched-nonroot.log`; container case 10 |
| 12 | The same container cases on the keyring of the R4.2 build 202309141139, with the R4.2 Qubes repository, give the same results: its Qubes repository key is in `qubesos-vm-trusted` and gets re-signed. No R4.2 template ran live. | F, one clause if asked | `<PROOF>/logs/container/cases-r4.2-on-this-commit.txt` |
| 13 | Built as shipped: Arch packages with makepkg from v4.3.48 plus the commit (pkgrel 5); control from v4.3.48 (pkgrel 1). main is 4.4.2 and needs qubes-vm-qrexec 4.4, which the R4.3 repositories don't carry (4.3.15 at most); PKGBUILD.install is the same on v4.3.48 and main, so the patched file is byte-identical in both trees. | V [T], a few words | `<PROOF>/logs/build/` |
| 14 | `./run-tests` and CI's shellcheck line pass on main and on the commit. | F | `<PROOF>/logs/ci/` |
| 15 | Limit: a system where only the key file was deleted by hand is not detected; a custom GPGDir is not handled. | V [L], one sentence | `<PROOF>` README |
| 16 | Limit: if signing works and deleting fails, each later upgrade in a new boot adds one more ramfs master key; this changes no trust. | P | DECISION.md |
| 16a | Limit, inferred and not tested: a key that was signed only with the published key itself, which is possible only with the ramfs unmounted (as during the template build), and that is in none of the installed keyrings probably loses its validity. Keys added in a running template are signed by another master key and stay valid (live arm, container cases 6 and 11). | P | gpg's trust model; shape round 6 (GPT 6.3 Astra) |
| 17 | New images are fixed in the builder: QubesOS/qubes-builder-archlinux#83 (ours, open). Each PR stands on its own. | V [R], one clause | builder PR |
| 18 | Test system: nested Qubes OS 4.3.2 lab with KSM on at the host. Only the release goes in the visible text (D2.5); the proof README states KSM. | X | log headers |
| 19 | Reference line: `Related to QubesOS/qubes-issues#11350`. | V [R] | commit message |
| 20 | Proof link: `<PROOF>` README, one link. | V [R] | - |

## One example (D1.3)

| Template | Key file on the root volume | Test package signed with the published key |
|---|---|---|
| published 202608190001, qubes-vm-core 4.3.48-1 | present | installed |
| after upgrading to qubes-vm-core with this commit | gone | refused: key unknown |
| after a second upgrade, a restart, and in an app qube | gone | refused |

## Folds

One fold per run from `<PROOF>/logs/live/`: control (`arm-control.log`), with the commit (`arm-patched.log`), control
again (`arm-control-again.log`), hand-added key (`arm-patched-hand.log`), normal user (`arm-patched-nonroot.log`), one
transaction (`arm-together.log`), full upgrade (`arm-full-upgrade.log`), and the container cases
(`<PROOF>/logs/container/`, both keyrings). The logs name qubes by role (arch-control, arch-patched5, arch-hand5,
arch-app).

## What the body on the PR says that no longer holds

Read in the snapshot of 11:00 UTC on 15 Dec (unchanged since the judge edit of 14 Dec, 14:45 UTC). Write the text
again from this list (D2.9).
- The 719-line program, the ALPM hook, `mode=000`, the eight fingerprints, the backup and rollback: all gone.
- The lab names `e2e-live-arch-keyring*` and the package version `4.4.2-99.2` belong to the old head.
- The security grounds paragraph added by a judge on 14 Dec stays in content; it matches the table above.
- The `Models used:` line is missing. Our comment of 11 Dec on QubesOS/qubes-issues#11350 also describes the old head;
  editing it is a separate judge decision (not in this item).

## Model record for the `Models used:` line

| Step | Model | Source |
|---|---|---|
| finding | unknown (the record names no session for it) | `RESUBMIT-ATTRIB/attribution.json`, entry for this PR |
| verification | Claude Fable 5.2 (container cases, packages and live arms before 22:05 UTC on 14 Dec); Claude Opus 5.5 (the live arms after that, pkgrel 4 and 5, the R4.2 container run) | this lane |
| patch | Claude Fable 5.2 (commit ca6cb7d9); Claude Opus 5.5 (the round-3 and round-4 changes, DECISION.md). The posted patch was by Gemini 4 Neon. | this lane; same entry |
| review | council RCALW2B-712: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; shape round 6: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (ship) | council record |
| text | the prose step. The body now on the PR is by Gemini 4 Carbon and Gemini 4 Neon, plus the judge's grounds paragraph. | same entry |

Suggested line: `Models used: verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5,
review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by <model>.`

## State of the thread

Hourly snapshot of 11:00 UTC on 15 Dec 2026: open, not a draft, head `ba4c3a6e`, base `main`, title ending `[sec:high]`.
No review and no comment by a person; the only comment is the Codecov bot's.
