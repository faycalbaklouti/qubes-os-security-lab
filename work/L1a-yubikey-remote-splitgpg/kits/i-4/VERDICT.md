# i-4 qubes-app-linux-split-gpg: client can poison the backend's trustdb with --trusted-key

Recommendation: SUBMIT (qubes-issues bug + PR to QubesOS/qubes-app-linux-split-gpg, one commit). `[low priority]` tag: no in my opinion (cross-qube integrity break in a Qubes isolation tool; QSB-084 treated client-side trustdb corruption as in scope), but the setup is non-default, so the judge may reasonably add it.

## Facts
- Upstream `main` = `7cf73390709f547cfa5065d74b3c7849183d10ae` ("version 2.0.89", 2026-12-07). `src/gpg-common.h` still lists `opt_trusted_key` (line 209) in `gpg_allowed_options`; `gpg-client-wrapper` passes `--trusted-key` through (line 275). Commits since the audit base (`9502b1c` OOB fix, `fc30cff` 2.0.88, test-only commits, `0a49c17`, `7cf7339`) do not touch the option filter.
- `--trust-model` has no value check upstream (the advisory's "src/gpg-common.c:434-444" refers to the patched tree). Restricting it (tracker commit 2/3) is a separate, weaker problem (it switches the stored model pgp/classic, tofu writes tofu.db) and is NOT in this kit, to keep one problem per PR. The header OOB (QSB04-OOB) is fixed upstream (`9502b1c`, HW42, PR #123).
- History/design: `--trusted-key` was allowed on purpose for sops (`d1b3dff` "Whitelist opts to get mozilla/sops compatibility", Abel Luck, PR #31, qubes-issues#5595, 2020). The PR keeps sops working through `qubes-gpg-client-wrapper` by sending `--always-trust` instead. Direct `qubes-gpg-client` callers that pass `--trusted-key` break; stated in the PR.
- Duplicates: none found (searched org:QubesOS for trusted-key, trustdb, trust-model; repo PRs up to #124). QSB-084 (2022) covered trustdb corruption via fd confusion, a different mechanism.
- Packages: qubes-gpg-split-dom0 2.0.87 in r4.3 current, 2.0.89 in current-testing (dom0 part only; the bug runs in the backend qube). R4.3 ships no `qubes.Gpg` policy (rpm_spec installs the `ask` rule only for fc <= 32).

## Threat model (plain)
- Attacker: a compromised qube that dom0 policy lets call `qubes.Gpg` on a backend (opt-in policy; the backend also shows a zenity prompt per client every 5 minutes by default).
- Gain: persistent ultimate validity for a key already in the backend's keyring, seen by every other client of that backend (cross-qube integrity). The attacker's own qube gains nothing it could not get with `--always-trust`, so it matters only when one backend serves clients of different trust.
- Precondition: the key must be in the backend keyring. If policy also allows `qubes.GpgImportKey` from the same client, it can import it itself (not tested here).
- Not shown: any key disclosure, code execution, or a live run between real qubes.
- Side effect for honest users: sops through the wrapper on main also leaves every sops recipient ultimately trusted for later requests (test_013 on main).

## Fix
`patch/0001-Disallow-trusted-key.patch` on `7cf7339` (commit `507bee83390aeafb390c1eec464878f2e55e2ace`, unsigned, author faycalbaklouti <133955468+...>): removes `opt_trusted_key` from the allowed list, maps `--trusted-key[=]X` to `--always-trust` in `gpg-client-wrapper`, adds `src/test_trust_options.py` and a `check` target in `src/Makefile`. Same code as tracker commit 1/3 (`patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch`), applied with `git am --whitespace=error`, with a shorter commit message and corrected author e-mail.

## Evidence (tier: harness with real GnuPG and the real gpg-server/gpg-client; not live)
- `logs/f41-before-after.log`, `logs/f41-before-full.log`: Fedora 41, GnuPG 2.4.5. main code + new test: 4/5 fail; test_010/011 show the later `--verify` from another client domain reports `TRUST_ULTIMATE`. Patched: 5/5 pass. `logs/f41-final-commit.log`: final commit 5/5.
- `logs/trixie-before-after.log`: Debian 13, GnuPG 2.4.7: same result.
- Build uses the project's `-Wall -Wextra -Werror`.
- Not run: the project's GUI integration tests in `tests/` (need Qubes), pylint/black on the new test file.
