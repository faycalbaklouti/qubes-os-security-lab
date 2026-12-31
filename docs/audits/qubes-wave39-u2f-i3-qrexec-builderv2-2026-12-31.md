# Wave 39: FIDO2 proxy, i3 autostart, qrexec policy and builder fixes

This wave audited 12 Qubes OS repositories, from the FIDO2 token proxy and Split GPG to qrexec and the builder. It found no QSB-eligible security boundary break and published 40 tracker-only defensive commits in two verified proof bundles.

The fixes cover the FIDO2 disable files and error answers, the i3 autostart script, the qrexec policy tools and service config parser, and the builder signing, cleanup and Windows executor code. Nothing was submitted upstream.

## Scope

Two audit tracks read the code and reproduced each finding with a standalone script. They looked at how components work together, for example the FIDO2 proxy, qrexec policy and the multiplexer in the USB qube, and the builder steps that build, sign and publish packages.

| Audit track | Repositories with findings | Repositories with no finding |
|---|---|---|
| FIDO2, Split GPG and desktop sessions: 6 findings | `qubes-app-u2f`, `qubes-app-linux-split-gpg`, `qubes-desktop-linux-i3-settings-qubes` | `qubes-app-linux-split-gpg2`, `qubes-app-linux-gpg-sign`, `qubes-app-linux-split-ssh`, `qubes-app-yubikey`, `qubes-desktop-linux-kde`, `qubes-desktop-linux-awesome` |
| qrexec and builder: 6 findings | `qubes-core-qrexec`, `qubes-builderv2`, `qubes-builder-rpm` | none |

Each track had a fixed budget of tool calls, so a repository with no finding is not proven clean. Six repositories named in the track plans were not available, so they were not audited.

| Not audited | Note |
|---|---|
| `qubes-app-shutdown-idle`, `qubes-app-linux-snapd-helper`, `qubes-remote-support`, `qubes-artwork`, `qubes-desktop-linux-xfce4` | Named in the plan of the first track. |
| `qubes-builder-debian` | Named in the plan of the second track. The Debian plugins of the builder were read inside `qubes-builderv2`. |

## Bundle 1: FIDO2 proxy and i3 autostart

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-app-u2f` | 12 | An administrator who creates both CTAP disable files no longer gets CTAP2 requests served. The proxy hides the PIN protocols from the browser when `ctap.ClientPin` is denied. `InvalidRequest` no longer fails for codes such as 0x01. Refused and unparsable requests are answered in the format of their protocol, a one-byte CTAP2 error or an APDU status. Before, the answer was a two-byte status that CTAP2 cannot carry, or none. Six commits add tests. |
| `qubes-desktop-linux-i3-settings-qubes` | 2 | `qubes-i3-xdg-autostart` reads every directory of `XDG_CONFIG_DIRS`. A `[Desktop Action]` group no longer replaces the application. A harness covers the script. |

Proof bundle: [qubes-defensive-u2f-ctapdisable-pinuvauth-i3autostart-20261231](../../proofs/qubes-defensive-u2f-ctapdisable-pinuvauth-i3autostart-20261231/README.md), also as a [folder at commit 9871c6b](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/9871c6b733a82c268a158b9262475f0766364ccb/proofs/qubes-defensive-u2f-ctapdisable-pinuvauth-i3autostart-20261231). It holds 14 commits, the patches, the harness and the verification log.

## Bundle 2: qrexec policy, service config and builder

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-core-qrexec` | 14 | A `@dispvm` target obeys the template check, and an `ask` rule with `target=@dispvm` no longer crashes. `assume-yes-for-ask` no longer denies `@dispvm`, `@adminvm` and `@default`. A rule written back keeps its `*` service, `autostart` and `notify`. `qrexec-legacy-convert` finishes its rollback, `qrexec-policy-graph` accepts a qube without a label, and `qrexec-policy-restore` returns on a bad `include/` directory. `PolicyAdmin` serves Get, Replace and Remove requests on a symlinked policy directory. The service config parser accepts whitespace-only lines and rejects unknown keys. `load_service_config()` no longer frees the caller's pointer, and `qrexec-client-vm` zeroes `sun_path` before it connects. Three commits add tests. |
| `qubes-builderv2` | 12 | The signed SRPM is linked back into the build artifacts, so the buildinfo records the signed file. `update-rpmbuildinfo` stops before it signs a partial list. Cleanup keeps the chroots of configured distributions. `chroot_rpm` no longer runs `mock --init` twice, and `chroot_deb` uses a configured Ubuntu mirror. The Windows executor fails when `scp` fails and stops at the first failing command, and the copy-in script receives a file into its parent directory. Four commits add tests. |

Proof bundle: [qubes-defensive-qrexec-policy-toml-builderv2-signing-20261231](../../proofs/qubes-defensive-qrexec-policy-toml-builderv2-signing-20261231/README.md), also as a [folder at commit 909638f](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/909638fac2cd24399d20015338d00a43c5f582a2/proofs/qubes-defensive-qrexec-policy-toml-builderv2-signing-20261231). It holds 26 commits, the patches, the harnesses and the verification log.

## Verification

Each bundle has a script that applies the series to clean clones, compares the trees with `trees.json` and checks that the new tests fail without the fixes and pass with them.

| Bundle | Check | Result |
|---|---|---|
| 1 | `qubes-app-u2f` tests | With only the fixes reverted, exactly the 22 new tests fail. On the base and on the patched tree no test fails except `test_systemd_notify`, which the script ignores. The tests pass at each of the 12 commits. |
| 1 | `qubes-app-u2f` `pylint` and `mypy` | `pylint` reports the same messages as on the base, and `mypy qubesctap` passes. |
| 1 | i3 autostart script | `bash -n` passes. The harness fails 3 of its 4 scenarios on the base and passes all 4 on the patched tree. |
| 2 | `qubes-core-qrexec` `pytest` on the policy and tools tests | Base plus the new tests: 15 failed, 176 passed, 6 skipped. Patched tree: 191 passed, 6 skipped. |
| 2 | `qubes-core-qrexec` `black` | `black -l80 --check qrexec` leaves all 44 files unchanged. |
| 2 | `libqrexec` and the agent | Built with `clang`, `-Werror`, AddressSanitizer and UBSan on both trees. |
| 2 | C harnesses for `libqrexec` and `qrexec-client-vm`, LeakSanitizer on | On the base, four config checks fail, one with an ASan bad free in `load_service_config()`, and the `sun_path` harness stops with a stack-buffer-overflow in `strlen`. On the patched tree all five checks pass with no sanitizer report. |
| 2 | `qubes-builderv2` selected `pytest` tests | Base plus the new tests: 13 failed, 13 passed. Patched tree: 26 passed. |
| 2 | `qubes-builderv2` `black` and `shellcheck` | `black -l80 --check qubesbuilder` leaves all 63 files unchanged. `shellcheck` is clean on `update-rpmbuildinfo`. |

Nothing ran against a physical FIDO2 token, a browser or a Qubes OS release, and nothing ran inside an i3 session. `test_systemd_notify.py` fails when the temporary directory path is long, and `pylint` reports two messages on both trees.

The PowerShell copy-in script was not run, because no Windows qube was available. The qrexec socket tests, the daemon policy tests and the builder pipeline tests were not run. The builder was not run against a real `mock` or `pbuilder` chroot, so only the generated commands are tested.

## Not in these bundles

The bundles do not fix every finding.

| Part of a finding | Status |
|---|---|
| U2F mux timeout, UTF-8 check of Split GPG | Fixed in [Wave 32](qubes-wave32-splitgpg-u2f-fwupd-usb-proxy-2026-12-31.md). |
| `qubes-i3status.py` crash | Fixed in [Wave 35](qubes-wave35-windows-rpc-policyeditor-qmanager-2026-12-31.md). |
| Chunked read of the command header in `qubes-app-linux-split-gpg` | No commit here. |
| `qubes-builder-rpm` template scripts | No commit here. |
| `LC_ALL=C` in `sign-rpm`, `clean=False` handling and unchecked `prep_cmd` in the builder executors, symlink following in `LocalExecutor` | No commit here. |
| Five related problems listed in the README of bundle 2 | Left open, see that README. |

## Result

No exploit was run and no security impact is claimed. The audit tracks rated all 12 findings as not QSB-eligible. None crosses a boundary between qubes or into dom0 on a running Qubes OS system. Each commit is a functional or hardening fix.

The closest to a security effect is the CTAP2 disable setting, which did not apply when both disable files existed. Only an administrator who creates both files is affected, and the first track did not rate this as QSB-eligible.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in the FIDO2, Split GPG and desktop repositories | Gemini 4 Neon |
| Bug finding in the qrexec and builder repositories | Gemini 4 Carbon |
| Patches, tests, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of bundle 1, two rounds | Gemini 4 Carbon |
| Review of bundle 2, two rounds | Gemini 4 Neon |
| Review of this report | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs and reviewed the patches, Claude Sonnet 5.5 wrote them and this report, and Gemini 4 Neon reviewed this report, without hand checks.
