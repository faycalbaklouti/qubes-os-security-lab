# Facts for the PR description (QubesOS/qubes-app-linux-split-gpg)

Title (fixed, not to be changed): `Disallow --trusted-key [sec:low]`
The PR has two commits: the fix ("Disallow --trusted-key", message below) and the tests ("tests: add tests for --trusted-key").

## What goes wrong, for whom (visible)

- A client qube that the dom0 policy allows to use a classic Split GPG backend (the `qubes.Gpg` service) can make
  the backend ultimately trust a key that is in the backend's keyring. GnuPG stores this in the backend's
  `trustdb.gpg`, so it stays after the request, and it applies to every client of that backend: their checks of
  signatures made with that key report `TRUST_ULTIMATE`.
- Security grounds, in this order: the attacker is a compromised client qube of the backend, for example a mail
  qube; it controls the gpg options it sends over `qubes.Gpg`; it changes the backend's trust database, which the
  backend's other clients rely on when they check signatures; the precondition is a `qubes.Gpg` policy rule (Qubes
  OS 4.3 installs none, users add one to use Split GPG), a backend shared by two or more clients, and the key
  already in the backend's keyring; shown on Qubes OS 4.3.2: after one request from client A, client B's check of
  a signature by that key went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`.
- Cause: `--trusted-key` is on the allow-list since d1b3dff (2020), added for sops. GnuPG stores a key given with
  it as ultimately trusted.

## What the change does (visible)

- The backend refuses `--trusted-key` ("Forbidden option: --trusted-key"). The client refuses it too (same table).
- `qubes-gpg-client-wrapper` replaces `--trusted-key` with `--always-trust` when the request encrypts, which is how
  sops uses it (sops calls gpg once per recipient, `-r <fingerprint> --trusted-key <its last 16 hex digits>`). It
  refuses `--trusted-key` with commands that don't encrypt ("--trusted-key is only allowed with --encrypt").
- For sops users: encryption and decryption through the wrapper work as before, and the recipients are no longer
  left ultimately trusted in the backend (before the change, every sops encryption through the wrapper left all
  its recipients ultimately trusted there).
- The one limitation that changes the merge decision (mixed versions): once the backend's template has the new
  package, sops encryption from a client qube whose template still has the old wrapper fails with "Forbidden
  option: --trusted-key" until that template is updated too. A new client with an old backend works.

## Testing and verification (bold spoiler; not visible text)

- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 kernel 6.18.64), throwaway qubes without network: one backend
  and two clients, on clones of the fedora-44-xfce template (GnuPG 2.4.9).
- Builds: RPMs built with the repository's `rpm_spec/gpg-split.spec.in` in a Fedora 44 container from main
  (7cf7339, 2.0.89), from this branch, and from this branch with the fix reverted.
- Result, the same steps with each build (client A sends `--trusted-key <fpr> -k`, then client B checks a signature
  by that key):

| | main | this branch | fix reverted |
|---|---|---|---|
| client A's request | exit 0, "key ... marked as ultimately trusted" | "Forbidden option: --trusted-key", exit 1 | exit 0 |
| client B's check afterwards | `TRUST_ULTIMATE` | `TRUST_UNDEFINED` | `TRUST_ULTIMATE` |
| same request with main's client binary | | the backend refuses it, `TRUST_UNDEFINED` | |

- Normal use with this branch, through the wrapper, all working: clearsign and verify, detached signature and
  verify, encrypt and decrypt, `git commit -S` and `git verify-commit`, and a sops 3.13.3 round trip with two
  recipients, one of them without trust in the backend (a logging shim showed sops calling the wrapper). After
  sops, that recipient was still `TRUST_UNDEFINED` with this branch; with main it was `TRUST_ULTIMATE`.
- Mixed versions with sops: backend on this branch, client on main: encryption fails with "Forbidden option:
  --trusted-key". Backend on main, client on this branch: encryption and decryption work, and the backend's trust
  stays unchanged.
- Integration tests (`tests/splitgpg/tests.py`): the two new tests fail on main and with the fix reverted (the backend's validity and ownertrust of the key go from `-`,`-` to `u`,`u`) and pass with the fix; the whole `TC_00_Direct` class passes with the fix (16 tests). They ran through a small adapter that keeps qubesd running, because `qubes.tests.run` needs qubesd stopped, which a shared test system can't allow; on a second bare-metal 4.3.2 system, with 0 dom0 clock changes during each run.
- Not tested: Debian, Arch and Whonix templates and packages; the Thunderbird and Evolution tests.
- Proof page with all logs and scripts: PROOF_URL

## Decisive lines for the trace folds (one fold per run; quote only these)

Before (main 2.0.89 build in all three qubes):
```
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 5A032B2D255AD439 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
$ [client A] qubes-gpg-client --trusted-key 7C27E7326D6CE3B244659D155A032B2D255AD439 -k >/dev/null
gpg: key 5A032B2D255AD439 marked as ultimately trusted
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 5A032B2D255AD439 Third Party <email>
[GNUPG:] TRUST_ULTIMATE 0 pgp
```

After (this branch in all three qubes):
```
$ [client A] qubes-gpg-client --trusted-key 7C27E7326D6CE3B244659D155A032B2D255AD439 -k >/dev/null
Forbidden option: --trusted-key
exit 1
$ [client A] qubes-gpg-client-stock --trusted-key 7C27E7326D6CE3B244659D155A032B2D255AD439 -k >/dev/null
Forbidden option: --trusted-key
EOF
exit 1
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 5A032B2D255AD439 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
```
(`qubes-gpg-client-stock` is main's client binary, so only the backend's check is left.)

sops through the wrapper, this branch (gpg calls as sops made them, through a logging shim):
```
sops encrypt exit 0
PGP messages in the file: 2
sops decrypt exit 0
  --no-default-recipient --yes --encrypt -a -r 7C27E7326D6CE3B244659D155A032B2D255AD439 --trusted-key 5A032B2D255AD439 --no-encrypt-to
--- after sops: client B checks the third party's signature
[GNUPG:] TRUST_UNDEFINED 0 pgp
```

Mixed versions (backend on this branch, client on main):
```
sops encrypt exit 1
Forbidden option: --trusted-key
```

Integration tests:
```
main:      AssertionError: Tuples differ: ('u', 'u') != ('-', '-') : the backend trusts the key   (both new tests)
fix:       Ran 2 tests in 114.964s / OK
reverted:  AssertionError: Tuples differ: ('u', 'u') != ('-', '-') : the backend trusts the key   (both new tests)
fix, whole TC_00_Direct class: Ran 16 tests in 972.586s / OK
```

## Trailer (last lines, in this order)

```
Fixes QubesOS/qubes-issues#11398
```
Then one sentence: `Written with AI assistance: ...` saying that an AI agent (Claude Opus 5.5) wrote the patch, the tests and
this text and ran the tests on Qubes OS, that GPT 6.3 Astra reviewed the plan and the patch (and the critic of the
last rounds: fill in after the next council rounds), and that no person checked them by hand.

## Commit message of the fix (for reference; the description may reuse it)

```
Disallow --trusted-key

A client qube that may use the backend can make it ultimately trust a
key in its keyring. GnuPG stores a key given with --trusted-key as
ultimately trusted in the backend's trustdb.gpg, and the trust stays
after the request. Later requests from every client then get
TRUST_ULTIMATE for signatures made with that key.

sops passes --trusted-key when it encrypts through gpg, which is why
d1b3dff allowed it. The backend now refuses the option, and when the
request encrypts, the wrapper passes --always-trust instead. So sops
can still encrypt to keys the backend doesn't consider valid, without
changing the backend's trust in them. Unlike --trusted-key,
--always-trust covers all recipients of the request, but sops names
one recipient per call. The wrapper rejects other uses, because there
the replacement would change how gpg reports trust.

After a backend upgrade, sops encryption through the old wrapper fails
with "Forbidden option: --trusted-key" until the client qube's
template is updated too.

Fixes QubesOS/qubes-issues#11398
```
