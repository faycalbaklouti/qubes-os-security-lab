# Context for the shape round (SPLIT-GPG-11398-PR, round 4)

Same tree as round 3: `dc7edf09085887e75792ad200c5e80270d8785ce` (head 591be64 "tests: add tests for --trusted-key",
fix a325bb7 "Disallow --trusted-key", base QubesOS/qubes-app-linux-split-gpg main 7cf7339, version 2.0.89). Nothing
changed since round 3: `git diff --shortstat 7cf7339 591be64` is "3 files changed, 121 insertions(+), 2 deletions(-)",
and `style-check --kind shape` gives 0 failures (WARN size: 35 changed non-test lines).

Round 3 (GPT 6.3 Astra) said shrink: delete the wrapper mapping (gpg-client-wrapper lines 9-10, 103-128 and 362-365,
and put `--trusted-key` back into the pass-through arm) and test_091, and keep only the line removed from
`gpg_allowed_options[]`. The orchestrator kept the tree on 17 Dec, 14:36 UTC: "The shape critic's one-line shrink (B)
breaks sops encryption through qubes-gpg-client-wrapper ('Forbidden option: --trusted-key', shown live in
logs/20-mixed.log), and a user-visible regression outweighs a smaller diff." This round judges the same tree again,
with the answers below.

## Round 3, B1: delete the wrapper mapping

What the shrink does to sops users, shown live. After the shrink the wrapper is the same as on main: it passes
`--trusted-key` on, and the client binary (built from the same allow-list) or the backend refuses it. The mixed-version
run of 17 Dec is that case: client qubes with main's package (main's wrapper and client binary) and a backend built
from this tree. Encryption with sops 3.13.3 through the wrapper failed (logs/20-mixed.log, attached as context):

```
sops encrypt exit 1
Forbidden option: --trusted-key
```

sops passes `--trusted-key` on every encryption (getsops/sops `pgp/keysource.go`; the gpg calls logged by the shim in
the same file). With the shrink, every sops user gets the failure above on every client once their templates are
updated. The wrapper hunk is what keeps the one known user of the option working.

Maintainers' merged code and comments:

- The option was allowed for sops: d1b3dff "Whitelist opts to get mozilla/sops compatibility" (Abel Luck; it allows
  `--no-default-recipient`, `--trusted-key <LONG ID>` and `--yes`), merged by Marek Marczykowski-Gorecki in bbe430c
  "Merge remote-tracking branch 'origin/pr/31'" on 23 Jan 2020: https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/31
- The same situation was handled the same way before: 3c52800 "Disallow --command-fd" (Demi Marie Obenour, committed
  by Marek Marczykowski-Gorecki, released in 2.0.63): "To avoid this problem, disallow --command-fd entirely. It is
  used by reprepro, so ignore it in the wrapper script."
  https://github.com/QubesOS/qubes-app-linux-split-gpg/commit/3c5280004f5dde2f874e8c46372d1ec936a0c2f4
  Its wrapper hunk is the two-arm idiom this tree copies (`--command-fd=*)` and `--command-fd)` with
  "Missing argument to %s").
- The wrapper on main already maps options the backend refuses onto options it accepts: `--log-file` to `--logger-fd`
  (its comment: "rejected by split-gpg to not allow a write to arbitrary file on the backend side; emulate using
  --logger-fd"), `--quiet` to `-q`, and `--sign-with` to `-u`.
- Breaking existing users across an upgrade is what the maintainer objects to: Marek Marczykowski-Gorecki on #90,
  "This will break if somebody upgrades server but not the client":
  https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90
  The shrink breaks sops for every user, not only for mixed versions.

On "the key ID is discarded and --always-trust covers every recipient": that is correct, and the fix's commit message
says so ("Unlike --trusted-key, --always-trust covers all recipients of the request, but sops names one recipient per
call"). The mapping changes the outcome only for a caller that passes `--trusted-key A` together with a recipient that
A doesn't certify and relies on gpg to refuse that recipient. sops never does this: it names one recipient per call
and passes that recipient's own key ID (shim lines in logs/20-mixed.log). `--always-trust` is on the allow-list since
8654ded (Marek Marczykowski-Gorecki, 2014), so the mapping lets a client do nothing it can't already ask for directly,
and it stores nothing in the backend. Its effect stays inside the client's own encryption request, whose recipients
the client chooses anyway. The PR text will state this limit and ask the maintainer directly whether they'd rather
drop the wrapper part.

## Round 3, B2: delete test_091

test_091 tests the behaviour the wrapper hunk exists for: the exact sops command line encrypts through the wrapper, the
frontend decrypts the result, and the backend's validity and ownertrust of the key stay unchanged. Its second half
checks the wrapper's only new error (`--trusted-key` with a command that doesn't encrypt), which keeps the mapping from
changing how a verify reports trust. It stays with the hunk it tests.

## Round 3, non-blocking points

- N1 ownership: agreed; `parse_options()` enforces the allow-list in the client and in the backend.
- N2 helpers: the enum and the long-option entry stay, so the parser reports "Forbidden option: --trusted-key".
- N3 coverage: the patched client refuses before the backend sees the request; the live run with main's client binary
  against this tree's backend shows that the backend refuses it too.
- N4 public behaviour: only the exact `-e` and `--encrypt` arms set the flag, so a group such as `-ea` with
  `--trusted-key` is refused, which fails safe. The mixed-version cost is in the commit message.

## Changed non-test lines (question 1)

35: one line in `src/gpg-common.h` fixes the backend. The 34 lines in `gpg-client-wrapper` keep sops working: two
flags, two arms for the two forms of the option (the file's idiom, as for `--command-fd`), the `-e|--encrypt` arm, one
line out of the pass-through arm, the comment, and the check after the loop.
