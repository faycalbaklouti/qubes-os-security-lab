# Template and release gates that fail open

Three checks in the Qubes template and release pipeline let bad input through. A template that stable refuses is still uploaded and reported as uploaded. A maintainer key that was removed still signs build commands. Whonix and Kicksecure templates accept extra signing keys. These 12 commits in five repositories make each check fail closed.

None of this breaks package signatures by itself, and no attack was run end to end. These are gates that should refuse and do not, found by reading the code and then shown with the scripts below.

## What breaks

**Stable promotion of a template** (`QubesOS/qubes-builderv2`, `QubesOS/qubes-builderv2-github`). The package publish plugins raise an error when a package has not spent `min-age-days` in testing. `TemplateBuilderPlugin` only logs a critical message and returns. The GitHub upload action sees no error, syncs the repository and posts that the template was uploaded. The template signature was also checked against one `templates/rpmdb` shared by every signing key, where components keep one DB per key.

**Command keyring** (`QubesOS/qubes-builderv2-github`). `qubesbuilder.ProcessGithubCommand` rebuilt the command keyring by merging the old keyring with the files in `keys/`, and only when the directory looked newer. Deleting a maintainer key file never removed the key. A revoked key replaced in place was skipped. On a first run with no keyring the merge failed without a message.

**Template builders** (the Debian builder and the Whonix and Kicksecure template repositories). The Whonix and Kicksecure scripts check that the pinned fingerprint is in `derivative.asc`, but apt trusts every key in that file to sign the repository. The Debian and Ubuntu scripts run `debootstrap` without the option that forces a signature check. Their default mirrors and Ubuntu security sources use plain `http`.

## Changes

| Repository | Change |
|---|---|
| qubes-builderv2 | The template publish stage raises `TemplateError` when the stable gate refuses. The RPM DB for signature checks is `rpmdb/<signing key>`. |
| qubes-builderv2-github | `ProcessGithubCommand` builds the keyring from `keys/` only, in a temporary file moved into place, on every command, and fails the command if the build fails. `AutoActionTemplate` checks that the publish artifact is for this template timestamp and lists the repository before it uploads. |
| qubes-builder-debian | Both `debootstrap` runs get `--force-check-gpg`. The default Debian mirrors and the Ubuntu security and updates sources use `https`. `DEBIAN_MIRRORS` and `REPO_PROXY` still override them. |
| qubes-template-whonix, qubes-template-kicksecure | The build fails unless `derivative.asc` holds the pinned primary key and no other. |

Tests sit in their own commits, after the change they test. The first commit of each test pair keeps the existing tests working with either layout.

## Commits

| Repository | Base | Head | Head tree |
|---|---|---|---|
| QubesOS/qubes-builderv2 | `2dfa6e104f91` | `53b5ce1f3063` | `b221d7cde3fc` |
| QubesOS/qubes-builderv2-github | `6a1359f737ee` | `61abc2bc07bd` | `b897c1cb4799` |
| QubesOS/qubes-builder-debian | `4560d9d14806` | `9a67ecea1ce1` | `42edd0c464a2` |
| Whonix/qubes-template-whonix | `8f1826200a56` | `60bc6b4417dc` | `d173b425b712` |
| Kicksecure/qubes-template-kicksecure | `fe18de50024a` | `d2313a544ee9` | `99a2fc14a854` |

| Repository | Commit | Tree | Subject |
|---|---|---|---|
| QubesOS/qubes-builderv2 | `0547239a0ed0` | `67922e34b978` | tests: find the template RPM DB per signing key |
| QubesOS/qubes-builderv2 | `d76702d1a00a` | `7d9048e8ca3f` | template: fail the stable publish before min-age |
| QubesOS/qubes-builderv2 | `53b5ce1f3063` | `b221d7cde3fc` | tests: cover the template stable publish gate |
| QubesOS/qubes-builderv2-github | `a5ea01e8b3b1` | `1c446d28f369` | tests: trust the test key through the keys directory |
| QubesOS/qubes-builderv2-github | `0d0677d56feb` | `4cef2d4189a1` | github-action: rebuild the command keyring |
| QubesOS/qubes-builderv2-github | `3a85ee91a581` | `b529f11a6e08` | tests: cover rebuilding the command keyring |
| QubesOS/qubes-builderv2-github | `089d4ebf8eea` | `0618b1bb6109` | github-action: upload only a published template |
| QubesOS/qubes-builderv2-github | `61abc2bc07bd` | `b897c1cb4799` | tests: cover the template upload check |
| QubesOS/qubes-builder-debian | `1e008086798f` | `67f86ffd5eef` | template: check the Release file in debootstrap |
| QubesOS/qubes-builder-debian | `9a67ecea1ce1` | `42edd0c464a2` | template: use https for the default mirrors |
| Whonix/qubes-template-whonix | `60bc6b4417dc` | `d173b425b712` | Accept only the pinned signing key in derivative.asc |
| Kicksecure/qubes-template-kicksecure | `d2313a544ee9` | `99a2fc14a854` | Accept only the pinned signing key in derivative.asc |

`trees.json` has the full hashes. The patches are in `patches/<repository>/` and apply in order with `git am` on the base commit.

## Not in this bundle

The Whonix and Kicksecure scripts still default to the `trixie-testers` suite whatever the builder asks for. The expired Whonix key copies in the Debian builder are still there, and so is the unscoped key placement for the Qubes build repository. The legacy builder files still use `http`, because that builder is obsolete.

Whonix and Kicksecure accept changes in their own repositories under their own contribution terms. These two patches need their maintainers' view before anything is sent.

<details><summary><strong>Testing and verification</strong></summary>

Everything ran on a Linux x86_64 workstation with `./verify.sh`. The script unpacks each repository at its base commit and at the patched head, runs the same harness on both, and exits with an error if a result differs from what it expects. It reported 51 checks as expected.

| Change | Before | After |
|---|---|---|
| Template gate | `run()` returns `None` after 1 day in testing | `TemplateError` |
| RPM DB | A DB of another key passes the check | `Failed to find RPM DB path` |
| Upload action | The unpublished template is reported as uploaded; an artifact of an earlier build or an empty one is not checked | The upload is reported as failed and nothing is synced; an old or empty artifact does not count as published |
| Keyring | No keyring on first run, removed key trusted, replaced key skipped | Keyring built, removed key untrusted, replaced key applied |
| `derivative.asc` | Pinned key plus an extra key is accepted | Rejected, pinned key alone is still accepted |
| `debootstrap` | 2 runs without `--force-check-gpg` in each template | Both runs have it |
| Mirrors | `http` fallbacks | `https` only |

New unit tests fail on the original code and pass on the patched code. The lint checks (`bash -n`, `shellcheck`, `black -l80`, `mypy`) show no new findings. The existing `mypy` error in `component.py`, the `black` hunks in `tests/test_cli.py` and the network test in `tests/test_pipeline.py` are the same before and after.

Not tested:
- No Qubes OS system was used and no template was built, so a real `debootstrap` run, a Whonix or Kicksecure build, and a real stable promotion are untested.
- The keyring tests use a small script in place of `sq`. They check the shell logic, and a run with the real `sq` is still to do.
- The Qubes-only tests in `tests/test_cli.py` and `tests/test_rpc.py` were edited but not run.
- Each harness copies the checked code block out of the script and runs it with stand-ins, so it does not run the full build scripts.
- The patches have not had a code review by a model of another family yet.

</details>

<details><summary>Trace: template gate and RPM DB</summary>

```text
--- before (original code)
publish to templates-itl after 1 day in testing: returned None, no error, the caller sees success
publish with an RPM DB of another key: DB ACCEPTED, went on and stopped later
--- after (patched code)
publish to templates-itl after 1 day in testing: TemplateError: fedora-43-minimal: Refusing to publish to 'templates-itl' as template is not uploaded to 'templates-itl-testing' for at least 5 days.
publish with an RPM DB of another key: refused: fedora-43-minimal: Failed to find RPM DB path.
```

</details>

<details><summary>Trace: upload of an unpublished template</summary>

```text
--- before (original code)
E         - failed
FAILED tests/test_unit.py::test_action_template_upload_fails_when_not_published
FAILED tests/test_unit.py::test_action_template_is_published_to_ignores_stale_artifact
FAILED tests/test_unit.py::test_action_template_is_published_to_ignores_empty_artifact
3 failed, 1 passed, 15 deselected in 0.44s
--- after (patched code)
4 passed, 15 deselected in 0.39s
```

</details>

<details><summary>Trace: command keyring</summary>

```text
--- before (original code)
first run: NO KEYRING, commands cannot be verified
removed key: STILL TRUSTED
replaced key: UPDATE SKIPPED, old key stays trusted
--- after (patched code)
first run: keyring created
removed key: no longer trusted
replaced key: update applied
```

</details>

<details><summary>Trace: pinned key in derivative.asc</summary>

```text
## qubes-template-whonix
--- before (original code)
key file with only the pinned key: accepted
key file with the pinned key and an extra key: accepted
key file with only an unpinned key: REJECTED
--- after (patched code)
key file with only the pinned key: accepted
key file with the pinned key and an extra key: REJECTED
key file with only an unpinned key: REJECTED
## qubes-template-kicksecure
--- before (original code)
key file with only the pinned key: accepted
key file with the pinned key and an extra key: accepted
key file with only an unpinned key: REJECTED
--- after (patched code)
key file with only the pinned key: accepted
key file with the pinned key and an extra key: REJECTED
key file with only an unpinned key: REJECTED
```

</details>

<details><summary>Trace: debootstrap and mirrors</summary>

```text
## template_debian
--- before (original code)
default mirrors:
  https://deb.debian.org/debian
  http://deb.debian.org/debian
  http://ftp.us.debian.org/debian
  http://ftp.ca.debian.org/debian
debootstrap runs: 2
  WITHOUT --force-check-gpg
  WITHOUT --force-check-gpg
--- after (patched code)
default mirrors:
  https://deb.debian.org/debian
  https://ftp.us.debian.org/debian
  https://ftp.ca.debian.org/debian
debootstrap runs: 2
  with --force-check-gpg
  with --force-check-gpg
## template_ubuntu
--- before (original code)
default mirrors:
  https://fr.archive.ubuntu.com/ubuntu
debootstrap runs: 2
  WITHOUT --force-check-gpg
  WITHOUT --force-check-gpg
ubuntu security and updates sources:
  deb http://archive.ubuntu.com/ubuntu noble-security
  deb http://archive.ubuntu.com/ubuntu noble-updates
--- after (patched code)
default mirrors:
  https://fr.archive.ubuntu.com/ubuntu
debootstrap runs: 2
  with --force-check-gpg
  with --force-check-gpg
ubuntu security and updates sources:
  deb https://archive.ubuntu.com/ubuntu noble-security
  deb https://archive.ubuntu.com/ubuntu noble-updates
```

</details>

<details><summary>Trace: lint and unit tests</summary>

```text
=== Syntax and lint of the touched files
PASS bash -n qubes-builderv2-github/lib/functions.sh
PASS bash -n qubes-builderv2-github/rpc-services/qubesbuilder.ProcessGithubCommand
PASS bash -n qubes-builder-debian/template_debian/01_install_core.sh
PASS bash -n qubes-builder-debian/template_debian/distribution.sh
PASS bash -n qubes-builder-debian/template_debian/vars.sh
PASS bash -n qubes-builder-debian/template_ubuntu/01_install_core.sh
PASS bash -n qubes-template-whonix/whonix-gateway/04_install_qubes_post.sh
PASS bash -n qubes-template-kicksecure/kicksecure/04_install_qubes_post.sh
PASS shellcheck lib/functions.sh: 0 findings before, 0 after
PASS shellcheck rpc-services/qubesbuilder.ProcessGithubCommand: 0 findings before, 0 after
PASS black -l80 qubes-builderv2/tests/test_cli.py: 3 hunks before, 3 after
PASS black -l80 qubes-builderv2/tests/test_pipeline.py: 0 hunks before, 0 after
PASS black -l80 qubes-builderv2/qubesbuilder/plugins/template/__init__.py: 0 hunks before, 0 after
PASS black -l80 qubes-builderv2-github/githubbuilder/action.py: 0 hunks before, 0 after
PASS black -l80 qubes-builderv2-github/tests/test_unit.py: 0 hunks before, 0 after
PASS black -l80 qubes-builderv2-github/tests/test_keyring.py: 0 hunks before, 0 after
PASS black -l80 qubes-builderv2-github/tests/test_rpc.py: 0 hunks before, 0 after
PASS mypy qubes-builderv2: 1 errors before, 1 after
PASS mypy qubes-builderv2-github: 0 errors before, 0 after
=== Unit tests
--- qubes-builderv2 tests/test_pipeline.py before
FAILED tests/test_pipeline.py::test_fetch_runs_independently_per_component - ...
1 failed, 9 passed, 1 warning in 2.70s
--- qubes-builderv2 tests/test_pipeline.py after
FAILED tests/test_pipeline.py::test_fetch_runs_independently_per_component - ...
1 failed, 11 passed, 1 warning in 2.74s
PASS after: only the fetch test that needs the network fails
--- qubes-builderv2-github tests/test_keyring.py and tests/test_unit.py after
23 passed in 0.63s
PASS after: keyring and unit tests pass
ALL CHECKS AS EXPECTED
```

</details>

<details id="models-used"><summary>Models used</summary>

- `Gemini 4 Neon`: discovery and review of the findings.
- `Claude Sonnet 5.5`: patches, tests, harnesses and this text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests, harnesses and this text, and every check ran as a script.
