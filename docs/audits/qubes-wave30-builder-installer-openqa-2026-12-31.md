# Audit update 31 December 2026: Wave 30, builder, templates, installer and openQA

Wave 30 found no Qubes security bulletin. It adds 34 defensive commits in 10 unique repositories, split into three tracker-only bundles: 23 minimal fixes and 11 separate test commits. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system. The [model list](#models-used) names every model.

The worst bug is in the template release path. The stable gate for a template only logs a message and returns, so a template that stable refuses is still uploaded and reported as uploaded. A second gate has the same shape. A maintainer key that was removed from the command keyring still signs build commands. Both fixes make the check refuse.

| Bundle | Repositories | Commits | Fixes | Tests | Commit |
|---|---:|---:|---:|---:|---|
| [qubes-defensive-builderv2-tagreplay-winsign-sourcehash-20261231](../../proofs/qubes-defensive-builderv2-tagreplay-winsign-sourcehash-20261231) | 1 | 12 | 7 | 5 | `e520105bbf53` |
| [qubes-defensive-buildergh-keyring-template-gates-20261231](../../proofs/qubes-defensive-buildergh-keyring-template-gates-20261231) | 5 | 12 | 7 | 5 | `2c870340bd56` |
| [qubes-defensive-openqa-anaconda-installer-usb-20261231](../../proofs/qubes-defensive-openqa-anaconda-installer-usb-20261231) | 5 | 10 | 9 | 1 | `ae892d226339` |

`QubesOS/qubes-builderv2` is the only repository that appears in two bundles, so the 11 repository slots of the table (1 + 5 + 5) cover 10 unique repositories. The commit counts come from the patch files of each bundle: 7 + 7 + 9 fixes and 5 + 5 + 1 tests.

## Why nothing went to qubes-issues

New upstream submissions are paused, so every commit stays in our tracker. None of the bugs has a demonstrated security impact on a default Qubes OS install, so none meets the bar for `QubesOS/qubes-issues`.

- **Builder and release gates** matter on the build hosts and release pipeline of the project. A replayed tag needs a mirror that serves old content, and an oversized Windows signing input needs a caller that sends it. None of this reaches an installed system.
- **Template scripts** accept more keys or weaker mirrors than they should. No attack was run, and the pinned keys and the repository checks still stand.
- **openQA, Salt and installer tooling** concern CI services, test runs, ISO composes and first boot defaults. The effect is a weaker check or a wrong default, not access across qubes.

## Bundle 1A: tag replay, signing, source hash and template signatures

One repository, `QubesOS/qubes-builderv2`, with 12 commits: 7 fixes and 5 tests.

| What breaks | Fix | Commits |
|---|---|---:|
| A signed tag on the same commit passes for another requested tag, so a mirror can serve an older release under a newer name. | The fetch plugin passes `--git-tag` and the script requires a verified tag object with exactly that name. | 1 |
| The tag verification script stops the `gpg-agent` of the user who runs it. | Kill only the temporary agent. | 1 |
| `WinSign.Sign` and `WinSign.Timestamp` cut input above 100,000,000 bytes and sign the cut file. | Reject input of 100MiB or more. | 1 |
| `qubes-pesign@.service` has two stray shell lines. | Remove them. No test. | 1 |
| The source hash follows symlinks out of the component. | Hash the target of a symlink and never read through it. | 1 |
| The source hash ignores anchored and directory `.gitignore` patterns. | Match names relative to the directory of that file, as git does. | 1 |
| Locally built template RPMs reach the ISO build without a signature check. | Check each one on the controller with a fresh RPM database that holds only the configured key. | 1 |
| Tests for the five groups above | New tests in their own commits, plus one commit that adjusts an existing test argument. | 5 |

Not changed: `rpc/qubesbuilder.PESign` has the same size check and needs the same one word change. The source hash of a component with symlinks or anchored patterns changes once, so its stages run again once. Without a configured signing key the installer plugin only logs a warning for local templates.

## Bundle 1B: template and release gates that fail open

Five repositories with 12 commits: 7 fixes and 5 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-builderv2` | The template publish stage returns after a critical log line when stable refuses, and the signature check uses one RPM database shared by every key. | Raise `TemplateError` before the min-age gate passes, and use one database per signing key, with a test. | 3 |
| `QubesOS/qubes-builderv2-github` | The command keyring is merged from the old keyring and only when `keys/` looks newer. A deleted key stays trusted and a replaced key is skipped. | Build the keyring from `keys/` only, in a temporary file, on every command, with a test. | 3 |
| `QubesOS/qubes-builderv2-github` | The upload action reports a template as uploaded when it was never published. | Check that the artifact belongs to this template timestamp and list the repository first, with a test. | 2 |
| `QubesOS/qubes-builder-debian` | Both `debootstrap` runs skip the forced signature check. | Add `--force-check-gpg` to both runs. | 1 |
| `QubesOS/qubes-builder-debian` | The default Debian mirrors and Ubuntu update sources use plain `http`. | Use `https`. `DEBIAN_MIRRORS` and `REPO_PROXY` still override. | 1 |
| `Whonix/qubes-template-whonix` | The script checks that the pinned key is in `derivative.asc`, but apt trusts every key in that file. | Fail unless the file holds the pinned primary key and no other. | 1 |
| `Kicksecure/qubes-template-kicksecure` | Same extra key problem as Whonix. | Same check. | 1 |

The two Whonix and Kicksecure patches need their maintainers' view before anything is sent, as those projects take changes under their own terms.

## Bundle 2: openQA, Salt, Anaconda and installer

Five repositories with 10 commits: 9 fixes and 1 test.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/openqa-tests-qubesos` | The trigger service accepts every PR comment, because its pattern can match zero characters. | Use `re.fullmatch()` with a non-empty character set and answer HTTP 400. | 1 |
| `QubesOS/openqa-tests-qubesos` | The update helpers switch signature checks off or import the wrong key, and use `http`. | Turn `gpgcheck` on, save the key where the repository reads it, use `https` and `curl -f`. | 1 |
| `QubesOS/openqa-tests-qubesos` | `split_logs.py` can write outside its output directory, crashes on a failed `setUpClass`, and does not know April. | Keep paths inside the directory and fix the other two. `convert_junit.py` accepts class names without a dot. | 1 |
| `QubesOS/openqa-tests-qubesos` | The new checks above have no tests. | Add tests for the comment check and the log tools. | 1 |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | The USB keyboard state misses `rd.qubes.hide_all_usb` right after an opening quote, so dom0 keeps hiding the USB controllers. | Match the option after the quote. | 1 |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | When `sys-usb` and `sys-net` are one qube, the state passes every PCI device with no-strict-reset and lacks the `sys-net` include. | Pass only USB controllers and include the `sys-net` state. | 1 |
| `QubesOS/qubes-anaconda` | Users made in the text installer miss the `qubes` group. | A new queue patch adds every created user to `qubes` and the first user to `wheel`. | 1 |
| `QubesOS/qubes-initial-setup` | A partly configured system skips user creation. | Skip only when all requested users and groups exist. | 1 |
| `QubesOS/qubes-installer-qubes-os` | `rpm_verify` treats a missing file as verified, misreads rpm 4.14 output, and breaks with `NO_SIGN=1` under `sh` or through the top-level symlink. | Fail on a missing file and read the new output, with the other two cases fixed. | 1 |
| `QubesOS/qubes-installer-qubes-os` | The online compose kickstart files use `http` for `yum.qubes-os.org`. | Use `https`. | 1 |

Not changed: the report that `split_logs.py` stamps Xen console lines with the wrong time zone is not a defect, because xenconsoled writes local time. `update_templates.pm` still installs locally supplied test packages with `--nogpgcheck`, as their signing key is not known here. Further input checks in the trigger service and result parser stay as follow-ups.

## What was and was not tested

All checks ran as unit tests and harnesses on a Linux build host. They fail on the base commits and pass with the patches. No patch ran on a live Qubes OS system, so there was no ISO build, template build, stable promotion, Salt run on a dom0 or installation. The Whonix and Kicksecure checks and the keyring tests use stand-ins for the real scripts and for `sq`. Ten installer tests of Bundle 1A fail the same way on the base because the builder container image is missing. The openQA, Salt and installer changes ran with stubs of their services.

<details id="models-used"><summary>Models used</summary>

| Step | Models |
|---|---|
| Builder and template discovery, Bundle 1B review, report review | Gemini 4 Neon |
| Installer and openQA discovery, Bundle 1A and Bundle 2 review | Gemini 4 Carbon |
| Patches, tests, harnesses and this report | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote patches, tests and text, and Gemini 4 Carbon and Neon reviewed them.
