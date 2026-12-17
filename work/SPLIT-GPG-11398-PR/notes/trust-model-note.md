# Tracker note: `--trust-model` from Split GPG clients (left out of the #11398 PR)

Status: not submitted. Kept here because the PR for QubesOS/qubes-issues#11398 changes only `--trusted-key`
(council round 1, option D rejected: one problem per PR, no demonstrated security impact).

What a client can do: `gpg_allowed_options[]` allows `--trust-model` with any value. In the earlier harness runs
(tracker `verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md`,
GnuPG 2.4.4, 30 Nov to 1 Dec 2026), `--trust-model classic` or `pgp` changed the trust model stored in the
backend's `trustdb.gpg` for later requests, and `--trust-model tofu` created a `tofu.db` in the backend
(GnuPG stores tofu as pgp, so it switches a backend whose owner chose classic to pgp).

What was not shown: no model made a key trusted for other clients, and none of it was run on Qubes OS. The
effect shown is a changed stored model (which only matters with trust signatures) and, for tofu, possibly lost
validity (fails closed). I haven't shown a persistent trust change of a key with any model other than
`--trusted-key`.

Fix that was tested in the harness: allow only `always`, `direct` and `auto` (tracker patch, second commit
`28c4b75`). It breaks clients that pass `--trust-model pgp` or `classic` explicitly, which is why it needs its
own decision (maintainers: "tightening that brings little gets dropped", repository guide section 7).
