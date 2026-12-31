# qubes-builderv2: tag replay, signing truncation, source hash and template signature fixes

A build can use or sign something other than what the maintainer meant, and the existing checks still pass. A mirror can serve an older release under a newer tag name and the signed tag check accepts it. The Windows signing services silently cut any input above 100,000,000 bytes and sign the cut file. The source hash follows symlinks out of the component and ignores anchored `.gitignore` patterns. Locally built template RPMs reach the ISO build without a signature check. The tag verification script also stops the `gpg-agent` of the user who runs it.

This bundle has 12 commits for `QubesOS/qubes-builderv2`. Every fix has its tests in a separate commit.

## What changes

| Problem | Fix commit | Test commit |
|---|---|---|
| A signed tag on the same commit passes for another requested tag | `6e07b8d` | `91cd44f` |
| The verification script stops the caller's `gpg-agent` | `c2cdece` | `91cd44f` |
| `WinSign.Sign` and `WinSign.Timestamp` sign a truncated file | `bb9e57d` | `747a868` |
| `qubes-pesign@.service` has two stray shell lines | `776c2c2` | none |
| The source hash follows symlinks | `f428bbe` | `0a52206` |
| The source hash ignores anchored and directory `.gitignore` patterns | `1488654` | `0a52206` |
| Local template RPMs are not signature checked | `0a32e82` | `238b03b` |

The fetch plugin now passes `--git-tag` for a pinned tag. The script requires a verified tag object whose signed header has exactly the requested name. A lightweight tag, or a ref that points at the signed object of another tag, is rejected.

The two WinSign services read up to 100MiB, so the existing size check rejects input of 100MiB or more. Smaller input is passed on whole.

The source hash stores the target of a symlink and does not read through it. It checks `is_symlink()` before `is_dir()` everywhere, so a symlink is never stat-ed through. It matches `.gitignore` names relative to the directory of that file, with a trailing slash for directories, as git does.

The installer plugin checks each locally built template RPM on the controller. It uses a fresh RPM database that holds only the configured signing key, so a key of another repository cannot vouch for the template.

## Commits and trees

Base is `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03`. The patches are in `patches/qubes-builderv2/` and every hash is also in `trees.json`.

| # | Commit | Tree | Subject |
|---|---|---|---|
| 1 | `69b5683` | `c441f9a` | tests: add git_tag to get-and-verify-source test args |
| 2 | `c2cdece` | `ed576b2` | fetch: kill only the temporary gpg-agent |
| 3 | `6e07b8d` | `ab9a6d2` | fetch: require the signed tag to carry the requested name |
| 4 | `91cd44f` | `d12b4f9` | tests: check signed tag name and gpg-agent handling |
| 5 | `bb9e57d` | `63a42c9` | windows: reject signing input of 100MiB or more |
| 6 | `776c2c2` | `9d23db8` | Drop stray lines from qubes-pesign@.service |
| 7 | `747a868` | `7226355` | tests: check WinSign services reject oversized input |
| 8 | `f428bbe` | `931ce06` | Do not follow symlinks when hashing component sources |
| 9 | `1488654` | `d20d0fd` | Match .gitignore patterns relative to the component |
| 10 | `0a52206` | `a2fbb53` | tests: check source hash with symlinks and .gitignore |
| 11 | `0a32e82` | `ed2ab1d` | installer: verify locally built templates before copy-in |
| 12 | `238b03b` | `a4a451e` | tests: check installer rejects badly signed local templates |

## Not changed

- `rpc/qubesbuilder.PESign`, `qubesbuilder/cli/cli_list_deps.py` and the publish plugins are untouched. The `PESign` service has the same 100MB size check and needs the same one-word change.
- `scripts/verify-templates` still imports the keys of all repositories into one RPM database for downloaded templates. Only the new check for local templates uses one key.
- A `*` line in `.gitignore` still excludes every file from the hash, as it does in git.
- The source hash of a component with symlinks or anchored `.gitignore` patterns changes once, so its stages run again once.
- Without a configured signing key the installer plugin only logs a warning for local templates.

<details><summary><strong>Testing and verification</strong></summary>

I ran everything on a Linux workstation with Python 3.12.3, pytest 7.4.4, git 2.43.0, GnuPG 2.4.4 and RPM 4.18.2. This is not a Qubes OS system.

`verify.sh` next to this file rebuilds the before and after runs in two temporary checkouts and writes `verification.log`. The before run puts the new test files on the unmodified base.

| Check | Base source | Patched source |
|---|---|---|
| 18 new tests | 16 fail, 2 pass | 18 pass |
| `test_objects.py`, `test_scripts.py` and `test_installer.py` | 80 pass, 10 fail | 98 pass, 10 fail |
| `black -l80 --check` on changed `qubesbuilder` files | not run | passes |
| `mypy qubesbuilder` | 1 error in `component.py` | the same error |
| `bash -n` and `shellcheck` on both WinSign services | not run | pass |
| `systemd-analyze verify qubes-pesign@.service` | 2 unknown key warnings | none |

The 10 failing installer tests fail the same way on the base. They need the `qubes-builder-fedora` container image, which is not available here.

Two new tests pass on the base. One is the plain `--git-tag` case, which guards against the new option breaking a normal signed tag. The other hashes a component with a `.gitignore` and a symlink loop (`a` and `b` pointing at each other) and checks that no `OSError` is raised, so it guards the new symlink check order.

Not tested: a full ISO build, a run on Qubes OS, and the `gpg-agent` stop with the real agent of a logged in user. The gpg-agent test uses a `gpgconf` wrapper that records `GNUPGHOME` and then runs the real binary. The WinSign tests replace `osslsigncode` with a script that copies the payload. I did not check that each commit passes on its own.

</details>

<details><summary>Before: new tests on the base source</summary>

```
FAILED tests/test_scripts.py::test_repository_git_tag_lightweight_replay
FAILED tests/test_scripts.py::test_repository_git_tag_retargeted
FAILED tests/test_scripts.py::test_repository_kills_only_temporary_gpg_agent
FAILED tests/test_scripts.py::test_winsign_accepts_input_below_limit[Sign]
FAILED tests/test_scripts.py::test_winsign_rejects_input_at_or_above_limit[104857600-Sign]
FAILED tests/test_objects.py::test_component_source_hash_does_not_follow_symlinks
FAILED tests/test_objects.py::test_component_source_hash_gitignore_relative_to_component
FAILED tests/test_installer.py::test_installer_verify_local_template_not_signed[unsigned]
FAILED tests/test_installer.py::test_installer_copy_in_local_template_not_signed[toto]
16 failed, 2 passed, 90 deselected in 8.40s
```

</details>

<details><summary>After: the same tests on the patched source</summary>

```
18 passed, 90 deselected in 7.75s
```

</details>

<details><summary>Regression: complete modified test files and lint</summary>

```
base:    10 failed, 80 passed in 58.91s
patched: 10 failed, 98 passed in 62.83s
black -l80 --check: 4 files would be left unchanged
systemd-analyze verify (base): Unknown key name 'binds+' in section 'Service', ignoring.
systemd-analyze verify (patched): no unknown key warnings
```

</details>

<details id="models-used"><summary>Models used</summary>

- Gemini 4 Neon found the problems.
- Claude Sonnet 5.5 wrote the patches, the tests and this text.
- Gemini 4 Carbon reviewed the findings.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests and this text, and scripts ran every test and check.
