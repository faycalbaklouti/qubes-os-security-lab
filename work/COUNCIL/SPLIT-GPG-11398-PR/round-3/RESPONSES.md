# Round 3 (shape) responses, SPLIT-GPG-11398-PR

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (the only valid critique). Verdict: shrink.
Reviewed tree: `dc7edf09085887e75792ad200c5e80270d8785ce` (591be64; fix a325bb7). `git diff --shortstat 7cf7339`:
3 files changed, 121 insertions(+), 2 deletions(-); not changed in this round (no edit after the review).

This was round 3, the last one `council.py` allows. Both blocking points are one design question that the plan,
round 2 and round 3 answered differently, so the item is held for the orchestrator with both options below. No
round 4 was run and no PR text was written (D1.1: the text is written after the shape review says ship).

## Blocking

B1. "Both option forms discard the key ID and substitute `--always-trust` for every recipient" - OPEN, held.
The critic's shrink is option B of PLAN.md: keep only the line removed from `gpg_allowed_options[]`. The two
designs, with what each does for users:

| | A: this tree (allow-list line + wrapper mapping) | B: the critic's shrink (allow-list line only) |
|---|---|---|
| client can plant trust in the backend | no (both) | no (both) |
| sops through `qubes-gpg-client-wrapper` | encrypts and decrypts, no trust left behind (shown live) | encryption fails, "Forbidden option: --trusted-key" (shown live in the mixed-version run, old wrapper against the new backend) |
| a caller passing `--trusted-key A` with recipients A and B | B's validity isn't checked either (`--always-trust` covers the request); nothing is stored | refused |
| `--trusted-key` with other commands | refused by the wrapper | refused by the client and the backend |
| non-test lines changed | 35 | 1 |

Evidence for A, as answered in round 2: the option was allowed only for sops (d1b3dff, 2020); sops passes
exactly one `-r <fingerprint>` per call with `--trusted-key <its last 16 hex digits>` (`pgp/keysource.go`, and the
logging shim in the live runs); `--always-trust` is allowed for clients since 2015, so the mapping grants nothing
a client couldn't ask for; the closest precedent, 3c52800 "Disallow --command-fd" (QSB-084 release), refused the
option in the C allow-list and kept the tool that used it (reprepro) working in the wrapper.
Evidence for B: the smallest change (C3.1); the repository guide's rejection signal "a change outside the
allow-list design"; marmarek on #61 objected to the wrapper changing what gpg does relative to what the
application asked for, which is what A does for a multi-recipient caller; marmarek on #79: split-gpg v1 is "not
worth investing too much time" because of split-gpg2.
My recommendation: A, with the multi-recipient limitation said in the PR text and a direct question to the
maintainer whether they'd rather drop the wrapper part (AGENTS.md 7e: raise design questions with the maintainer
instead of guessing). Both designs fix the security issue the same way in the backend; the difference is only
whether sops keeps working through the wrapper.
What either decision needs: a GRANT-ROUND-4 file in `COUNCIL/SPLIT-GPG-11398-PR/` and one more shape round on the
final tree. For B also: the fix commit without the wrapper hunks, the test commit with test_090 only, a new
message for both, a B build and one live sops run through the wrapper; the backend result of A's runs carries
over (same `src/` change).

B2. "The wrapper test needs the broader substitution" - follows B1 (dropped with B, kept with A).

## Non-blocking

N1. Ownership: agreed; `parse_options()` enforces the shared allow-list on both ends, kept.
N2. Existing helpers: agreed; the enum and long-option entry stay so the error says "Forbidden option";
`get_key_fpr()` returns an abbreviated ID of a secret key and can't replace the backend trust check.
N3. Test coverage: agreed; the patched client refuses before the backend sees the request, and the live run with
main's client binary against the patched backend is the proof of the backend check.
N4. Public behaviour (`-e` versus grouped `-ae`): accepted as stated; with A, a group such as `-ea` with
`--trusted-key` is refused, which fails safe. The compatibility cost stays explicit in the commit message.
