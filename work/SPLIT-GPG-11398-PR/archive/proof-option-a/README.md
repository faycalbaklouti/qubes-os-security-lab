# Split GPG: a client can no longer make the backend trust a key for everyone

A compromised client qube of a classic Split GPG backend can make the backend treat a key in its keyring as ultimately trusted, for every client of that backend. The client sends `--trusted-key <key>`, and GnuPG stores that trust in the trust database of the backend. The other clients then get `TRUST_ULTIMATE` for signatures made with the key.

With the fix, the backend refuses the option. When a request encrypts, `qubes-gpg-client-wrapper` sends `--always-trust` in its place, which keeps sops working. This folder holds the runs of that fix on Qubes OS 4.3.2. They used the package built from `main`, from the fix, and from the fix reverted.

This is QubesOS/qubes-issues#11398. The attacker is a compromised client qube of the backend, for example a mail qube. It controls the gpg options it sends over `qubes.Gpg`. With them it changes the trust database of the backend, which the other clients rely on when they check signatures. It needs a `qubes.Gpg` policy rule, which Qubes OS 4.3 doesn't install but users add to use Split GPG. It also needs a backend shared by two or more clients, and the key already in the keyring of the backend.

## Result

The same steps ran with each build installed in all three qubes. Client B checks a signature made by the key of a third party. Client A sends `--trusted-key <that key> -k`. Then client B checks the signature again.

| Build | Client A's request | Client B, before | Client B, after | Backend's view of the key (validity, ownertrust) |
|---|---|---|---|---|
| `main` (7cf7339, 2.0.89) | exit 0, "key 5A032B2D255AD439 marked as ultimately trusted" | `TRUST_UNDEFINED` | `TRUST_ULTIMATE` | `-`, `-` before; `u`, `u` after |
| the fix | "Forbidden option: --trusted-key", exit 1 | `TRUST_UNDEFINED` | `TRUST_UNDEFINED` | `-`, `-` before and after |
| the fix, with the client binary from `main` in client A | the backend answers "Forbidden option: --trusted-key", exit 1 | `TRUST_UNDEFINED` | `TRUST_UNDEFINED` | `-`, `-` |
| the fix reverted | exit 0, "key 5A032B2D255AD439 marked as ultimately trusted" | `TRUST_UNDEFINED` | `TRUST_ULTIMATE` | `-`, `-` before; `u`, `u` after |

The row with the client binary from `main` shows the check in the backend. That client doesn't refuse the option, so only the backend stands in the way.

Normal use through the wrapper, in client B, with each build:

| Step | `main` | the fix | the fix reverted |
|---|---|---|---|
| clearsign, verify | works | works | works |
| detached signature, verify | works | works | works |
| encrypt to the backend's key, decrypt | works | works | works |
| `git commit -S`, `git verify-commit` (`gpg.program` set to the wrapper) | works | works | works |
| sops 3.13.3: encrypt to the backend's key and the third party's key, decrypt | works | works | works |
| client B checks the third party's signature after sops | `TRUST_ULTIMATE` | `TRUST_UNDEFINED` | `TRUST_ULTIMATE` |
| `--trusted-key` with a key listing | exit 0 | "--trusted-key is only allowed with --encrypt", exit 1 | exit 0 |

So before the fix, each sops encryption through the wrapper left all its recipients ultimately trusted in the backend, with no attacker involved. A logging shim between sops and the wrapper shows how sops called gpg. It called it once for each recipient, as `--no-default-recipient --yes --encrypt -a -r <fingerprint> --trusted-key <last 16 hex digits> --no-encrypt-to`, and with `-d` to decrypt. Client B has no `~/.gnupg/pubring.gpg`, the only keyring that the OpenPGP code built into sops reads. So sops had to call gpg.

`--always-trust` covers every recipient of a request, while `--trusted-key` names one key. sops names one recipient per call, so for sops the two are the same. A caller that passes `--trusted-key` with two recipients would now get the validity of neither checked. No such caller is known.

Mixed versions, with the sops round trip in client B:

| Backend | Clients | sops encryption | Client B's check afterwards |
|---|---|---|---|
| the fix | `main` | fails, "Forbidden option: --trusted-key" | `TRUST_UNDEFINED` |
| `main` | the fix | works, and decryption works | `TRUST_UNDEFINED` |

So after the backend is updated, sops encryption fails in a client qube whose template still has the old wrapper. It works again once that template is updated too. A new client works with an old backend.

## Repository tests

The two new tests are in the `TC_00_Direct` class of `tests/splitgpg/tests.py`. They compare the validity and ownertrust that the backend has for an imported key, before and after the request.

| Build | `test_090_trusted_key` | `test_091_trusted_key_wrapper` |
|---|---|---|
| `main` | FAIL: "Tuples differ: ('u', 'u') != ('-', '-') : the backend trusts the key" | FAIL, same message |
| the fix | ok | ok |
| the fix reverted | FAIL, same message | FAIL, same message |

With the fix, the whole class passes, `test_080_option_parser` included: "Ran 16 tests in 972.586s, OK" (`logs/integ2-full-patched.log`).

These runs used a second bare-metal Qubes OS 4.3.2 system (`logs/integ2-*.log`). Each of their logs ends with the number of dom0 clock changes during the run, which was 0 every time.

The repository documents `qubes.tests.run` as its runner. That runner needs qubesd stopped, and it serves the qubesd sockets itself for the whole run. The test systems are shared with other test runs. In the one run made that way, the test process also answered requests for other qubes (`logs/integ-arms.log`, stopped by hand). So the tests ran through `scripts/integ-adapter.py` instead. It runs the unchanged test methods and replaces only the fixture plumbing of their base class. The qubes are made with `qvm-create` and driven with `qvm-run`, through the running qubesd. The qrexec policy goes into a file of its own. Neither system has a net qube, so `enable_network()` does nothing there, and these tests don't use the network.

On the first system, the same tests ran while another test changed the dom0 clock for a few seconds at a time. It moved the clock forward and back by up to years, from 02:34:13Z by the monotonic time of the journal. One run of `test_090_trusted_key` with the fix failed then (`logs/integ-patched.log`). The import worked, and then the key listing in the backend said "No public key". The test backdates its key by 600 seconds from the dom0 clock, as the existing tests do. The dom0 clock was 7200 seconds ahead at that moment, so the key looked created in the future to the backend. Eight repeats with a steady clock passed (`logs/debug-090-repeats.log`). They ran from a copy of the tests with diagnostic prints (`logs/debug-090-tests.diff`). The other runs on that system gave the same results as on the second one. No dom0 clock change happened during the end-to-end runs above, from 02:13Z to 02:20Z.

## Environment

- Both systems run bare-metal Qubes OS 4.3.2 with Xen 4.19.6 (`xen-4.19.6-7.fc41`). Their dom0 has `qubes-core-dom0` 4.3.53 and `qubes-gpg-split-dom0` 2.0.87.
- The end-to-end runs and the first test runs used dom0 kernel 6.18.64-1, with boot ID `2b9452b8-8c8e-474c-81a2-e988c10e27da`. The second test runs used dom0 kernel 6.18.66-2, with boot ID `7824a2b8-eb42-41a8-83e8-a7c58072aefd`. KSM was off in both dom0s, and nothing here measures timing or memory.
- Each build had its own template, a clone of `fedora-44-xfce` with the build installed. The template has GnuPG 2.4.9 (`gnupg2-2.4.9-16.fc44`). For the end-to-end runs, git was added (`git-core-2.56.1-1.fc44`). sops is the upstream v3.13.3 binary, checked against the checksum file of the release.
- Three throwaway AppVMs without network took part, called the backend, client A and client B in the logs. Client A plays the compromised client. Their qrexec policy is in `scripts/setup.sh`. The backend asks the user once per client, and that question was answered ahead of time, as the repository tests do. The repository tests made their own two qubes.
- Before each run, the backend got a fresh keyring. It held its own key, "Vault Owner", and the public key of a "Third Party" key with no trust set. Client B made that key in a keyring of its own.
- Both systems are shared with other test runs. After the runs, the qubes, templates and policy files of these runs were removed (`logs/90-cleanup.log`).

## Packages

Each package was built from `git archive` of its commit, in a Fedora 44 container (`build/build-rpm.sh`). The build used the spec of the repository, `rpm_spec/gpg-split.spec.in`. The only change to the spec is the release tag, which tells the three builds apart.

| Build | Release | Commit | Tree | sha256 of the `x86_64` RPM |
|---|---|---|---|---|
| `main` | `1.sg11398stock` | 7cf73390709f | 42eb40bca06b | `4c96627d33530aa1...` |
| the fix | `1.sg11398patched` | 591be64571e0 (fix a325bb78be0c, then the tests) | dc7edf090858 | `b17e8828b495655e...` |
| the fix reverted | `1.sg11398reverted` | 37c88ccdd11e (`git revert` of a325bb78be0c on top of the fix) | ea9a187aee59 | `2bf1f6d0b3e4fcda...` |

The full hashes are in `build/SHA256SUMS.txt`. The wrapper in the reverted build is the same file as the one from `main`.

## Files

| File | What it is |
|---|---|
| `patch/` | the two commits as `git format-patch` wrote them |
| `build/` | the build script, the container file and the hashes |
| `scripts/` | every script as it ran in dom0 or in client B |
| `logs/00-build-checks.log` | `make -C src` (with `-Werror`), `bash -n` and `py_compile` on `main` and on the fix |
| `logs/01-wrapper-cases.log` | the wrapper with a stub client: the arguments it passes on for each case |
| `logs/05-setup.log`, `logs/06-reinstall.log` | templates, qubes and keys; the reinstall of the two rebuilt builds (`rpm -V` clean) |
| `logs/10-arm-stock.log`, `logs/11-arm-patched.log`, `logs/12-arm-reverted.log` | the end-to-end runs, one per build |
| `logs/20-mixed.log` | the mixed-version runs |
| `logs/30-setup-integ.log`, `logs/integ2-*.log` | the repository tests on the second system |
| `logs/integ-arms.log`, `logs/integ-*.log`, `logs/debug-090-*` | the repository tests on the first system, and the repeats |
| `logs/90-cleanup.log` | the clean-up on both systems |
| `logs/attempt-1/`, `logs/attempt-2/` | two earlier end-to-end runs, stopped by hand. In the first, a script fed itself to `bash -s` and the client read the rest of it as data. In the second, the key-listing step ran before sops. Their trust-change steps match the final runs. |

The logs from the first system also give the host name of their dom0 in their first line.

## What wasn't covered

- Debian, Ubuntu, Arch and Whonix templates and their packages. Only the Fedora 44 RPM was built and run.
- The Thunderbird and Evolution tests, and openQA.
- `qubes.tests.run` itself, for the reason above.
- GnuPG versions other than 2.4.9 in the qubes.
- The OpenPGP code built into sops, which reads only `~/.gnupg/pubring.gpg`. Client B had none, so sops used gpg, which is the case this change is about.

The models that found the bug and first verified it are listed on the [proof page of the issue](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4c0ba0bce3d57926929375fe2ed5ae2d12b3c315/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md).

Written with AI assistance: Claude Opus 5.5 wrote the fix, the tests and this page and ran the tests, GPT 6.3 Astra reviewed the fix, and nobody checked them by hand.
