# qubes-app-linux-gpg-sign

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | C |
| Test | none; build with `make clean all`, then `printf data \| /etc/qubes-rpc/qubes.GpgArmorSign <FPR>` in a key qube |
| Lint | none in CI |
| Reuse | keep the `/* sanitize start */` and `/* sanitize end */` markers around the checks; `untrusted_arg` and `untrusted_uid` until validated |
| Fixtures | none |

Read at `main` 22cf7879463b (2026-11-21). Data: 31 commits in total (all but two by Demi Marie Obenour in Sep to Nov 2022, then marmarek's maintenance) and 1 PR (an AI-assisted README). There are no human PR descriptions or reviews here. PR and review norms come from the sibling split-gpg (same maintainer, same domain) and the family guide.

## 1. What it is

A minimal signing service for the key-holding qube: `qubes.GpgBinarySign`, `qubes.GpgArmorSign` and `qubes.GpgClearSign` are one C program (`qubes-gpg-signer.c`) installed under three names (`Makefile` `install`). The caller passes the 40-character key fingerprint as the qrexec argument, so dom0 policy can decide which qube may sign with which key. Data comes on stdin and the signature goes to stdout. It is the "simplicity and minimal attack surface" alternative to split-gpg (spec `%description`).

## 2. Code style

- One C file, C99 with GNU extensions (case ranges `'0' ... '9'`, `:95`), 4-space indentation, the opening brace of helper functions on its own line (`:33-34`, `:49-50`; `main` at `:55` keeps it on the same line), K&R for statements. Constants are an anonymous `enum` (`ARGUMENT_LENGTH = 40`, `BAD_ARG_EXIT_STATUS = 16`, `:28-31`), not `#define`.
- The only repository in the family that brackets validation with the coding-style markers `/* sanitize start */` and `/* sanitize end */` (`:75`, `:107`). Keep them around any change to the checks. Input is `untrusted_arg` and `untrusted_uid` until the loop accepts only hex digits (upper-casing `a-f`); then `const char *const uid = untrusted_uid;` (`:106`).
- Errors: `errx(BAD_ARG_EXIT_STATUS, ...)` for bad input, quoting the argument (qrexec already limits it to printable characters, as the comment at `:60-61` says); `err(127, ...)` and `err(126, ...)` around `putenv` and `execvp`.
- gpg is started with a fixed argv (`:112-132`): no shell, `--batch --no-tty --disable-dirmngr --status-fd=2 --logger-file=/dev/null`, and the fingerprint with a trailing `!` so gpg uses exactly that key (`:86-91`). A new option is one more literal in that array, with a comment if it's not obvious.
- `qubes-gpg-sign-armor` (client-side sh) is not installed by any package (the spec `%files` lists only the three services), and it still calls a `qubes.GpgSign` service from the first prototype (`b903cad`). Don't base new work on it.

## 3. Tests and CI

- `.gitlab-ci.yml`: shared r4.3 templates only (package builds for Fedora, Debian, Ubuntu and Arch templates; install and repro jobs). No tests.
- Build exactly as packaged: `make clean all`. The flags (`Makefile`) include `-Wall -Wextra`, selected `-Werror=` classes (vla, array-bounds, format=2, implicit-function-declaration, int-conversion, ...), `-fstack-protector-all`, `-D_FORTIFY_SOURCE=2`, `-fsanitize=undefined -fsanitize-undefined-trap-on-error`, and `-z relro,-z now,-z noexecstack` for linking. New code builds with no warnings at all, since review (split-gpg) treats warnings as errors.
- Test by hand in a key qube: `printf data | /etc/qubes-rpc/qubes.GpgArmorSign <FPR>` should give a signature; a 39- or 41-character argument or a non-hex character should exit 16 with the documented message; a lowercase fingerprint should be accepted.

## 4. Packaging

- RPM `rpm_spec/gpg-sign.spec.in` (`qubes-gpg-sign`, `Requires: gnupg2`), Debian `debian/qubes-gpg-sign.install` (the three service paths), Arch `archlinux/PKGBUILD.in`. VM-only; dom0 policy is left to the user.
- The services are symlinks to `qubes.GpgBinarySign` (`c44478f` "Install service variants with symlinks instead of hardlinks"), and the program dispatches on `argv[0]` (`validate_argv0`, `:33`). A new variant needs a name there, a `ln -sf` in `install`, and entries in the spec `%files` and `debian/*.install`.
- `version` and `debian/changelog` are marmarek's (`version 1.0.0`).

## 5. Commits

- Whole history: subject median 25, p90 40 characters; 3% prefixed; 74% with a body.
- Demi's series shows the expected granularity: one idea per commit (`Sanitize out-of-place`, `Ensure non-executable stack`, `Print out the bad character, not the byte encoding it`, `Add quotes around argument`). marmarek's: `Install service variants with symlinks instead of hardlinks`, `ci: update to R4.3`.
- Follow the family norm in the family guide (imperative, capitalised, about 40 characters, a why-body, an issue line when one exists).

## 6. PR descriptions

- The one PR is the AI-assisted README ([#1](https://github.com/QubesOS/qubes-app-linux-gpg-sign/pull/1), 2 visible words), so there is no local norm. Write like split-gpg's merged PRs: median 23 words since Dec 2024, one or two sentences of why, an issue line, no headings.

## 7. What reviewers ask for

- No review threads exist. The same maintainers reviewing split-gpg ask for: the fix at the layer that owns it, no tightening that breaks existing callers, readable C (indices over pointer arithmetic), ASCII-only messages, and tests where the repository has them (split-gpg guide, section 7).

## 8. Avoid

- Passing anything but the validated fingerprint to gpg; adding options that read files or keyrings named by the caller.
- Dropping the trailing `!` or the hex-only loop; moving the checks outside the sanitize markers.
- Relaxing hardening flags in the `Makefile`; version or changelog edits.

## 9. Sources

- Code: `main` 22cf7879463b; line numbers refer to `qubes-gpg-signer.c` at that commit.
- Commits: whole history (31), data/commits-qubes-app-linux-gpg-sign.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-gpg-sign.jsonl, 1 PR).
