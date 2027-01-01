# Defensive hardening for Split-GPG, Whonix and the dom0 Salt formulas

These are 29 commits in six Qubes OS repositories: Split-GPG, the Whonix addon of core-admin, and four dom0 Salt formulas. They fix input handling, state handling and test-mode bugs. None of them is presented as a security fix with a demonstrated attack, and none is a QSB candidate. Each fix has tests in separate commits, and every test that fails on the base passes on the head. The patches sit next to this file as `git format-patch` mail files, and [`verification.log`](verification.log) holds the full run.

| Repository | Base | Head | Verified head tree |
|---|---|---|---|
| `QubesOS/qubes-app-linux-split-gpg` | `7cf73390709f` | `c89250cb2eac` | `3c8a7ed5696385eb54b23f586ab3ec38b6bd5366` |
| `QubesOS/qubes-core-admin-addon-whonix` | `cc2b3689c8e0` | `19c46a55561c` | `8623aeebaf8215101e6fbbc3216f1adbe468c787` |
| `QubesOS/qubes-mgmt-salt-dom0-update` | `320420b88ee3` | `8b45995fec1f` | `73c679020ee4b8c2667634f36fc34375d3a4e940` |
| `QubesOS/qubes-mgmt-salt-dom0-qvm` | `763d186277bb` | `6a3cbeb093eb` | `03a379c3f2931d9f181291202340551f29636ee6` |
| `QubesOS/qubes-mgmt-salt-base-topd` | `2faac0e0b4a0` | `bf419ae8f706` | `0a2db9a87835e3a4483a27ad3928b6df8356bf37` |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | `e0836d5424d9` | `1197bf948059` | `5b274f280390a7458ea5f2a3f389b126e479fe4b` |

Nothing has been pushed or sent upstream. The bundle stays in this tracker. Each series applies to its base with `git am` and gives exactly the head tree above, and `git diff --check` passes on all six. [`MANIFEST.json`](MANIFEST.json) lists every commit with its patch file and its tests.

## What each series changes

**Split-GPG** ([import fix](0001-qubes-app-linux-split-gpg--qubes.GpgImportKey-refuse-secret-keys-neutralize-hel.patch), [option fixes](0004-qubes-app-linux-split-gpg--gpg-client-wrapper-parse-options-after-import-as-usu.patch))

`qubes.GpgImportKey` now imports a key only when a successful listing shows a public key and no secret key or subkey. Secret keys, mixed input, garbage and a failed listing are refused. The photo viewer from `gpg.conf`, the directory manager and the PIN entry program no longer run during the listing or the import. The client wrapper accepts `-v` inside bundled short options. It reads options after `--import` the way `gpg` does. It refuses import options that would show or export keys instead of importing them. It also refuses a trailing option that lacks its argument, before anything is imported.

**Whonix addon** ([candidate check](0006-qubes-core-admin-addon-whonix--Check-default-NetVM-and-DispVM-candidates-before-usi.patch), [feature events](0007-qubes-core-admin-addon-whonix--Update-tags-of-dependent-qubes-when-a-Whonix-feature.patch))

The default NetVM and default disposable template are now checked before use. A gateway must provide network, and a disposable template must be a disposable template and a workstation. Tags of dependent qubes now follow changes of the Whonix features. The cases are a feature set or deleted on a template, an override deleted on a standalone qube or disposable template, and a disposable that copies its features before it is in the qube collection. Creating a disposable from a template with a local feature no longer fails.

**Dom0 update formula** ([repoid and release](0009-qubes-mgmt-salt-dom0-update--Accept-before-the-repoid-and-and-in-the-release.patch), [line parser](0010-qubes-mgmt-salt-dom0-update--Parse-package-output-by-line-not-as-one-token-stream.patch))

The package output parser now accepts an at sign before the repo name and a tilde or caret in the release. The parser reads the output line by line, so a short banner or a trailing space no longer shifts the columns.

**Dom0 qvm formula** ([argv lists](0012-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-pass-argv-lists-to-run-not-joined-str.patch), [test mode](0017-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-do-not-change-devices-in-test-mode.patch))

The qvm execution module passes argument lists to `run()` instead of joined strings, so values with spaces survive. It tests the normalized name when it reads preferences. It fixes the command line arguments of device attach and detach. A state may now list a device without options. The assignment to detach is built with `new()`. In test mode it no longer changes devices or preferences. The documentation of `qvm.features` now shows the form that works, `set='[{feature: value}]'`. Salt binds `feature=value` to a keyword argument, so the other form cannot work. A test covers both forms.

**Topd** ([path segments](0021-qubes-mgmt-salt-base-topd--toputils-match-the-saltenv-on-whole-path-segments.patch), [other environments](0024-qubes-mgmt-salt-base-topd--topd-read-enabled-tops-of-other-environments-in-get_.patch))

`toputils` matches the saltenv on whole path segments, not as a pattern, so a directory that merely ends in the name or a name with regex characters no longer matches. An unknown top is reported as not found. `status()` passes the right arguments, and `get_top()` reads enabled tops of other environments and renders them in their own environment.

**VM formulas** ([usb-keyboard](0026-qubes-mgmt-salt-dom0-virtual-machines--qvm.usb-keyboard-fail-when-the-keyboard-pillar-is-mi.patch), [audio policy](0027-qubes-mgmt-salt-dom0-virtual-machines--qvm.sys-audio-use-the-configured-name-in-the-policy.patch), [template.jinja](0028-qubes-mgmt-salt-dom0-virtual-machines--template.jinja-do-not-merge-pillar-keys-into-the-qub.patch))

`qvm.usb-keyboard` now fails and changes nothing when the keyboard pillar is missing. Before, it wrote both an allow and a deny rule and doubled the boot flag on a repeat run. `qvm.sys-audio` uses the configured qube name in the policy, and `template.jinja` no longer merges pillar keys into the qube settings.

## How it was checked

For each repository the final tests were copied onto the untouched base and run, then run again on the head, with `pytest` 7.4.4 on Python 3.12.3, Salt 3008.7 and GnuPG 2.4.4.

| Series | Failed on base | Passed on both | Passed on head |
|---|---:|---:|---:|
| Split-GPG | 6 | 2 | 8 |
| Whonix addon | 10 | 0 | 10 |
| Dom0 update | 5 | 2 | 7 |
| Dom0 qvm | 7 | 1 | 8 |
| Topd | 10 | 1 | 11 |
| VM formulas | 3 | 7 | 10 |
| Total | 41 | 13 | 54 |

All 54 tests pass on the heads and none was skipped. The 13 tests that pass on both are regression guards for behavior that must not change. Beyond the test suites:

Packaging: `rpmbuild` with `check-files` finished without unpackaged files on the base and the head of the five Python and Salt repositories. The Split-GPG C build needs Qubes libraries, so only its test package was staged. Its installed files match the RPM and Debian lists. The final review also ran `dh_install --fail-missing` on the base and the head, with exit 0 and deprecation warnings.

Static checks: `pylint` rates the Whonix addon 10.00/10 and `black -l 80` passes on the Whonix addon only. Shell syntax passes on the Split-GPG shell scripts. `shellcheck` reports the same three findings on the wrapper before and after and none on the revised service.

Commit messages and shape: the commit message check and the shape check report 0 failures for all six series. The shape check warns about size, the ratio of test to code lines, and repeated statements. The commit message check gives 47 warnings about subject prefixes, option dashes, long sentences, semicolons and one opening condition.

Reproduction: the log replays the problems found in review on the previous head and on this one. A disposable created from a template with a local feature failed with a `KeyError` and now succeeds in all four feature cases. Seven wrapper invocations that were passed on to the importer, such as `--import-options import-export` and a trailing `--local-user`, are now refused.

## What was not tested

- Nothing ran on a live Qubes OS system. There was no dom0, no qrexec, no device change and no boot. The Salt runs used `salt-call --local` against a modeled qube and scratch paths, and the separate check that creates a disposable from a template with a local feature used the offline test application of core-admin. The 10 bundled Whonix unit tests ran against the `test-packages` stubs of the repository. These runs do not show boot behavior or a migration from an existing `rd.qubes.hide_all_usb` flag.
- The build host is offline, so there were no full package builds and no run of the `qvm-*` tools against a real dom0.
- We claim no security impact. The Split-GPG import and Whonix fixes close real gaps, but no attack against a running Qubes OS was shown, and no item is a QSB candidate.
- The `qvm.usb-keyboard` refusal without the pillar is intended. An old invocation without a configured pillar now fails.

## Left out

The hunt found eleven items. Nine have a fix here. Two concern `qubes-app-linux-tor`, which is unmaintained, so they are skipped. Two sub-claims were dropped because they cannot be verified here: the `repository-packages` listing of dnf5 does not reproduce offline, and the include and require chain of `sys-gui` as audio VM needs a dom0.

<details><summary>Commits</summary>

`QubesOS/qubes-app-linux-split-gpg`

- [qubes.GpgImportKey: refuse secret keys, neutralize helpers](0001-qubes-app-linux-split-gpg--qubes.GpgImportKey-refuse-secret-keys-neutralize-hel.patch) `5c189d07be93`
- [tests: cover qubes.GpgImportKey with a local gpg2](0002-qubes-app-linux-split-gpg--tests-cover-qubes.GpgImportKey-with-a-local-gpg2.patch) `4d85df2dff5c`
- [gpg-client-wrapper: accept -v in bundled short options](0003-qubes-app-linux-split-gpg--gpg-client-wrapper-accept-v-in-bundled-short-options.patch) `08f802d97f6b`
- [gpg-client-wrapper: parse options after --import as usual](0004-qubes-app-linux-split-gpg--gpg-client-wrapper-parse-options-after-import-as-usu.patch) `2786f1d3f3fe`
- [tests: cover the option handling of gpg-client-wrapper](0005-qubes-app-linux-split-gpg--tests-cover-the-option-handling-of-gpg-client-wrappe.patch) `c89250cb2eac`

`QubesOS/qubes-core-admin-addon-whonix`

- [Check default NetVM and DispVM candidates before using them](0006-qubes-core-admin-addon-whonix--Check-default-NetVM-and-DispVM-candidates-before-usi.patch) `5d642c254bb2`
- [Update tags of dependent qubes when a Whonix feature changes](0007-qubes-core-admin-addon-whonix--Update-tags-of-dependent-qubes-when-a-Whonix-feature.patch) `a7aa51692aca`
- [tests: cover NetVM and DispVM candidates and feature events](0008-qubes-core-admin-addon-whonix--tests-cover-NetVM-and-DispVM-candidates-and-feature-.patch) `19c46a55561c`

`QubesOS/qubes-mgmt-salt-dom0-update`

- [Accept "@" before the repoid and "~" and "^" in the release](0009-qubes-mgmt-salt-dom0-update--Accept-before-the-repoid-and-and-in-the-release.patch) `c627b387d784`
- [Parse package output by line, not as one token stream](0010-qubes-mgmt-salt-dom0-update--Parse-package-output-by-line-not-as-one-token-stream.patch) `72f7737bfb34`
- [tests: cover the package output parser of qubes_dom0_update](0011-qubes-mgmt-salt-dom0-update--tests-cover-the-package-output-parser-of-qubes_dom0_.patch) `8b45995fec1f`

`QubesOS/qubes-mgmt-salt-dom0-qvm`

- [ext_module_qvm: pass argv lists to run(), not joined strings](0012-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-pass-argv-lists-to-run-not-joined-str.patch) `f6ca910a7162`
- [ext_module_qvm: test the normalized name in prefs()](0013-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-test-the-normalized-name-in-prefs.patch) `6a5c837f5f20`
- [ext_module_qvm: fix the CLI arguments of qvm.devices](0014-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-fix-the-CLI-arguments-of-qvm.devices.patch) `c4f9fbd4959c`
- [ext_module_qvm: accept a device without options in states](0015-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-accept-a-device-without-options-in-st.patch) `90b8e4345be1`
- [ext_module_qvm: build the assignment to detach with new()](0016-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-build-the-assignment-to-detach-with-n.patch) `691e078745a6`
- [ext_module_qvm: do not change devices in test mode](0017-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-do-not-change-devices-in-test-mode.patch) `a2be8dc0ee5c`
- [ext_module_qvm: do not change prefs in test mode](0018-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-do-not-change-prefs-in-test-mode.patch) `845f9e9539dc`
- [ext_module_qvm: document the CLI form of qvm.features set](0019-qubes-mgmt-salt-dom0-qvm--ext_module_qvm-document-the-CLI-form-of-qvm.features.patch) `6b78e05edd1a`
- [tests: cover arguments and test mode of ext_module_qvm](0020-qubes-mgmt-salt-dom0-qvm--tests-cover-arguments-and-test-mode-of-ext_module_qv.patch) `6a3cbeb093eb`

`QubesOS/qubes-mgmt-salt-base-topd`

- [toputils: match the saltenv on whole path segments](0021-qubes-mgmt-salt-base-topd--toputils-match-the-saltenv-on-whole-path-segments.patch) `7c79d31616a9`
- [toputils: report an unknown top as not found](0022-qubes-mgmt-salt-base-topd--toputils-report-an-unknown-top-as-not-found.patch) `08bdd04a4f5a`
- [topd: pass the right arguments from status()](0023-qubes-mgmt-salt-base-topd--topd-pass-the-right-arguments-from-status.patch) `17db7d65bf83`
- [topd: read enabled tops of other environments in get_top()](0024-qubes-mgmt-salt-base-topd--topd-read-enabled-tops-of-other-environments-in-get_.patch) `102e64215787`
- [tests: cover toputils path matching and the topd module](0025-qubes-mgmt-salt-base-topd--tests-cover-toputils-path-matching-and-the-topd-modu.patch) `bf419ae8f706`

`QubesOS/qubes-mgmt-salt-dom0-virtual-machines`

- [qvm.usb-keyboard: fail when the keyboard pillar is missing](0026-qubes-mgmt-salt-dom0-virtual-machines--qvm.usb-keyboard-fail-when-the-keyboard-pillar-is-mi.patch) `a2888fa7ae18`
- [qvm.sys-audio: use the configured name in the policy](0027-qubes-mgmt-salt-dom0-virtual-machines--qvm.sys-audio-use-the-configured-name-in-the-policy.patch) `982f7b9de121`
- [template.jinja: do not merge pillar keys into the qube](0028-qubes-mgmt-salt-dom0-virtual-machines--template.jinja-do-not-merge-pillar-keys-into-the-qub.patch) `150598c19c25`
- [tests: cover usb-keyboard, renamed qubes and template.jinja](0029-qubes-mgmt-salt-dom0-virtual-machines--tests-cover-usb-keyboard-renamed-qubes-and-template..patch) `1197bf948059`

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Carbon |
| Patches, tests, verification script and this text, in three rounds | Claude Sonnet 5.5 |
| Code review, three rounds, with Round 3 on the exact trees that ship | GPT-6.3 Astra |
| Cross-family review of this text | Gemini 4 Neon |

Every session ran on a single model. No fallback model and no child task took part. Rounds 1 and 2 of the review failed the bundle, and Round 3 passed it.

</details>

Written with AI assistance: models found the bugs, wrote the patches, tests and this text, and reviewed the code and text, and nothing was checked by hand.
