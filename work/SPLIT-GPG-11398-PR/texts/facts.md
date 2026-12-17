# Facts for the PR description (QubesOS/qubes-app-linux-split-gpg)

Title (fixed, not to be changed): `Disallow --trusted-key [sec:low]`

The PR has two commits: the fix "Disallow --trusted-key", which removes one line from the option allow-list in
src/gpg-common.h, and the test "tests: add a test for --trusted-key". qubes-gpg-client-wrapper does not change. Both
commit messages are in the diff file.

## What goes wrong (visible; the security grounds come first)

- Attacker: a compromised client qube of a classic Split GPG backend (the qubes.Gpg service), for example a mail qube.
  It controls the gpg options it sends to the backend.
- What it does: it sends --trusted-key <key> with any request, for example a key listing. GnuPG stores that key as
  ultimately trusted in the backend's trust database, and the trust stays after the request.
- Boundary: the backend's trust database serves all of its clients. Every other client of the backend then gets
  TRUST_ULTIMATE when it checks a signature made with that key.
- Precondition: a qubes.Gpg policy that lets two or more qubes use the same backend (Qubes OS 4.3 installs no qubes.Gpg
  policy, users add one to use Split GPG), and the key already in the backend's keyring.
- Shown on Qubes OS 4.3.2 with the package built from main: after one request from client A, client B's check of a
  signature made with that key went from TRUST_UNDEFINED to TRUST_ULTIMATE.
- Cause: --trusted-key has been on the allow-list since d1b3dff (2020), which allowed it for sops.

## What the change does (visible)

- --trusted-key leaves the allow-list. The backend refuses it with "Forbidden option: --trusted-key", also when an old
  client sends it. The client refuses it too, because both use the same table.

## The limitation that changes the merge decision (visible)

- sops passes --trusted-key every time it encrypts through gpg. So sops encryption through qubes-gpg-client-wrapper fails
  with "Forbidden option: --trusted-key" as soon as either side has the update, the client qube's template or the
  backend's. Decryption keeps working, also for files encrypted before the update.

## Trust left by earlier requests (visible, one or two sentences)

- Keys that earlier requests left ultimately trusted stay trusted after the update, until the user resets them in the
  backend as the issue describes (echo <fingerprint>:2: | gpg --import-ownertrust). On main, every sops encryption
  through the wrapper leaves its recipients ultimately trusted in the backend, with no attacker involved.

## The question for the maintainer (visible, last, asked directly)

- Should the wrapper keep sops encryption working? One way is to pass --always-trust in place of --trusted-key when the
  request encrypts. But --always-trust also skips the validity check for every other recipient of the same request,
  while --trusted-key names one key. The other way is to do that only when the request encrypts to exactly the one key
  that --trusted-key names, and to refuse everything else. Neither is in this PR.

## Testing and verification (the bold spoiler, not visible text)

- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6), throwaway qubes without network: one backend and two clients, on
  clones of the fedora-44-xfce template (GnuPG 2.4.9). The packages were built with rpm_spec/gpg-split.spec.in in a
  Fedora 44 container from main (7cf7339, 2.0.89), from this branch, and from this branch with the fix reverted.
- Before and after: client A sends --trusted-key <key> -k, then client B checks a signature made with that key.

| | main | this branch | fix reverted |
|---|---|---|---|
| client A's request | accepted, "key ... marked as ultimately trusted" | "Forbidden option: --trusted-key" | accepted |
| client B's check afterwards | TRUST_ULTIMATE | TRUST_UNDEFINED | TRUST_ULTIMATE |

- With this branch in the backend, the same request sent by main's client binary is refused by the backend, and client
  B still gets TRUST_UNDEFINED.
- Normal use with this branch through the wrapper, the same as with main: clearsign and verify, detached signature and
  verify, encrypt and decrypt, encryption to a key the backend doesn't trust (refused, and accepted with
  --always-trust), git commit -S and git verify-commit.
- sops 3.13.3 with the same backend keyring throughout: a file encrypted with main's build decrypts after the update.
  Encryption after the update fails with "Forbidden option: --trusted-key", also with only the backend updated or only
  the clients. The trust that main's sops run left behind (TRUST_ULTIMATE) stays after the update until the reset from
  the issue, and then client B gets TRUST_UNDEFINED.
- The new test test_090_trusted_key (TC_00_Direct in tests/splitgpg/tests.py) fails on main and with the fix reverted
  ("Tuples differ: ('u', 'u') != ('-', '-') : the backend trusts the key") and passes with the fix. The whole TC_00_Direct class passes with the fix, 15 tests, test_080_option_parser included.
  The tests ran through a small adapter that keeps qubesd running, because qubes.tests.run needs qubesd stopped, which
  this shared test system can't allow. The dom0 clock didn't change during the runs.
- Not tested: Debian, Arch and Whonix templates and packages, the Thunderbird and Evolution tests, openQA.
- Proof page with all logs and scripts: PROOF_URL

## Decisive lines for the plain folds (one fold per run, below the bold spoiler; quote only these lines)

Before: main's build ("stock" in the logs) in all three qubes.
```
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
$ [client A] qubes-gpg-client --trusted-key 74494DEAD48530FFE545B1290C1DAB136F9D5A65 -k >/dev/null
gpg: key 0C1DAB136F9D5A65 marked as ultimately trusted
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_ULTIMATE 0 pgp
```

After: this branch in all three qubes. qubes-gpg-client-stock is main's client binary, so only the backend's check is left.
```
$ [client A] qubes-gpg-client --trusted-key 74494DEAD48530FFE545B1290C1DAB136F9D5A65 -k >/dev/null
Forbidden option: --trusted-key
exit 1
$ [client A] qubes-gpg-client-stock --trusted-key 74494DEAD48530FFE545B1290C1DAB136F9D5A65 -k >/dev/null
Forbidden option: --trusted-key
EOF
exit 1
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
```

sops across the update, one backend keyring (sops calls the wrapper through a logging shim, SOPS_GPG_EXEC).
```
### 1. before the update: backend and clients on the stock build
$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp <backend key>,<third party key> plain.yaml > before.enc.yaml
sops encrypt exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_ULTIMATE 0 pgp
### 2. after the update: backend and clients on the fix build, same backend keyring
$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops decrypt before.enc.yaml
password: <redacted>
sops decrypt exit 0
$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp <backend key>,<third party key> plain.yaml > after.enc.yaml
sops encrypt exit 1
Forbidden option: --trusted-key
### 3. the trust that sops left on the stock build is still there
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_ULTIMATE 0 pgp
### 4. the reset from the issue, in the backend
$ [backend] echo 74494DEAD48530FFE545B1290C1DAB136F9D5A65:2: | gpg --import-ownertrust
gpg: changing ownertrust from 6 to 2
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
```

Integration tests (the test's docstring is "A client must not be able to make the backend trust a key"):
```
$ grep -H -E 'make the backend trust a key|AssertionError|^Ran |^OK$|^FAILED' integ-stock.log integ-fix.log integ-revert.log integ-full-fix.log
integ-stock.log:A client must not be able to make the backend trust a key ... FAIL
integ-stock.log:A client must not be able to make the backend trust a key
integ-stock.log:AssertionError: Tuples differ: ('u', 'u') != ('-', '-')
integ-stock.log:Ran 1 test in 30.522s
integ-stock.log:FAILED (failures=1)
integ-fix.log:A client must not be able to make the backend trust a key ... ok
integ-fix.log:Ran 1 test in 30.795s
integ-fix.log:OK
integ-revert.log:A client must not be able to make the backend trust a key ... FAIL
integ-revert.log:A client must not be able to make the backend trust a key
integ-revert.log:AssertionError: Tuples differ: ('u', 'u') != ('-', '-')
integ-revert.log:Ran 1 test in 30.704s
integ-revert.log:FAILED (failures=1)
integ-full-fix.log:A client must not be able to make the backend trust a key ... ok
integ-full-fix.log:Ran 15 tests in 563.609s
integ-full-fix.log:OK
```

## Trailer (last lines, in this order, exactly)

Fixes QubesOS/qubes-issues#11398

Written with AI assistance: Claude Opus 5.5 wrote the fix, the test and this description and ran the tests on Qubes OS 4.3.2, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this description, and no person checked them by hand.
