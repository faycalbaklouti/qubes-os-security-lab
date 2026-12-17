# PLAN: SPLIT-GPG-11398-PR (QubesOS/qubes-app-linux-split-gpg)

Problem. A client qube allowed to use a classic Split GPG backend can send `--trusted-key KEYID`.
GnuPG then stores that key as ultimately trusted in the backend's `trustdb.gpg`, so later requests
from every client report `TRUST_ULTIMATE` for that key's signatures (shown live on 4.3.2,
qubes-issues#11398). The option is allowed only because sops passes it on every encryption (d1b3dff, 2020).

Owner note (C1.2). (1) Owner: `gpg_allowed_options[]` in `src/gpg-common.h`, enforced by
`parse_options()` in gpg-server inside the backend (the client runs the same check first).
(2) Existing pieces: the allow-list, and the per-option `case` arms of `gpg-client-wrapper`, which
already map or drop options for tools (`--command-fd` for reprepro, `--log-file`, `--sign-with`, `--quiet`).
(3) Siblings: `--always-trust` and `--trust-model always` are allowed and store nothing.
(4) Places changed: `src/gpg-common.h` (one line out of the allow-list); `gpg-client-wrapper` (drop
`--trusted-key` from the pass-through arm, add one arm that sends `--always-trust` instead); tests in
`tests/splitgpg/tests.py` in their own commit. Base: main 7cf7339 (2.0.89), reproduced there on 12 Dec.

## Options

A. Refuse `--trusted-key` in the allow-list; the wrapper sends `--always-trust` in its place.
   sops: encryption through the wrapper keeps working (checked on GnuPG 2.4.4: batch encryption to a
   key that isn't valid fails without a trust option, works with `--always-trust`, and the key's
   validity stays `-`), and sops recipients are no longer left ultimately trusted in the backend.
   Direct `qubes-gpg-client --trusted-key` gets "Forbidden option: --trusted-key". A verify through
   the wrapper with `--trusted-key` now gets no `TRUST_` status line (fails closed) instead of
   `TRUST_ULTIMATE`. Mixed versions: new wrapper + old backend works (`--always-trust` has always been
   allowed); old wrapper + new backend makes sops fail with "Forbidden option" until the client's
   template is updated.
B. Refuse it and let the wrapper drop it, exactly like `--command-fd`. sops then fails with
   "Unusable public key" for every recipient the backend doesn't consider valid (team keys). Breaks
   the use case d1b3dff was added for.
C. Keep accepting it, and neutralise it in gpg-server (rewrite to `--trust-model always`, or run gpg
   on a copy of the trustdb). Old wrappers keep working, but gpg-server would start rewriting client
   options (today it only validates them and prepends fixed options), with new code at the boundary.
D. Also limit `--trust-model` to always/direct/auto (second commit of the tracker patch). The other
   models can switch the model stored in `trustdb.gpg` (classic/pgp) or create `tofu.db`, but no
   model marks a key as trusted, nothing of it was shown live, and clients that pass
   `--trust-model pgp` explicitly would break.

## What the maintainers would pick, with evidence

- 3c52800 "Disallow --command-fd" (Demi Marie Obenour, merged by marmarek in 2.0.63, the QSB-084
  release): one line out of `gpg_allowed_options[]`, the option kept in `gpg_long_options[]` so the
  error says "Forbidden option", and a wrapper arm with a comment for the tool that used it. That
  is option A's shape.
- The repository guide: the allow-list is the layer that decides (#107, #4); wrapper arms only map
  options for tools (`--log-file` -> `--logger-fd`, `--sign-with` -> `-u`).
- QSB-084 lists "corrupt the `trustdb` file in a backend qube" in its impact, so a client changing
  the backend's trust is a security issue in this project's own terms ([sec:low] stays).
- Mixed versions are the most common objection (#90); A keeps new clients working with old
  backends, and the old-wrapper case is the same trade-off 3c52800 made for reprepro. C avoids it
  only by adding option rewriting to the server.
- "Tightening that brings little gets dropped" and one problem per PR (guide sections 7-8, C1.6,
  C3.3): D goes to a tracker note, not into this PR.

## Tests (own commit, after the fix: both fail on main)

Two `TC_00_Direct` tests with one small helper that imports a frontend-made key into the backend
without ownertrust: (1) `qubes-gpg-client --trusted-key ID -k` fails with "Forbidden option" and
the backend's gpg still doesn't show the key as ultimately trusted; (2) the exact sops command line
through `qubes-gpg-client-wrapper` encrypts (the frontend decrypts it) and leaves the backend's trust
unchanged. Three arms with the built package: main (fail), fix (pass), fix reverted (fail).

## Proof

Bare-metal Qubes OS 4.3.2 (aws3, aws4 and e2e1 don't answer, so no private lab). RPMs built with
`rpm_spec/gpg-split.spec.in` in a fedora:44 container for stock 7cf7339, the fix, and the fix
reverted; installed in a throwaway clone of fedora-44-xfce. Scenario in own qubes (vault, client A,
client B, own policy file): B verifies, A sends `--trusted-key`, B verifies again; an unpatched
client binary against the patched backend; normal use: sign and verify, encrypt and decrypt to own
and to a third-party key, `git commit -S`, one sops round trip. Integration tests under
`/root/e2e/LOCK` with qubesd stopped (as PERF-855-BEN did), logged in SWAP.log.

## Decision (after council round 1)

Option A, narrowed after GPT 6.3 Astra's round-1 critique (RESPONSES.md in COUNCIL round-1):
`--trusted-key` leaves `gpg_allowed_options[]`; `gpg-client-wrapper` replaces it with `--always-trust`
only when the request encrypts (sops) and refuses it for other commands, the way `check_charset` accepts
only what it can honour (#61) and #118 allows `--ignore-time-conflict` only with `--verify`. D (limit
`--trust-model`) becomes a tracker note. The proof adds both mixed-version sops runs and a logging shim
that shows sops reaching the wrapper; the integration suite runs in a private lab if one answers, else on
bare metal under `/root/e2e/LOCK` as BRIEF.md allows.

Round 2 (patch, GPT 6.3 Astra) blocked again on the mapping widening trust for multi-recipient callers; answered
(rejected with evidence) and the tests changed to compare validity and ownertrust. Round 3 (shape on tree
`dc7edf09`, GPT 6.3 Astra) said shrink: keep only the allow-list line (option B). That was the last round, so the
choice between A (this tree, recommended) and B is held for the orchestrator (round-3 RESPONSES.md).

Round 4 (shape on the same tree, granted after the orchestrator chose A on 17 Dec 14:36Z) said shrink again, with the
same two points. Held, with B (the shrink, recommended: the sops change stated in the PR and the question put to the
maintainer) and C (map only when the request encrypts to one recipient that matches the trusted key) in SUMMARY.md.

## Final choice (orchestrator, 17 Dec, after round 4)

Option B. `--trusted-key` leaves `gpg_allowed_options[]` (one line in `src/gpg-common.h`), the wrapper stays as on
main, and test_091 goes; test_090 stays in its own commit. The orchestrator's reasons: it is the one-line fix in the
layer the maintainers send people to (#4, #107), it answers the blocking points of shape rounds 3 and 4, and it carries
no wrapper logic that changes trust for requests naming other recipients. The PR text states that sops encryption
through the wrapper fails with "Forbidden option: --trusted-key" once the update reaches either side, that decryption
keeps working, and that keys left ultimately trusted by earlier requests stay so until the backend resets them. It asks
the maintainer directly whether the wrapper should keep sops encryption working (option A's mapping, with its
multi-recipient limit, or option C). Shape round 5 judges the new tree (GRANT-ROUND-5).
