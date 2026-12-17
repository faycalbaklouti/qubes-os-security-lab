# SPLIT-GPG-11398-PR lane notes

Model of this lane: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL=claude-opus-5-5), the writer gate's fallback while Fable 5.2 is constrained.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-17T01:11:57Z
guide read: qubes-app-linux-split-gpg 2026-12-17T01:12Z (references/repos/qubes-app-linux-split-gpg.md and families/apps.md)

## Duplicate search (2026-12-17 01:13Z)

- QubesOS/qubes-app-linux-split-gpg PRs (anonymous search, 1 call, 100 of 124 listed, newest first): none about `--trusted-key`, `--trust-model` or option filtering since #31 (sops, 2020); none by faycalbaklouti; no open PR.
- QubesOS/qubes-issues#11398 snapshot (taken 2026-12-17T00:35:51Z): `timelineItems` empty, no linked PR; one comment (DemiMarie, 14 Dec).
- Tracker docs/submissions.md: only the issue (#11398) for split-gpg v1.
- JUDGE-QUEUE items/claimed/done/held: no split-gpg v1 PR; EXP-U45 (qubes-ansible-collections split_gpg import ask) is a different repository and change.
Result: no duplicate.

## Base

upstream main 7cf73390709f547cfa5065d74b3c7849183d10ae (version 2.0.89), fetched 2026-12-17 01:14Z; same as the audited clone on the lab host.

## Owner note (C1.2)

1. Owner: `gpg_allowed_options[]` in `src/gpg-common.h`, enforced by `parse_options()` (`src/gpg-common.c`) in gpg-server, which runs in the backend qube; the client runs the same check first.
2. Existing helper: the allow-list itself; wrapper `case` arms that map or drop options (`--command-fd`, `--log-file`, `--sign-with`, `--quiet`).
3. Sibling entry points: `--always-trust` and `--trust-model always` are allowed and per request; `--command-fd` was removed the same way in 3c52800.
4. Places this patch will change: `src/gpg-common.h` (one line), `gpg-client-wrapper` (one arm out of the pass-through list, one new arm), `tests/splitgpg/tests.py` (own commit).

## Local GnuPG 2.4.4 checks (aws2, 2026-12-17 01:30Z, scratch/g.sh)

- `--trusted-key FPR -k` prints "key ... marked as ultimately trusted"; later plain `--verify` gives `TRUST_ULTIMATE 0 pgp` (twice), `--with-colons -k` validity `u`.
- `--always-trust --verify` prints GOODSIG and "WARNING: Using untrusted key!", no `TRUST_` line.
- Batch encryption to a key that isn't valid: exit 2 "Unusable public key"; with `--always-trust`: exit 0, validity stays `-`.
- sops main `pgp/keysource.go`: encrypt args `--no-default-recipient --yes --encrypt -a -r FPR --trusted-key <last 16 hex> --no-encrypt-to`; decrypt args `-d`.

## Lab availability (2026-12-17 01:20Z)

aws3, aws4, e2e1 (and their standing labs) time out on ssh; perf2bm and perf3bm (bare metal 4.3.2, KSM off) answer, both LOCKs free.
