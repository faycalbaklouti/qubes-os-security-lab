# Round 1 (plan) responses, SPLIT-GPG-11398-PR

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (the only valid critique). Diff shortstat: no code yet (plan round).

## Blocking

B1. "A silently broadens the caller's trust decision" - ACCEPTED, changed (in part).
The wrapper now sends `--always-trust` in place of `--trusted-key` only when the request encrypts
(`--encrypt`, `-e`, or a short-option group with `e` before any option that takes an argument), which is
the only use sops makes of it. For every other command the wrapper refuses `--trusted-key` with an error,
so it never turns a verification into "assume every key is valid".
Evidence for this shape: marmarek on #61 objected that "theoretically gpg could do a different thing than
the application requested", and the wrapper resolved that case by accepting only what it can honour and
refusing the rest (`check_charset` accepts UTF-8 and exits with "Unsupported character set" otherwise).
#118 (merged Nov 2026) does the same in the C parser: `--ignore-time-conflict` "is only allowed with
--verify".
Rejected part: limiting the translation to "a single explicit recipient matching the specified key". It
needs a second recipient parser in bash (`-r`, `--recipient`, `-R`, `--hidden-recipient`, groups, attached
values) for a case no known caller has: sops passes one `-r <fingerprint>` per call. For several
recipients, `--always-trust` only skips the validity check for recipients the caller named itself in the
same request, which the caller can already ask for (`--always-trust` is allowed), and it changes nothing
in the backend. The guide prefers readable code to defensive cleverness (#111, #50). The wrapper comment
and the commit message say that `--always-trust` covers all recipients of the request.

B2. "'No TRUST_ status line (fails closed)' is unsupported" - ACCEPTED.
The claim is removed. With B1, a verification with `--trusted-key` is refused, so the text makes no claim
about verification output. The wrapper test checks that a non-encrypting request with `--trusted-key` is
refused.

B3. "The compatibility argument omits a required test direction" - ACCEPTED.
The proof runs the real sops invocation in both mixed combinations: backend on the patched package with
the client on the stock package (expected: sops fails with "Forbidden option: --trusted-key" until the
client's template is updated), and backend on the stock package with the client on the patched package
(expected: sops works and no trust is left behind). The commit message and the visible PR text state the
first case.

B4. "The integration environment contradicts the repository guide" - REJECTED in part, with mitigations.
A disposable lab is the better place, and I'll use one if a private lab host answers when the suite is
ready to run: aws3, aws4 and e2e1 time out on ssh right now (NOTES.md, 01:20Z). The lane brief's capacity
rule allows bare metal for a test that needs no network when no KVM host has room, and the bare-metal
hosts' rules approve qubesd restarts for tests inside `/root/e2e/LOCK` (BRIEF.md, "APPROVED on perf2bm";
perf3bm "same rules as perf2bm"). Lane PERF-855-BEN ran `qubes.tests.integ` there with qubesd stopped
under the lock on 16 Dec (perf3bm SWAP.log). These hosts are test machines without user data. The suite
only removes `test-inst-*` qubes: I check that none exist before starting, hold the lock only while the
suite runs, check `dmsetup` for suspended volumes before and after, and log start and end in SWAP.log. The
application-level scenario runs in my own `e2e-sg11398-*` qubes without the lock.

B4 addendum (17 Dec, 02:30Z): the critic was right. The one `qubes.tests` run under the lock (02:19:37 to
02:26:52Z, perf2bm) showed the harm: with qubesd stopped, the test process served the qubesd sockets itself and
handled another lane's calls, starting that lane's qubes from its copy of `qubes.xml`. I stopped the run, left a
note for that lane in the host's SWAP.log, and ran the repository's `TC_00_Direct` tests instead through
`scripts/integ-adapter.py`, which replaces only `ExtraTestCase`'s plumbing with `qvm-create` and `qvm-run` and
leaves qubesd running. The proof README says so.

## Non-blocking

N1. Shared allow-list is the enforcement point; keep the enum and long option - AGREED, kept.
N2. Wrapper conventions (#17 arrays, consume the argument once, say why sops needs it) - AGREED.
N3. D is a separate change; T7 wording - AGREED. D becomes a tracker note. Wording now: "I haven't shown a
    persistent trust change with another model; the harness showed a changed stored model and a new tofu.db".
N4. The direct test can't show backend enforcement - AGREED. The unpatched-client run in the end-to-end
    proof is the proof of backend enforcement. Every arm starts from a fresh backend GNUPGHOME and compares
    the same key's validity before and after.
N5. Build and regression coverage - AGREED in part. `make -C src` (`-Werror`) on base and branch; the full
    `TC_00_Direct` class, `test_080_option_parser` included, on the branch; a test that fails on the branch
    is rerun on base (C4.6: "a failure also on main isn't ours"), which keeps the qubesd outage on the shared
    host short; the new tests in three arms. Base confirmed: main 7cf7339 fetched 01:14Z.
N6. "sops passes it on every encryption" overstates - ACCEPTED. sops tries its Go OpenPGP library first
    (it reads only `pubring.gpg`) and calls the gpg binary when that fails (pgp/keysource.go
    `EncryptContext`). Wording: "sops passes it when it encrypts through the gpg binary". In the proof the
    client has no `pubring.gpg`, and `SOPS_GPG_EXEC` points to a logging shim that execs the wrapper, so the
    log shows each call reaching the wrapper.
N7. Lead with the effect - ACCEPTED for the PR text.
N8. Frequency claim about mixed versions - ACCEPTED: "marmarek raised it on #90; the family guide counts it
    as the most frequent design objection in the app repositories".
N9. PR body layout - NOTED for the text round (bold Testing spoiler, decisive folds, trailer).

## Choice

Option A, narrowed as in B1: refuse `--trusted-key` in `gpg_allowed_options[]`; the wrapper replaces it with
`--always-trust` when the request encrypts and refuses it otherwise. D goes to a tracker note.
