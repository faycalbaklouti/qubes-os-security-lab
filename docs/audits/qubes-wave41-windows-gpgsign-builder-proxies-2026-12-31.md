# Wave 41: Windows tools, GPG signing, builder, Split SSH and proxy fixes

This wave audited 13 repositories, from the Windows GUI agent and installer to GPG signing, the RPM builder, Split SSH and the USB, input and video proxies. It found no QSB-eligible security boundary break in Qubes OS 4.3.2 and published 54 tracker-only defensive commits in two verified proof bundles.

The fixes cover leaked handles, memory and a hung vchan send in the Windows agents, and key events that the Windows installer sends. They also cover `gpg.conf` settings that changed what the signing service signs, `%` macros in generated RPM changelogs, and a root-owned key directory in Split SSH. We submitted nothing upstream.

## Scope

Two audit tracks read the code and checked each finding against the code, the tools it runs with and real data. One track looked at the Windows tools and the stubdomain GUI agent and reported 19 findings. The other looked at GPG signing, the builder, Split SSH, the proxies and the secpack and reported 16.

| Audit track | Repositories with commits | Repositories without commits |
|---|---|---|
| Windows GUI, installer, utils and `qvm-create-windows-qube`: 19 findings | `qubes-windows-utils`, `qubes-gui-agent-windows`, `qubes-installer-qubes-os-windows-tools`, `qvm-create-windows-qube` | `qubes-gui-agent-xen-hvm-stubdom`, where nothing was worth a fix |
| GPG signing, builder, Split SSH, proxies and secpack: 16 findings | `qubes-app-linux-gpg-sign`, `qubes-builder-rpm`, `qubes-builderv2-github`, `qubes-app-linux-usb-proxy`, `qubes-app-linux-split-ssh`, `qubes-app-linux-input-proxy`, `qubes-video-companion`, `qubes-secpack` | none |

A Windows qube exists only when a user creates one, and the GPG signing package is opt-in. The builder repositories belong to the build pipeline, not to a running user qube.

A repository without a commit is not proven clean. It only means the audit found nothing that this wave could fix with a test.

## Bundle 1: Windows utils, GUI agent, installer and dom0 script

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-windows-utils` | 10 | A `%` in a logged message is no longer expanded a second time. A vchan send stops waiting when the peer is gone and sends a buffer larger than the ring in pieces. Error paths in the pipe code no longer leak a token, a pipe or an ACL, or report success after a failure. The pipe name ends with a NUL. The client takes its host reference before it can be freed. One client that closes its pipe early no longer ends the accept loop of `qrexec-agent`. A service that fails while starting reports its exit code. |
| `qubes-gui-agent-windows` | 7 | The log message is passed as an argument. A focus change releases only the modifier keys that are stale, not all held keys. A failed vchan send is reported. Window data and window entries are freed in three paths that leaked them. A failing `GetMonitorInfo()` is an error. The failure paths of `CreatePublicAcl()` no longer free an uninitialized pointer. |
| `qubes-installer-qubes-os-windows-tools` | 3 | `install-helper` no longer runs for an uninstall. Its key events are zeroed before they are sent. It sends the I key, not the numpad 9 key. |
| `qvm-create-windows-qube` | 4 | `--help` exits with 0 in dom0. The failure message names the resources qube. `unpack-qwt-installer.sh` exits when the loop setup fails. The temporary `Filecopy` policy is removed after a failure or an interrupt. |

Proof bundle: [qubes-defensive-winutils-wingui-qwt-winqube-20261231](../../proofs/qubes-defensive-winutils-wingui-qwt-winqube-20261231/README.md), also as a [folder at commit aee09e6](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/aee09e604e53b3db45f025350f21cf0a859cbadf/proofs/qubes-defensive-winutils-wingui-qwt-winqube-20261231). It holds 24 commits, the patches, 13 harnesses and the verification log.

## Bundle 2: GPG signing, builder, Split SSH and proxies

| Repository | Commits | Fixes |
|---|---|---|
| `qubes-app-linux-gpg-sign` | 4 | The services pass `--no-options` to gpg, so a `local-user` or `output` line in the key qube's `gpg.conf` no longer adds a second signature or sends the signature to a file. `make clean` removes the three service names, the link rule passes `LDFLAGS`, and the unused `qubes-gpg-sign-armor` script is gone. |
| `qubes-builder-rpm` | 5 | `generate-changelog` doubles every `%`, so rpm does not run a `%(...)` from a commit author or remote URL. `srpm_packages` returns the package list of an SRPM, so signing no longer skips those packages. `exist_url()` uses curl and `REPO_PROXY`. `sanitize()` keeps `_` and `+`. `prepare-chroot-base` leaves no temporary file for CentOS Stream. |
| `qubes-builderv2-github` | 4 | `AutoAction` keeps one result per distribution, so `host-fc41` and `vm-fc41` no longer overwrite each other. A log path from `qubesbuilder.BuildLog` must be plain before it goes into a Markdown link. Two commits add tests. |
| `qubes-app-linux-usb-proxy` | 2 | `usb-export` resets a device that is still bound to `usbip-host`. `usb-import` removes its state file when it ends. |
| `qubes-app-linux-split-ssh` | 3 | `start-agent` creates the key directory as the user and stops on a symlink. `split-ssh enroll` accepts an input that ends early and copies the certificate of a key. |
| `qubes-app-linux-input-proxy` | 5 | The receiver fails with a protocol error when the input ends inside a message. `-v` takes no argument. A vendor or product ID must be a 16-bit hexadecimal number. Two commits add tests. |
| `qubes-video-companion` | 4 | `qvc.WebcamDetach` waits for the process and clears the QubesDB entry when it died. `destroy.py` keeps retrying without `notify-send`. A qube name is no longer taken for a resolution. |
| `qubes-secpack` | 3 | `multisigntx-combine` skips leading comments, opens its output only after it has combined the input, and `proof_of_freshness.py` prints a block of the main chain. |

Proof bundle: [qubes-defensive-gpgsign-builderrpm-splitssh-proxies-20261231](../../proofs/qubes-defensive-gpgsign-builderrpm-splitssh-proxies-20261231/README.md), also as a [folder at commit eb28949](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/eb28949e8e080c0bc68928b661a68aac8a5af193/proofs/qubes-defensive-gpgsign-builderrpm-splitssh-proxies-20261231). It holds 30 commits (26 fixes and 4 test commits), the patches, the harnesses and the verification log.

## Verification

Each bundle has a `verify.sh` that applies the series to clean clones, compares every tree with `trees.json` and checks that the new checks fail without the fixes and pass with them.

| Bundle | Check | Result |
|---|---|---|
| 1 | 13 C, Python and shell harnesses, 67 cases, C built with `gcc -Wall -Wextra -Werror`, AddressSanitizer, UBSan and LeakSanitizer against a model of Windows | 38 cases fail on the audited commits and pass with the fixes. The other 29 are controls that pass both ways. |
| 1 | The 10 changed C files compiled with the MinGW-w64 headers, Unicode on, `-fsyntax-only` | No new diagnostic, and `vchan-common.c` has two fewer. |
| 1 | The two shell scripts and `Package.wxs` | Both scripts pass `bash -n` and `shellcheck` with no new finding, and the XML is well-formed. |
| 2 | Harnesses for the six repositories without a test fixture, run against GnuPG 2.4.4, rpm 4.18.2 and stand-ins for the Qubes tools | The cases of each group fail on the base commit and pass with the fixes. The `gpg-sign` harness passes 34 cases with clang, ASan and UBSan. |
| 2 | `qubes-builderv2-github` unit tests | 2 of 18 fail on the base with the new tests, and all 18 pass with the fixes. |
| 2 | `qubes-app-linux-input-proxy` receiver tests, ASan and UBSan, and the libFuzzer target | 7 of 11 tests fail on the base, all 11 pass with the fixes, and the fuzzer target runs 20000 times with no finding. |

Nothing ran on a Qubes OS system. Bundle 1 built nothing with MSVC or the EWDK and ran nothing on Windows. Bundle 2 installed no package, built no RPM or DEB package and ran no dom0, qrexec, uinput, usbip, v4l2loopback or live GitHub connection. The harnesses run the real functions or scripts against stand-ins for what they call.

Two checks depend on their setup. The case `inputs_are_zeroed` in Bundle 1 reads stack memory and depends on the frame layout GCC gives at `-O0`. In Bundle 2, two test modules of `qubes-builderv2-github` need the Python bindings of `dnf` and did not run. No commit has a `Signed-off-by` line.

## Observations without a patch

The audit tracks reported 35 findings. The bundles fix part of them, and the table lists what is left.

| Observation | Why there is no patch | Evidence |
|---|---|---|
| The `qrexec_trigger` pipe grants Everyone `FILE_CREATE_PIPE_INSTANCE`. | `FILE_GENERIC_WRITE` holds the same bit, and the client opens the pipe with `GENERIC_WRITE`. Taking the bit away would lock the clients out. | Read from the code. Needs a test on Windows with both sides. |
| The Windows capture teardown, the `install-helper` order and its 30-minute wait. | They need a desktop switch with DXGI or a live driver install to test. | Read from the code. No run. |
| The stubdom GUI agent has a `get_vm_name()` leak, partial header reads and negative buffer sizes. | Nothing calls `get_vm_name()`, and the only peer is the GUI daemon, which sends whole valid messages. | Read from the code. No run. |
| The `CPPFLAGS` and `%set_build_flags` changes in `qubes-app-linux-gpg-sign`. | On Ubuntu 24.04, passing `CPPFLAGS` lowers `_FORTIFY_SOURCE` from 3 to 2. Whether to drop the fixed level is for the maintainers. | The `gcc -E -dM` output in the bundle README. |
| A blank line in a Fedora `sources` file aborts `sanitize()` in `qubes-builder-rpm`. | An empty string is a set argument, so `${1?need a string}` passes. | The harness case "an empty string gives an empty string". |
| The builder update runs in the background without `--wait`. | The update takes the lock without waiting and a failed update leaves the checked-out builder in place. That costs a report, not safety. | Lines of `github-command.py` and `update-qubes-builder` cited in the bundle README. |
| `usb-export` leaks slots behind `match_busid`. | The kernel table has 16 entries and a repeated busid takes no new slot. A second unbind would race with `qubes.USBDetach`. | `stub_main.c` of Linux 6.12, cited in the bundle README. |
| SIGTERM leaves a `split-ssh` agent running. | systemd signals the whole cgroup and counts the exit as clean. | `systemd.service(5)`. systemd was not run. |
| The GUI wait in `qubes-input-trigger` skips a missing status file. | The commit that added the wait does this on purpose for an older GUI agent. | The commit message and `vmside.c`, cited in the bundle README. |
| `qvc.WebcamDetach` should check that the pid is a number and use `grep -a`. | The `/proc/$pid/cmdline` check and `kill` reject a non-number, and `grep -q` matches across NUL bytes. | Read from the code for the pid check. The harness case with a real two-argument command line for `grep -q`. |
| `proof_of_freshness.py` stops when a feed has no title. | For a proof of freshness it is right to stop instead of printing less than it promises. | Read from the script. |

The bundle READMEs list further smaller items. Among them are the mouse wheel events of the GUI agent and the Python 2 print statements of one secpack script.

## Result

No exploit was run and no security impact is claimed. The audit tracks rated all 35 findings as not QSB-eligible for Qubes OS 4.3.2. Each commit is a functional or hardening fix.

The second track tagged five findings as boundary hardening. Bundle 2 fixes four of them: the signing qube's configuration file, the `%` macros in a generated changelog, the reset of a bound USB device and the key directory of Split SSH. The fifth is the unchecked builder update, which has no patch.

The closest to a security effect needs a precondition that a default install does not have. A signing qube whose `gpg.conf` has a `local-user` line gave a client with policy for one key a signature by a second key, which the bundle measured with GnuPG 2.4.4. A commit author or remote URL with a `%(...)` ran a shell command in rpm 4.18.2 on the build host.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in the Windows GUI, installer, utils and stubdomain repositories | Gemini 4 Neon |
| Bug finding in the GPG signing, builder, Split SSH, proxy and secpack repositories | Gemini 4 Carbon |
| Checks of every finding, patches, tests, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of the Bundle 1 patches and harnesses while they were written | Gemini 4 Carbon |
| Review of the Bundle 1 final trees and text, two rounds | Gemini 4 Neon |
| Review of Bundle 2, two rounds | Gemini 4 Neon |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and this report, and both Gemini models reviewed the work, without hand checks.
