# Small fixes for split-GPG signing, template builders, the installer, Salt and Ansible

Sixteen small bugs in eleven Qubes OS repositories have a fix and a test here. Every new test fails on the current upstream code and passes with its fix. Each fix is its own commit and each test is its own commit.

Nothing here was sent upstream. The patches are written so a maintainer can take them one finding at a time. Each finding applies alone to the upstream branch listed below. The one exception is finding 9, whose test extends the test file of finding 8.

## What is fixed

| # | Repository | What goes wrong today | Who notices |
|---|---|---|---|
| 1 | `qubes-app-linux-gpg-sign` | The signer upper-cases a lowercase fingerprint, so a qrexec deny or ask rule for the upper-case form does not match the lowercase spelling of the same key. | Anyone who denies one key and allows the others with a wildcard rule |
| 2 | `qubes-builder-rpm` | `/.qubes-relabeled` is created with mode 0022 (`umask 0755`). | Every Fedora template with SELinux policy |
| 3 | `qubes-builder-rpm` | `yumGroupInstall` installs from the cache without `group`, and `verifyPackages` rejects every signed package on RPM 4.14 and later. | Anyone who calls these helpers |
| 4 | `qubes-builder-archlinux` | The bootstrap tarball is checked against the builder's default GnuPG keyring, and `die()` calls an undefined `error`. | Arch Linux template builders |
| 5 | `qubes-builderv2-github` | A signed Upload-component command for several distributions is refused, words after `all` are accepted, and an inherited `PYTHONPATH` removes the builder directory. | Release managers and build servers |
| 6 | `qubes-builderv2-github` | `cleanup-updates-status` closes an older issue as superseded even if the newer build failed. | The updates-status tracker |
| 7 | `qubes-builderv2-github` | `BuildLog` leaves an empty log file when the `.xz` name is taken, a build whose log has bytes that are not UTF-8 counts as done, and the webhook secrets are compared with `!=`. | Build servers |
| 8 | `qubes-core-admin-addon-whonix` | Adding a Whonix-Workstation disposable template raises `KeyError` when its template's default disposable is not a Whonix one. | Whonix users who make a disposable template |
| 9 | `qubes-core-admin-addon-whonix` | `whonix-default-gw` and `whonix-default-dispvm` ignore an AppVM, because its `whonix-gw` or `whonix-ws` feature comes from its template. | Whonix users who name a custom gateway or disposable template |
| 10 | `qubes-anaconda-addon` | A root file system on a whole USB disk is not detected, USB keyboard names are not escaped in the notice, the spoke resets the preload choice, and writing the kickstart section can raise `TypeError`. | People who install Qubes OS from a USB disk |
| 11 | `qubes-anaconda` | An LTS kernel whose version starts the version of `kernel-latest` makes the installer pull in `kernel-latest`. | Installer image builds |
| 12 | `qubes-mgmt-salt-dom0-update` | `pkg.latest_version` passes `available` to dnf5 and crashes with `TypeError` on failure, and the module loads for any virtual subtype that is a substring of `xen dom0`. | dom0 Salt users |
| 13 | `qubes-mgmt-salt-dom0-update` | The DSA-6607 mitigation of `update.qubes-vm` is skipped on Ubuntu templates. | Ubuntu templates |
| 14 | `qubes-mgmt-salt-base` | `Status` returns the stdout as stderr, and `update()` fails on Python 3.10 and later. | Salt modules that use these helpers |
| 15 | `qubes-mgmt-salt-base-topd` | `top.disable` raises `ValueError` when two file roots hold a disabled top file with the same path. | Salt users with several file roots |
| 16 | `qubes-ansible-collections` | A path with a single quote breaks `bind-dirs.conf` and runs shell code at boot, a relative path creates `/rw/bind-dirsetc/...`, and a string `rc_local_lines` is cut at every comma. | Users of the `bind_dirs` and `qsvc` playbooks |

Finding 1 is the only one with a security angle. A qube that may use the signing service for any key except one denied key can sign with the denied key by writing the fingerprint in lowercase. The package is optional and not installed by default, and a policy that allows only named keys is not affected. It is a hardening fix.

## What was left out, and why

- Finding 3 stops at the two helper functions. The same mistakes in the old builder v1 script `prepare-chroot-base` of `qubes-builder-archlinux` were not touched, because that builder is not supported anymore.
- Finding 7 does not change the commit links in `notify_issues.py`. The format string has a double dash, but none of the comment templates that receive it use the text.
- Finding 9 does not change what happens when a qube gets a Whonix template, or when `whonix-ws` or `whonix-gw` is set by hand. Open pull requests 32 and 33 of `qubes-core-admin-addon-whonix` rework the same handlers. The patches here apply on top of both.
- Finding 10 leaves out nothing from the report.
- Finding 12 fixes `latest_version` and `__virtual__`. The report also named the line parser of `_yum_pkginfo` and the color suffix of `_sanitize_output`. Both depend on how dnf5 prints its progress lines, and this could not be checked against a real dom0, so they are not changed.
- Finding 14 does not touch `get_fnargs`. Nothing calls it, and it uses a Salt function that no longer exists. `_modules/qubes.py` has the same `collections.Mapping` mistake as `update()`. It is not changed here to avoid a second patch for the same line of work in another file.
- Finding 15 leaves out the broken symlink part of the report. Open pull request 18 of `qubes-mgmt-salt-base-topd` already changes `os.path.exists` to `os.path.lexists` in `disable()`. Only the `ValueError` is fixed here. Both apply together.
- `qubes-core-admin-addon-kicksecure` has no patch. Its open draft pull request 4 changes the same handler.

## Tests

Each test is a plain script or unit test in the repository's own `tests/` directory. `qubes-mgmt-salt-dom0-update` and `qubes-mgmt-salt-base` use `unittests/`, because their packages install `tests/` as part of the formula.

| # | Test | Needs |
|---|---|---|
| 1 | `tests/test-fingerprint-case.sh` builds the signer with ASan and UBSan and runs it with a fake `gpg` | gcc |
| 2, 3 | `tests/test-relabel-mode.sh`, `tests/test-distribution.sh` | bash |
| 4 | `tests/test-bootstrap-keyring.sh`, `tests/test-chroot-die.sh` | gpg, tar, root for the second one |
| 5 to 7 | three pytest files under `tests/` | pytest, PyGithub, Flask, network for `qubes-builderv2` |
| 8, 9 | `tests/test_extension.py` | Python only |
| 10 | `tests/test_addon.py` | Python with `gi` |
| 11 | `tests/test_kernel_requirements.py` takes the function out of the patch file | Python only |
| 12 to 15 | `unittest` files | Python with Salt |
| 16 | `tests/test_local.py` runs `ansible-playbook` on localhost | ansible-core |

The ASan and UBSan build uses `-Wall -Wextra -Werror`.

## How it was checked

`verify.sh` clones each repository, applies the patches in file name order and compares the tree with `trees.json`. It runs every test on the final tree with the production files put back to the upstream state, then on the final tree. It also applies every finding alone, runs `shellcheck` on the new shell tests, and applies the patches on top of the open pull requests and the earlier patches in `compat/`. The result is in `verification.log`.

The Whonix extension, the Salt modules, the installer add-on and the Ansible role were tested with fakes or on localhost. None of them was installed on a running Qubes OS system, no template was built, and the installer patch was not applied to the upstream Anaconda tarball. The one-line edit to patch 0039 keeps its hunk sizes, so it should still apply.

The commit messages and the shape of each finding pass `style-check` with no failures (`style-check.log`). Findings 5, 7, 9, 10, 12 and 13 get warnings about the size of the tests next to the fix. Finding 5 also warns that two lines of an existing test file changed. They are the import lines of `tests/test_rpc.py`, which now also imports what the dispatch test needs.

## Files

- `NN_a-*.patch` is a fix and `NN_b-*.patch` is its test. A number after the letter, as in `04_a2`, means the fix has several commits.
- `trees.json` lists the base commit, the tree after every patch and the final tree of each repository.
- `compat/` holds the earlier patches that `verify.sh` applies together with ours.
- `verify.sh`, `verification.log` and `style-check.log`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Wrote the 43 patches, the tests and this page, and ran every check | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Reviewed the code, the shapes, the tests, the packaging and the text | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this page and ran every check, Gemini 4 Carbon reviewed the code, shapes, tests and text, and nothing was checked by hand.
