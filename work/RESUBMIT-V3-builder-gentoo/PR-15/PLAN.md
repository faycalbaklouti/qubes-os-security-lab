# Plan: rework of QubesOS/qubes-builder-gentoo#15 (code and text)

Problem: `prepare-chroot-base` runs `gpg --verify` on the clearsigned stage3 `.DIGESTS` and then reads hashes from the whole file, so a SHA512 line appended after the signature is trusted and a modified stage3 is extracted as root (QubesOS/qubes-issues#11386). The branch fixes it by parsing `gpg --decrypt` output, but Gemini models wrote that code, the one commit mixes four changes, and DemiMarie asked whether to use Sequoia; our reply asked her to choose, and she hasn't answered.

## The fix: options

A. Keep the current approach, written again: `gpg --output <tmp> --decrypt` on `.DIGESTS`, take the SHA512 line for `$STAGE_FILE` with an awk state machine, `sha512sum --strict -c`.
   For: doesn't change the design while her question is open. Against: +12/-4 with a temp file removed in three places; keeps the parsing that both answers we gave her drop.
B. Check the tarball against Gentoo's detached signature with gpg: fetch `<stage3>.asc` instead of `.DIGESTS`, run `gpg $GPG_OPTS --verify "$STAGE_FILE.asc" "$STAGE_FILE"`, delete the awk/sha512sum check.
   For: 2 changed and 4 deleted lines; the same form as the Portage check 30 lines below (line 83), the binhost check (line 132) and qubes-builder-archlinux `template_archlinux/00_prepare.sh:38`; nothing left to parse; works with the key file in the repository. Checked with gpg 2.4.4: the real `.asc` over a modified file gives `BAD signature` (rc 1); a Gentoo-clearsigned file, with or without appended lines, passed as the signature gives `not a detached signature` (rc 2).
   Against: it is one of the two options we offered her, taken before she answered; gpg still accepts the expired copy of the release key (same as `main`).
C. Move both checks to `sqv` (DemiMarie asked whether to use Sequoia).
   For: sqv rejects the expired key copy; qubes-builderv2 `verify-file` prefers sqv. Against: needs current keys in this repository and `sequoia-sqv` in qubes-builderv2's executor package lists (another repository and PR); she hasn't said she wants that cost.

Maintainers' preference, with evidence: fepitre wrote every line of this script and checks the Portage snapshot and the binhost index with a detached signature and `gpg --verify <sig> <file>` (lines 79-86, 130-135); the archlinux template builder does the same for its bootstrap tarball. Qubes' own fetch code prefers sqv (qubes-builderv2 `qubesbuilder/plugins/fetch/scripts/verify-file` lines 127-137), which is the case for C. No maintainer of this repository has commented.

Choice: B. It is the step both of our answers share (verify the tarball, drop the parsing) and it needs nothing outside this repository. Switching to `sqv` later also needs current keys and an executor package change. B leaves the handling of the expired key copy as it is on `main`.

## Scope

Kept, as its own commit: HTTPS for distfiles.gentoo.org, scheme only (`Makefile.gentoo` default and the default shown in its debug output, the script default, the snapshot listing URL). The issue names the plain-HTTP default as the on-path attacker's way in. Alternative: drop it as beyond the bug; I keep it because it is four lines in the same download path and has been in the PR since it was opened.
Dropped, each to a tracker note:
- Refusing `GENTOO_MIRROR` without a key: reverses fepitre's `b127cae` and `1527497`, which allowed unkeyed mirrors on purpose.
- The Portage snapshot regex: `main` fails at that download today for an unrelated reason (the listing gained `title=` attributes). Non-security, so a tracker note with the fix (user decision, 14 Dec). Alternative: a third commit, since a maintainer who builds the template hits it; rejected because it is a separate bug with its own cause.
- `${GENTOO_DISTFILES}` for the listing: changes behaviour for mirror users.

## Commits

1. `prepare-chroot-base: verify stage3 with its detached signature`, body with the reason and `Fixes QubesOS/qubes-issues#11386`.
2. `Use HTTPS for distfiles.gentoo.org`.
No test commits: the repository has no tests and CI only builds templates. Each commit: `bash -n`, shellcheck with no finding `main` lacks, the end-to-end arms.

## Verification (proof folder)

In qubes-builderv2's Fedora executor image under podman: stock, patched and reverted against a local web server with a dummy stage3 (forged `.DIGESTS`; `.asc` being the real Gentoo one, a Gentoo-clearsigned file, or missing); genuine files from the local server (the mirror case); the live stage3 from https://distfiles.gentoo.org; then Portage over HTTPS with the listing fix applied in the test only, and the rest of `prepare-chroot-base`.

## Text

Title: `prepare-chroot-base: verify stage3 with its detached signature [sec:low]` (kind and priority unchanged; SEC-KIND-XFAM confirmed `sec:low` on 14 Dec).
Body by `prose_writer.py` from FACTS.md: security grounds first, then cause, change and why this design (the Portage check's form); a bold Testing and verification fold of 3-5 sentences with the decisive lines; `Fixes`; the disclosure sentence.
Reply to DemiMarie: what changed in one sentence, then one direct question: does she still want both checks on `sqv`, given the key file and the qubes-builderv2 dependency. Alternative: no reply, the body alone; rejected because the force-push changes the design her question was about.

## Decision after round 1 (GPT 6.3 Astra; answers in round-1/RESPONSES.md)

- Fix: B, as planned.
- HTTPS: dropped to a tracker note. After the fix an on-path attacker can only replay an older signed stage3 or snapshot, and the build updates `@world` afterwards (`02_install_groups.sh` line 29). The PR is one commit: `prepare-chroot-base: verify the stage3 detached signature`.
- Dropped as planned, each a tracker note: the `GENTOO_MIRROR` refusal, the Portage snapshot regex, `${GENTOO_DISTFILES}` for the listing.
- Entry point: qubes-builderv2 `12fc331` template plugin, prep stage, `prepare-image` under `sudo env -i` with `TEMPLATE_ENV_WHITELIST`, then `01_install_core.sh` and `prepare-chroot-base`. The whitelist has no `GENTOO_DISTFILES`, so builds always use the plain-HTTP default.
- Regression criteria, each run in fresh cache and install directories with extraction recorded by marker files:
  1. `bash -n`, and `shellcheck` compared with `main`.
  2. `./qb` with `template prep` for `gentoo-minimal` (podman executor, image from builderv2's `fedora.Dockerfile` minus the Arch devtools step) on stock and on the revised tree, against the live distfiles.gentoo.org. The stage3 result and the Portage failure that `main` has today are recorded separately.
  3. Attack arms in the same image: `--add-host distfiles.gentoo.org:127.0.0.1` with a local HTTP server on port 80 (the on-path attacker), `01_install_core.sh` under the same `env -i` whitelist. Stock, revised and reverted run against a Gentoo-signed file with a hash appended as `.DIGESTS`. On the revised tree the `.asc` is missing, or the real Gentoo `.asc`, or a Gentoo-clearsigned file.
  4. A configured mirror: `GENTOO_DISTFILES` set to a public Gentoo mirror (direct run, since builderv2 can't set it).
- No run with modified code counts as proof of the submitted tree.
- Reply: one factual update, the change and why GnuPG stays, no repeated question, then the comment disclosure.

## Decision after shape round 1 (Gemini 4 Neon; answers in shape/round-1/RESPONSES.md)

The stage3 file name comes from the unverified stage3 list, so the gpg line passes full paths, `"${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"`, as the tar line does. Without them a list naming the stage3 `-h` or `--help` turns the check into gpg's help output (exit 0). `pushd`/`popd` go too. One more sentence in the commit message says why. The diff is now +2/-8. Next: shape round 2 on tree `b6937a1`.

## Found while verifying (VERIFY-SUMMARY.md)

In a new builderv2 Fedora executor container, gpg 2.4 creates root's home with `use-keyboxd` on the key import and then ignores `--keyring`, so the stage3 check fails for every stage3, on `main` and with the fix. The bypass therefore needs a build where the check works at all: root's GnuPG home existing before the build, or a gpg without the keyboxd default (Ubuntu's, where QubesOS/qubes-issues#11386 was reproduced). This is a separate, fail-closed, non-security bug: a tracker note, not part of this PR. The security grounds in the text state the precondition, and the tag stays `[sec:low]`.
