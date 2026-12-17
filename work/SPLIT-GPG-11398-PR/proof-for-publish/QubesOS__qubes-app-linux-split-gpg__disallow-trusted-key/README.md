# Split GPG: a client can no longer make the backend trust a key for everyone

A compromised client qube of a classic Split GPG backend can make the backend treat a key in its keyring as ultimately trusted, for every client of that backend. The client sends `--trusted-key <key>`, and GnuPG stores that trust in the trust database of the backend. The other clients then get `TRUST_ULTIMATE` for signatures made with the key.

With the fix, the backend refuses the option, and so does the client. `qubes-gpg-client-wrapper` doesn't change. The option has been on the allow-list since d1b3dff (2020), which added it for sops. sops passes the option every time it encrypts through gpg, so sops encryption through the wrapper now fails with "Forbidden option: --trusted-key". Decryption keeps working. This folder holds the runs of the fix on Qubes OS 4.3.2, with the package built from `main`, from the fix, and from the fix reverted.

This is QubesOS/qubes-issues#11398. The attacker is a compromised client qube of the backend, for example a mail qube. It controls the gpg options it sends over `qubes.Gpg`. With them it changes the trust database of the backend, which the other clients rely on when they check signatures. It needs a `qubes.Gpg` policy rule, which Qubes OS 4.3 doesn't install but users add to use Split GPG. It also needs a backend shared by two or more clients, and the key already in the keyring of the backend.

## Result

The same steps ran with each build installed in all three qubes. Client B checks a signature made by the key of a third party. Client A sends `--trusted-key <that key> -k`. Then client B checks the signature again.

| Build | Client A's request | Client B, before | Client B, after | The backend's view of the key (validity, ownertrust) |
|---|---|---|---|---|
| `main` (7cf7339, 2.0.89) | exit 0, "key 0C1DAB136F9D5A65 marked as ultimately trusted" | `TRUST_UNDEFINED` | `TRUST_ULTIMATE` | `-`, `-` before, `u`, `u` after |
| the fix | "Forbidden option: --trusted-key", exit 1 | `TRUST_UNDEFINED` | `TRUST_UNDEFINED` | `-`, `-` before and after |
| the fix, with the client binary from `main` in client A | the backend answers "Forbidden option: --trusted-key", exit 1 | `TRUST_UNDEFINED` | `TRUST_UNDEFINED` | `-`, `-` |
| the fix reverted | exit 0, "key 0C1DAB136F9D5A65 marked as ultimately trusted" | `TRUST_UNDEFINED` | `TRUST_ULTIMATE` | `-`, `-` before, `u`, `u` after |

The row with the client binary from `main` shows the check in the backend. That client doesn't refuse the option, so only the backend stands in the way.

## Normal use

Client B used the wrapper the way applications call it, after a fresh backend keyring for each build (`scripts/normal-use.sh`, in the same logs).

| Step | `main` | the fix | the fix reverted |
|---|---|---|---|
| clearsign, verify | works | works | works |
| detached signature, verify | works | works | works |
| encrypt to the key of the backend, decrypt | works | works | works |
| encrypt to the third party key, which the backend doesn't trust | refused, "Unusable public key" | refused, "Unusable public key" | refused, "Unusable public key" |
| the same with `--always-trust` | works | works | works |
| `git commit -S`, `git verify-commit` (`gpg.program` set to the wrapper) | works | works | works |
| the backend's view of the third party key afterwards | `-`, `-` | `-`, `-` | `-`, `-` |

`--always-trust` is the same as `--trust-model always`, which the GnuPG manual describes as "Skip key validation and assume that used keys are always fully valid". So it covers every key that a request uses, while `--trusted-key` names one key.

## sops across the update

sops 3.13.3 in client B encrypted a small file to the key of the backend and to the third party key. All six steps used one backend keyring (`logs/20-sops.log`).

| Step | Backend | Clients | sops | Client B checks the third party signature | The backend's view of the key |
|---|---|---|---|---|---|
| 1. encrypt | `main` | `main` | works | `TRUST_ULTIMATE` | `u`, `u` |
| 2. decrypt the file from step 1, then encrypt again | the fix | the fix | decryption works, encryption fails with "Forbidden option: --trusted-key" | | |
| 3. nothing else | the fix | the fix | | `TRUST_ULTIMATE` | `u`, `u` |
| 4. `echo <fingerprint>:2: \| gpg --import-ownertrust` in the backend | the fix | the fix | | `TRUST_UNDEFINED` | `-`, `q` |
| 5. encrypt | the fix | `main` | fails, "Forbidden option: --trusted-key" | `TRUST_UNDEFINED` | `-`, `q` |
| 6. encrypt | `main` | the fix | fails, "Forbidden option: --trusted-key" | `TRUST_UNDEFINED` | `-`, `q` |

Step 1 shows the problem without an attacker. Before the fix, every sops encryption through the wrapper left its recipients ultimately trusted in the backend. Step 3 shows that this trust stays after the update. The reset that the issue describes removes it (step 4: "changing ownertrust from 6 to 2"). In steps 5 and 6, whichever side has the fix refuses the option.

sops called gpg once for each recipient, as `--no-default-recipient --yes --encrypt -a -r <fingerprint> --trusted-key <last 16 hex digits> --no-encrypt-to`, and with `-d` to decrypt. A logging shim between sops and the wrapper recorded these calls. Client B has no `~/.gnupg/pubring.gpg`, the only keyring that the OpenPGP code built into sops reads, so sops had to call gpg.

## Repository tests

The new test is `test_090_trusted_key`, in the `TC_00_Direct` class. It imports a key into the backend and compares the validity and ownertrust that the backend has for the key, before and after the client sends `--trusted-key`.

| Build | `test_090_trusted_key` |
|---|---|
| `main` | FAIL: "Tuples differ: ('u', 'u') != ('-', '-') : the backend trusts the key" |
| the fix | ok |
| the fix reverted | FAIL, same message |

With the fix, the whole class passes, `test_080_option_parser` included: "Ran 15 tests in 563.609s, OK" (`logs/integ-full-fix.log`).

Each test log ends with the number of dom0 clock changes during the run, which was 0 every time, and says whether qubesd restarted, which it didn't (`logs/integ-*.log`).

The repository documents `qubes.tests.run` as its runner. That runner needs qubesd stopped, and it serves the qubesd sockets itself for the whole run. The test system is shared with other test runs, so the tests ran through `scripts/integ-adapter.py` instead. It runs the unchanged test methods and replaces only the fixture plumbing of their base class. The qubes are made with `qvm-create` and driven with `qvm-run`, through the running qubesd. The qrexec policy goes into a file of its own. The system has no net qube, so `enable_network()` does nothing there, and these tests don't use the network.

## Environment

- The system runs bare-metal Qubes OS 4.3.2 with Xen 4.19.6 (`xen-4.19.6-7.fc41`) and dom0 kernel 6.18.66-2. Its dom0 has `qubes-core-dom0` 4.3.53 and `qubes-gpg-split-dom0` 2.0.87. KSM was off in dom0, and nothing here measures timing or memory.
- Each build had its own template, a clone of `fedora-44-xfce` with the build installed. The template has GnuPG 2.4.9 (`gnupg2-2.4.9-16.fc44`). git was added to it (`git-core-2.56.1-1.fc44`). sops is the upstream v3.13.3 binary, checked against the checksum file of the release.
- Three throwaway AppVMs without network took part, called the backend, client A and client B in the logs. Client A plays the compromised client. Their qrexec policy is in `scripts/setup.sh`. The backend asks the user once per client, and the scripts answer that ahead of time after every start of the backend, as the repository tests do. The repository tests made their own two qubes.
- Before each run, the backend got a fresh keyring. It held its own key, "Vault Owner", and the public key of a "Third Party" key with no trust set. Client B made that key in a keyring of its own.
- The system is shared with other test runs. No other run changed dom0 packages or restarted qubesd while these runs went (`logs/locked-pass.txt`). Afterwards the qubes, templates and policy files of these runs were removed (`logs/90-cleanup-all.log`).

## Packages

Each package was built from `git archive` of its commit, in a Fedora 44 container (`build/build-rpm.sh`). The build used the spec of the repository, `rpm_spec/gpg-split.spec.in`. The only change to the spec is the release tag, which tells the three builds apart.

| Build | Release | Commit | Tree | sha256 of the `x86_64` RPM |
|---|---|---|---|---|
| `main` | `1.sg11398stock` | 7cf73390709f | 42eb40bca06b | `4c96627d33530aa1...` |
| the fix | `1.sg11398fix` | 597406a50ceb (fix 79ceb84b901c, then the test) | 2919a1896bae | `eaf00fdcc679ed9a...` |
| the fix reverted | `1.sg11398revert` | 646919831afe (`git revert` of 79ceb84b901c on top of the test) | d548d600bb0c | `a14a1351310911a0...` |

The full hashes are in `build/SHA256SUMS.txt`. All three builds install the same `qubes-gpg-client-wrapper` (sha256 `c6fb055e4b9fb4c4...`).

## Files

| File | What it is |
|---|---|
| `patch/` | the two commits as `git format-patch` wrote them |
| `build/` | the build scripts, the container file, and the commits, trees and hashes of the three builds |
| `scripts/` | every script as it ran in dom0 or in client B |
| `logs/00-build-checks.log` | `make -C src` (with `-Werror`), `bash -n` and `py_compile` on `main` and on each commit |
| `logs/05-setup.log` | templates, qubes and keys |
| `logs/10-arm-stock.log`, `logs/11-arm-fix.log`, `logs/12-arm-revert.log` | the end-to-end runs and normal use, one log per build |
| `logs/20-sops.log` | sops across the update and with mixed versions |
| `logs/integ-stock.log`, `logs/integ-fix.log`, `logs/integ-revert.log`, `logs/integ-full-fix.log`, `logs/30-integ-summary.log` | the repository tests, and their summary |
| `logs/locked-pass.txt` | the time window of these runs, with qubesd restarts and dom0 clock changes during it |
| `logs/90-cleanup-all.log` | the clean-up |
| `logs/first-pass/` | an earlier pass of the same runs. Its sops step hung at the first decryption after the update and was stopped by hand (exit 128). The backend, restarted for the new build, waited for the confirmation it asks once per client. Those scripts answered it only after a fresh keyring, and the scripts in `scripts/` answer it after every start. Its other steps match the runs above. |

## What wasn't covered

- Debian, Ubuntu, Arch and Whonix templates and their packages. Only the Fedora 44 RPM was built and run.
- The Thunderbird and Evolution tests, and openQA.
- `qubes.tests.run` itself, for the reason above.
- GnuPG versions other than 2.4.9 in the qubes.
- The OpenPGP code built into sops, which reads only `~/.gnupg/pubring.gpg`. Client B had none, so sops used gpg, which is the case this change is about.

The models that found the bug and first verified it are listed on the [proof page of the issue](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4c0ba0bce3d57926929375fe2ed5ae2d12b3c315/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md).

Models used: the patch, its test, the test runs and this page by Claude Opus 5.5. Review of the plan, the patch and the final tree by GPT 6.3 Astra. The PR text by Claude Opus 5.5, reviewed by GPT 6.3 Astra.

Written with AI assistance: AI models wrote the fix, its test and this page and ran every test on Qubes OS 4.3.2, and nobody checked them by hand.
