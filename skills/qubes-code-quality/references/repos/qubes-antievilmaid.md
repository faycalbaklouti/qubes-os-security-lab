# qubes-antievilmaid

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | Shell |
| Test | none in the repository; boot real hardware with a TPM and TXT |
| Lint | `cd sbin/ && shellcheck -s bash * ../etc/anti-evil-maid.conf`; `cd 90anti-evil-maid/ && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*` |
| Reuse | `sbin/anti-evil-maid-lib` (constants, `log()`, `getparams()`, the TPM 1.2 and 2.0 helpers); extend it instead of copying code into a script |
| Fixtures | none: test on hardware with a TPM and TXT |

This file also holds the rules shared by the Anti Evil Maid family: `qubes-antievilmaid`, `qubes-tpm-extra` and `qubes-trousers-changer`. Those two repositories have short files of their own that point here.

## 1. What it is

Anti Evil Maid (AEM): dom0 scripts, a dracut module and systemd units that seal a secret to TPM measurements of the boot (Intel TXT via tboot) and show it at boot, so the user can tell whether the boot chain was tampered with while the machine was out of sight. It supports TPM 1.2 and, since 2023, TPM 2.0 (`sbin/anti-evil-maid-lib-tpm1`, `-tpm2`). The attacker it defends against has physical access to the disk and the AEM device, so anything read from the boot media is attacker-controlled. The repository has had no commits since August 2024 (`c085d77`, `version 4.2.1`).

## 2. Code style

Read at `c085d77` (main, 21 Aug 2024).

- **Bash throughout.** Scripts use `#!/bin/bash` and strict mode: `set -euo pipefail` in `sbin/anti-evil-maid-install:2`, `-tpm-setup:2`, `90anti-evil-maid/anti-evil-maid-unseal:2`, with `-o errtrace` in `anti-evil-maid-seal:2` (adopted in `bec1954`, "Use `set -euo pipefail` in scripts where possible"). Bash features need a bash shebang in every script that sources the code: "Array are bash feature, please change shebang when using it." ([#47](https://github.com/QubesOS/qubes-antievilmaid/pull/47))
- **One shared library, split by TPM family.** `sbin/anti-evil-maid-lib` (sourced, no shebang) holds constants at the top (`LABEL_PREFIX=aem`, `AEM_DIR`, `CACHE_DIR`, lines 1-13), `log()` writing `${0##*/}: message` to stderr (lines 45-47), `getparams()` for the kernel command line (lines 28-39) and the `message` alias that goes to plymouth when it runs (lines 16-25). TPM-specific commands live in `anti-evil-maid-lib-tpm1` and `-tpm2` behind common function names, as a reviewer proposed instead of `case "$TPM_VERSION"` everywhere ([#42](https://github.com/QubesOS/qubes-antievilmaid/pull/42)). New code calls these helpers rather than adding parallel ones.
- **Names**: lowercase function names without separators (`getluksuuids`, `tpmsealdata`, `checksrkpass`), service-related ones prefixed `trousers_` (renamed from `tcsd_` in `00f820d`); 4-space indentation.
- **Quoting is deliberate**: some expansions are left unquoted so that an empty value gives no argument; "if no `-z` is intended, it should give no argument, not empty argument" ([#43](https://github.com/QubesOS/qubes-antievilmaid/pull/43)). shellcheck findings are fixed in code, and stale `# shellcheck disable=` lines get removed (`7e0d56d`); the remaining one documents a sourced variable (`anti-evil-maid-lib:8`).
- **Errors are not swallowed**: "The `|| true` will hide other errors too" ([#47](https://github.com/QubesOS/qubes-antievilmaid/pull/47)); clear a trap explicitly instead.
- **Boot media is hostile**: label and device handling assume an attacker who writes the AEM device, as in "Reinsert udevadm trigger/settle against duplicate label attacks" ([#11](https://github.com/QubesOS/qubes-antievilmaid/pull/11)). Keep the initramfs small and its dependencies few; pulling D-Bus into it was turned down ([#46](https://github.com/QubesOS/qubes-antievilmaid/pull/46)), and new tools need their size checked ([#42](https://github.com/QubesOS/qubes-antievilmaid/pull/42)).
- **README** is the user manual: plain text, `====` underlined headings, wrapped at 80 columns (5 of 437 lines are longer: two URLs, one command and two sentences from a 2021 contributor PR). Security advice in it is reviewed as strictly as code ([#38](https://github.com/QubesOS/qubes-antievilmaid/pull/38), [#26](https://github.com/QubesOS/qubes-antievilmaid/pull/26)).

## 3. Tests and CI

`.gitlab-ci.yml` runs one check job plus r4.2 and r4.3 dom0 RPM builds:

    cd sbin/ && shellcheck -s bash * ../etc/anti-evil-maid.conf
    cd ../90anti-evil-maid/ && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*

Both are clean on `c085d77` with shellcheck 0.11.0. There are no unit tests. Changes are tested by booting real hardware with a TPM and TXT: marmarek tested the TPM 2.0 series on his own machines and found failures there ([#42](https://github.com/QubesOS/qubes-antievilmaid/pull/42)), and wanted to test the TOTP rework himself before merging ([#20](https://github.com/QubesOS/qubes-antievilmaid/pull/20)). Say which TPM version and machine you tested on, and run both seal and unseal across a reboot.

## 4. Packaging

- `anti-evil-maid.spec.in` (dom0, noarch since `d47795c`) copies `sbin/`, `etc/`, `90anti-evil-maid/` and `systemd/` and lists every file in `%files`; a new file needs its `%files` line. `%post` regenerates the initramfs and `grub.cfg`. `%changelog` is `@CHANGELOG@` (`spec.in:88-89`).
- Family dependencies: `Requires: tpm-extra >= 4.0.0` and `trousers-changer >= 4.0.0`. A change that needs a new helper there lands first in that repository as a prerequisite PR that links the AEM PR (tpm-extra [#7](https://github.com/QubesOS/qubes-tpm-extra/pull/7), trousers-changer [#6](https://github.com/QubesOS/qubes-trousers-changer/pull/6)).
- `version` is bumped only by the maintainer (`version 4.2.1`).

## 5. Commits

No commits since 2024-12-14, so these numbers are all-time (357 non-merge commits since 2011; Rusty Bird 141, marmarek 57, Patrik Hagara 52, Sergii Dmytruk 40, Joanna Rutkowska 27). Since 2023 there are 46: Sergii Dmytruk 40 (the TPM 2.0 work), marmarek 6 (CI and versions).

| Measure | Value (all time) |
|---|---|
| Subject length, median / p90 | 42 / 62 |
| Prefix | 26 %: `README:`, `dracut:`, and script names shortened to `-unseal:`, `-install:`, `-seal:`; recent work is mostly unprefixed capitalised imperative (`Extract tpmsealdata() function`) |
| Body | 23 % |
| Trailers | `Signed-off-by:` 41 (40 from one company contributor); issue references in 12 commits (`Closes`/`Fixes QubesOS/qubes-issues#N`) |
| Signed (OpenPGP) | 283 of 357 |
| Size | 1 file and 8 lines median |

Large changes come as a series of small commits, one step each (13 `Extract ...` commits in the 18-commit [#47](https://github.com/QubesOS/qubes-antievilmaid/pull/47)): "Thank you for splitting it into separate commits, it made the review much easier." ([#43](https://github.com/QubesOS/qubes-antievilmaid/pull/43)). Intermediate commits may do nothing visible but must not break the existing feature ([#45](https://github.com/QubesOS/qubes-antievilmaid/pull/45)).

## 6. PR descriptions

All 49 PRs (Apr 2015 to Dec 2026): 37 merged human PRs, 10 closed, 1 open, 1 ours. None since Dec 2024.

| Merged human PRs | n | Visible words median | p75 | p90 |
|---|---|---|---|---|
| All | 37 | 11 | 28 | 68 |
| Contributors | 29 | 15 | 42 | 73 |

No heading, code block or fold in any of them. Examples:
- [#44](https://github.com/QubesOS/qubes-antievilmaid/pull/44): the failure, its cause, and the commit that introduced it ("Got broken in ee10eb9fc0012fe82e2cd24b0bae5cce355df60e.").
- [#18](https://github.com/QubesOS/qubes-antievilmaid/pull/18): starts from the error users see, "This fixes the error `AEM: (bogus?) root device found not encrypted!` when using LVM snapshots".
- [#47](https://github.com/QubesOS/qubes-antievilmaid/pull/47): a series that names what it prepares and what it builds on, "This is a preparation of existing code for introducing TPM2 support in #42".

Closed without merge: advice the maintainer judged unsafe (a BIOS downgrade, [#38](https://github.com/QubesOS/qubes-antievilmaid/pull/38)), a fix in the wrong place ([#21](https://github.com/QubesOS/qubes-antievilmaid/pull/21), fixed in `anti-evil-maid-install` instead), duplicates ([#35](https://github.com/QubesOS/qubes-antievilmaid/pull/35), [#36](https://github.com/QubesOS/qubes-antievilmaid/pull/36)) and text overtaken by README changes ([#23](https://github.com/QubesOS/qubes-antievilmaid/pull/23), [#24](https://github.com/QubesOS/qubes-antievilmaid/pull/24)).

## 7. What reviewers ask for

Reviewers: marmarek (41 reviews and comments), Rusty Bird (28), Sergii Dmytruk (15), Patrik Hagara (7), and 3mdeb engineers on the TPM 2.0 work.

- **Shell correctness**: bash shebang for bash features, deliberate quoting, no error-hiding `|| true`, a test that `set -u` didn't break anything ([#47](https://github.com/QubesOS/qubes-antievilmaid/pull/47), [#43](https://github.com/QubesOS/qubes-antievilmaid/pull/43)).
- **Reviewable series that never break the feature**: "I'm okay with intermediate changes not having value on their own, as long as they don't break existing functionality." ([#45](https://github.com/QubesOS/qubes-antievilmaid/pull/45), [#43](https://github.com/QubesOS/qubes-antievilmaid/pull/43))
- **Fix the tool that has the bug**: "IMO this is a bug in `anti-evil-maid-install`" ([#21](https://github.com/QubesOS/qubes-antievilmaid/pull/21), [#25](https://github.com/QubesOS/qubes-antievilmaid/pull/25)).
- **Small initramfs, few dependencies** ([#46](https://github.com/QubesOS/qubes-antievilmaid/pull/46), [#42](https://github.com/QubesOS/qubes-antievilmaid/pull/42)).
- **Honest security framing in docs**: AEM trades trusting the TPM for detecting tampering of `/boot`; say that rather than claiming more ([#26](https://github.com/QubesOS/qubes-antievilmaid/pull/26), [#38](https://github.com/QubesOS/qubes-antievilmaid/pull/38)).
- **Only link files the project may redistribute or point to** (SINIT modules, [#37](https://github.com/QubesOS/qubes-antievilmaid/pull/37)).

## 8. Avoid

- Bashisms under `#!/bin/sh`, new `shellcheck disable=` lines, `|| true` or `2>/dev/null` that hide real failures.
- TPM-version `case` branches scattered through scripts; put them in `anti-evil-maid-lib-tpm1`/`-tpm2`.
- Trusting labels, file names or contents read from the AEM device or `/boot`.
- Large new initramfs dependencies, or a series whose middle commits break sealing or unsealing.
- Claims tested only in a VM without TPM and TXT; say what hardware was used.
- Bumping `version`.

## 9. Sources

- Code and history: https://github.com/QubesOS/qubes-antievilmaid at `c085d776c499618cffbb4de062a43c39dd85920d`.
- shellcheck 0.11.0 with the two CI commands above, run on `c085d77`.
