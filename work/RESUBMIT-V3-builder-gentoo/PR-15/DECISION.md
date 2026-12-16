# PR #15: decision

QubesOS/qubes-builder-gentoo#15, head `5c2610a7e874e20bcc5ab2759721cc1f8283ed2c` on `fix/gentoo-digests-gpg-decrypt`, base `main` at `c668a7141f33dcf48314ce69541f9b95260cad68` (read from the GitHub snapshot of 2026-12-16T03:03:15Z; `main` checked in a fresh clone at 03:36 UTC, unchanged since 2023-11-01). Open, not a draft, no review, no labels. Two comments: DemiMarie, 14 Dec 16:53 UTC, "Should Sequoia be used instead?"; ours, 14 Dec 19:20 UTC, which said yes and asked her to choose between moving both checks to `sqv` (new key file plus a qubes-builderv2 change) and keeping `gpg` on the stage3 detached signature. No answer since.

## Decision: rewrite

1. Provenance. RESUBMIT-ATTRIB/attribution.json (entry for this PR, updated by DEEP-ATTRIB) gives the patch to Gemini 4 Neon (0.667) and Gemini 4 Carbon (0.333), session "Expanding Qubes security lab and verification passes", 11 Dec. The force-push of 12 Dec 11:32 UTC (`bc829d15` to `5c2610a7`, the Portage regex) came from lane L8, whose messages are 99.8% Gemini 4 Carbon; the log row names no session. No Claude lane wrote any of it, so every line is written again here.
2. Scope. The one commit does four things and its message names two: HTTPS, `gpg --decrypt` parsing, a new refusal of `GENTOO_MIRROR` without a key, and a new Portage snapshot regex. One logical change per commit (C1.6) and nothing beyond the bug (C3.3).
3. Design. Both answers we offered DemiMarie verify the tarball against Gentoo's detached signature and drop the `.DIGESTS` parsing. The same function already verifies the Portage snapshot that way (`gpg $GPG_OPTS --verify "${PORTAGE_LATEST}.gpgsig" "${PORTAGE_LATEST}"`, line 83) and the binhost `Packages` file (line 132). The rewrite takes the option that needs nothing outside this repository; the `sqv` option stays a question to her (PLAN.md).

## Owner note (C1.2)

1. Owner: the stage3 block of `prepare-chroot-base` (lines 35-66 on `main`), which downloads the tarball and its signature file, checks them and extracts the tarball as root. The state the bug is about is "which bytes Gentoo signed"; with a detached signature, gpg's result covers the tarball itself.
2. Existing pattern: the Portage block's `wget ... "${PORTAGE_URL}"{,.gpgsig,.md5sum}` plus `gpg $GPG_OPTS --verify <sig> <file>` (lines 79, 83); the binhost block (lines 130-132); qubes-builder-archlinux `template_archlinux/00_prepare.sh` line 38 (`gpg --verify tarball.sig tarball`). Searched: `git grep -n -E 'gpg|DIGESTS|sha512sum|md5sum'` in the repository; `DIGESTS` and `sha512sum` occur only in lines 47-55.
3. Sibling entry points: the Portage snapshot and the binhost index both use a detached signature and no parsing.
4. Places this patch will change: `prepare-chroot-base` line 47 (the download) and lines 50-59 (the directory change, the check and the hash check).

Duplication count (C3.7): `gpg $GPG_OPTS --verify`: 3 places on base (stage3 `.DIGESTS` line 51, Portage line 83, binhost line 132), 3 on head (the stage3 call now takes the detached signature and the tarball, like the other two). Hash parsing (`awk`/`sha512sum`): 1 place on base, 0 on head. No logic added, so no second place does the same job.

## Dropped from the PR, each a tracker note

- Refusing `GENTOO_MIRROR` without `+<key>`. It reverses fepitre's own commits `b127cae` ("Allow GENTOO_MIRROR without signed 'Packages' file", 2020-10-16) and `1527497` ("Fix add of binhost without key", 2020-10-18). The comment above the block says even a keyed binhost is checked only once. It isn't needed for the stage3 bug, and it would stop builds that use an unkeyed mirror on purpose. Note: `tracker-notes/gentoo-mirror-without-key.md`.
- The Portage snapshot regex. `main` fails at the Portage download today: the snapshot listing now carries `title="..."` attributes, so `grep -o 'portage.*.tar.bz2">'` returns `portage-20261215.tar.bz2" title="portage-20261215.tar.bz2` (checked 16 Dec 03:44 UTC). That is a non-security functional bug with its own cause; under the user's decision of 14 Dec it goes to a tracker note with the one-line fix and its test. Note: `tracker-notes/portage-snapshot-listing.md`.
- `${GENTOO_DISTFILES}` for the snapshot listing. It changes where users with a mirror read the listing from.
- HTTPS for distfiles.gentoo.org, dropped after the plan round (round-1/RESPONSES.md, non-blocking point 2). With the fix, an on-path attacker can only replay an older Gentoo-signed stage3, and the build updates `@world` afterwards. Note: `tracker-notes/https-distfiles.md`.

Found while re-proving, also a tracker note: in a new qubes-builderv2 Fedora executor container the stage3 check fails for every stage3 on `main` and with the fix, because gpg 2.4 there switches to keyboxd and ignores `--keyring` (`tracker-notes/gpg-keyboxd-fresh-home.md`). It fails closed, it is a separate bug, and it is non-security, so it stays out of this PR. It narrows who can be attacked: the bypass needs a build where the stage3 check works at all (root's GnuPG home existing before the build, or a gpg without the keyboxd default such as Ubuntu's). FACTS.md states that precondition.

## Kept

- The stage3 fix, written again as the detached-signature check.

## Shape round 1: dash names (blocking, fixed)

The shape critic, Gemini 4 Neon, found that the first rewrite (tree `3d495b3`) passed bare file names to gpg after `pushd`. The stage3 name comes from line 6 of the stage3 list, which the build doesn't verify. A list naming the stage3 `-h` or `--help` made gpg print its help and exit 0, and the dummy tarball was extracted (lane logs D3 and D4). Outcome (a), fixed in the owner: the gpg line takes `"${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"`, the form of the tar line below it and of the archlinux sibling. `pushd`/`popd` are gone, since nothing in the block uses the working directory any more. The Portage name can't start with a dash: the `grep` that finds it requires a leading `portage`. On `main` the dash name is another route into the same bypass (log D1). Answers: `COUNCIL/RESUBMIT-V3-builder-gentoo-PR-15-shape/round-1/RESPONSES.md`.

## Commits and tests

One commit: `prepare-chroot-base: verify the stage3 detached signature` (`b13bab7`, tree `b6937a1adf93d5292b611e054cf9538627e04ef4`), ending `Fixes QubesOS/qubes-issues#11386`.

The repository has no unit tests and no lint job (`.gitlab-ci.yml` includes only the r4.1 Gentoo chroot and template-build jobs), so there are no test commits. The commit is checked with `bash -n`, `shellcheck` (9 findings on base, the same 9 on head) and the end-to-end arms in the proof folder.

## Size

`git diff --shortstat` against `main`: before (PR head `5c2610a`) `2 files changed, 13 insertions(+), 5 deletions(-)`; first rewrite (`5ef679a`/`e8f26a1`, tree `3d495b3`) `1 file changed, 2 insertions(+), 6 deletions(-)`; final (`b13bab7`) `1 file changed, 2 insertions(+), 8 deletions(-)`. The two extra lines are the deleted `pushd`/`popd`; no line was added.

## Where the brief was read as a suggestion

The brief's rule for Gemini-written code says to keep the behaviour, the tests and the commit layout. The behaviour kept is the one the PR exists for: a stage3 Gentoo didn't sign is not extracted. The mechanism changes for the reasons in point 3, and the commit layout changes because the old single commit held four changes.
