# qubes-app-yubikey

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Shell |
| Test | none; by hand in dom0 with the package installed |
| Lint | `shellcheck bin/yk-auth` |
| Reuse | follow `bin/yk-auth` |
| Fixtures | none |

Read at `main` da8f9e368261 (2024-08-18). Data: 25 PRs (Nov 2016 to Dec 2026, one of them ours) and 68 commits in total. There are no commits since 2024-12-14, so commit figures cover the whole history. Shared family rules are in the family guide.

## 1. What it is

A dom0 PAM helper (`qubes-yubikey-dom0`) that adds a YubiKey HMAC-SHA1 challenge-response or NitroKey3 HOTP check to the screen-locker and login password. `bin/yk-auth` runs in dom0 from `pam_exec` (`etc/pam.d/yubikey`). It asks the USB qube to query the key (`qvm-run -u root --nogui -p "$vm" "ykchalresp ..."`) and compares the response with the value computed locally from the secret in `/etc/qubes/yk-keys/`. Whatever comes back from the USB qube is untrusted, and a mistake here locks users out of dom0 or weakens the second factor.

## 2. Code style

- One bash script (`#!/bin/bash`, 98 lines) plus config templates in `etc/qubes/yk-keys/` and the PAM snippet. Indentation is tabs (55 tab-indented lines; a few space-indented lines remain); follow the surrounding block.
- `shellcheck bin/yk-auth` is clean on `main` (shellcheck 0.9.0). CI enforces it; marmarek asked for it on [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22) ("Please run shellcheck on the script").
- Lines stay at about 80 columns ([#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22): "Please don't unfold long lines, they should be (approximately) 80 chars max").
- Config reading idiom: `$(cat $CONFIG_DIR/<file> | grep -v '^#' | tr -d '\n')`, with fallbacks to the old `yk-` file names for compatibility (`yk-auth:10-15`, `:42-48`). Keep accepting old names: renaming them "will break login for some users, which is not acceptable" (marmarek on [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22)).
- Secrets never go into variables that `set -x` would print. The password hash is computed in one pipeline, as the comment at `:17-18` explains.
- Comparisons use `test "x$a" = "x$b"`; the script's exit status is the PAM result.
- Bash features (substring indexing) are allowed because the shebang is bash (marmarek on [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22): "maybe simply change shebang at the top to `#!/bin/bash`").

## 3. Tests and CI

- `.gitlab-ci.yml`: `checks:shellcheck` (`shellcheck bin/yk-auth`) plus the shared r4.1 and r4.2 templates (dom0 package build and install). There are no r4.3 includes yet. No unit or integration tests exist.
- Test by hand in a dom0 with the package installed: the right response, a wrong response, a missing key or no USB qube, and the old config file names. Say which key model was used (the NitroKey3 PR author wrote they had no YubiKey to test with, [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22)).

## 4. Packaging

- RPM only: `rpm_spec/qubes-yubikey-dom0.spec.in` (`BuildArch: noarch`; `Requires: openssl, coreutils, util-linux`, and `xxd` or `vim-common` depending on the Fedora version, a conditional marmarek proposed on [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22)).
- Config migrations belong in spec scriptlets, not in runtime fallbacks to `.rpmsave` files. marmarek on [#23](https://github.com/QubesOS/qubes-app-yubikey/pull/23): "A better option would be a `%post` script in the spec file that migrates" it. His open [#24](https://github.com/QubesOS/qubes-app-yubikey/pull/24) does that with a post-trans script.
- `version` and the RPM changelog are the maintainer's (4 of 5 version commits since 2022; the fifth came with the NitroKey3 feature PR).

## 5. Commits

- Whole history (68 commits): subject median 20, p90 40 characters; 16% prefixed; 19% with a body.
- Maintainer style: `Fix handling newer PAM version`, `rpm: mark packages as noarch`, `ci: add shellcheck`. His [#24](https://github.com/QubesOS/qubes-app-yubikey/pull/24) body ends with `Fixes: 1554b94 "add NitroKey3 HOTP support"` (the commit it repairs).
- [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22) was merged with ten small commits (`fix dependencies`, `shellcheck`, `implement suggestions`). Treat that as an exception. Elsewhere in the family reviewers ask for fixups to be squashed (split-gpg2 [#11](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/11), pdf-converter [#39](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/39)).

## 6. PR descriptions

| Merged PRs (norm) | n | Visible words median / p75 |
|---|---|---|
| all | 21 | 3 / 23 |
| other humans | 4 | 45 / 80 |

- 33% empty, no headings, 5% bullets, no folds. Most merged PRs are tiny maintenance changes.
- Examples: [#16](https://github.com/QubesOS/qubes-app-yubikey/pull/16) (illikainen): reads the slot from a config file, one paragraph. [#14](https://github.com/QubesOS/qubes-app-yubikey/pull/14) (dramshackle): "this allows a yubikey configured for variable length input to still work". [#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22) (UndeadDevel): a feature PR with a short list of changes and an honest note on what wasn't tested.
- Closed unmerged: [#23](https://github.com/QubesOS/qubes-app-yubikey/pull/23) used `.rpmsave` files at runtime (the migration belongs in the spec), and [#13](https://github.com/QubesOS/qubes-app-yubikey/pull/13) was replaced by [#14](https://github.com/QubesOS/qubes-app-yubikey/pull/14) after marmarek asked to check the device documentation.

## 7. What reviewers ask for

- Compatibility for existing configurations, or users get locked out ([#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22), [#23](https://github.com/QubesOS/qubes-app-yubikey/pull/23)).
- shellcheck-clean code and lines of about 80 characters ([#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22)).
- Trustworthy dependencies: no pip-installed tools in the auth path without integrity checks ([#22](https://github.com/QubesOS/qubes-app-yubikey/pull/22): pip "has rather poor integrity validation").
- Hardware claims checked against vendor documentation ([#13](https://github.com/QubesOS/qubes-app-yubikey/pull/13): "can you check yubikey documentation about this limitation?").
- Names that describe the product or function ([#3](https://github.com/QubesOS/qubes-app-yubikey/pull/3): name the PAM file after the product, not the company).

## 8. Avoid

- Anything that can fail open: an empty response, an empty hash or an unreadable config must never lead to `exit 0`.
- Renaming or dropping config files without a migration.
- Printing secrets, keeping them in variables longer than needed, or passing them on command lines visible in `ps`.
- New dependencies without the Fedora-version conditionals the spec already uses.

## 9. Sources

- Code: `main` da8f9e368261; line numbers refer to `bin/yk-auth` at that commit. shellcheck baseline: data/shellcheck-baseline.json.
- Commits: whole history (68 commits), data/commits-qubes-app-yubikey.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-yubikey.jsonl, 25 PRs); data/prs-qubes-app-yubikey.csv.
