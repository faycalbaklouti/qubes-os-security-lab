# Audit update 31 December 2026: Wave 32, split-gpg, U2F, fwupd and USB proxy

Wave 32 found no Qubes security bulletin. It adds 49 defensive commits in 8 repositories, split into two tracker-only bundles: 32 minimal fixes and 17 separate test commits. No repository appears in more than one bundle. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system. The [model list](#models-used) names every model.

The worst bug is in `split-gpg`. With `QUBES_GPG_AUTOACCEPT=0`, a second request in the same second skips the confirmation prompt. The fix prompts on every request. Only users who turned that option on are affected, and the first request still asks.

| Bundle | Repositories | Commits | Fixes | Tests | Base commit |
|---|---:|---:|---:|---:|---|
| [qubes-defensive-splitgpg-ctap21-qrexeclib-imgconverter-20261231](../../proofs/qubes-defensive-splitgpg-ctap21-qrexeclib-imgconverter-20261231) | 4 | 24 | 16 | 8 | `15c0bd023863` |
| [qubes-defensive-fwupd-usbproxy-inputproxy-qvc-20261231](../../proofs/qubes-defensive-fwupd-usbproxy-inputproxy-qvc-20261231) | 4 | 25 | 16 | 9 | `e3132f53e869` |

The commit counts come from the patch files of each bundle: 16 + 16 = 32 fixes and 8 + 9 = 17 tests. The 4 + 4 repositories are all different, so the table covers 8 unique repositories. The base commit column is the commit of the tracker that holds each bundle.

## Why nothing went to qubes-issues

New upstream submissions are paused, so every commit stays in our tracker. Only one bug has a possible security angle, and it needs an opt-in setting, so no bug meets the bar for `QubesOS/qubes-issues`.

- **split-gpg** is the closest. The attacker is a qube that can send requests to the backend through the split-gpg service. The boundary is the confirmation prompt, and the precondition is `QUBES_GPG_AUTOACCEPT=0`. I showed the skipped prompt only in a harness with a fake `gpg2`, so the priority would be low.
- **U2F, fwupd, USB, input and video** bugs break a feature or leave stale state. A misbehaving device or a cancelled dialog triggers them. Nothing crosses a boundary.
- **qubes-linux-utils** bugs print a wrong error, leak memory per directory or refuse a valid file name. A sender with a bad directory name or a file name with a colon is the only trigger.

## Bundle 1: split-gpg, CTAP 2.1, qrexec library

Four repositories with 24 commits: 16 fixes and 8 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `qubes-app-linux-split-gpg` | With `QUBES_GPG_AUTOACCEPT=0`, a second request in the same second skips the prompt. | Prompt on every request. | 1 |
| `qubes-app-linux-split-gpg` | `--verify -` sends the signature to the wrong descriptor. | Don't read the signature from stdin twice. | 1 |
| `qubes-app-linux-split-gpg` | Characters from U+100000 up are refused. | Accept UTF-8 sequences that start with 0xF4. | 1 |
| `qubes-app-linux-split-gpg` | The `-v` option is refused. | Accept the short option. | 1 |
| `qubes-app-linux-split-gpg` | The fixes above have no test. | One test commit. | 1 |
| `qubes-app-linux-split-gpg2` | `\xHH` escapes in key descriptions decode to the wrong byte. | Unescape both digits. | 1 |
| `qubes-app-linux-split-gpg2` | A long UID makes every `SIGKEY` request fail. | Fit it into `SETKEYDESC`. | 1 |
| `qubes-app-linux-split-gpg2` | A chatty exporter hangs the setup of the subkey keyring. | Avoid the deadlock. | 1 |
| `qubes-app-linux-split-gpg2` | None of the above has a test. | One test commit. | 1 |
| `qubes-app-u2f` | ClientPIN permissions use the wrong CBOR keys. | Use the CTAP 2.1 keys. | 1 |
| `qubes-app-u2f` | The last HID continuation frame carries stale bytes. | Zero the padding. | 1 |
| `qubes-app-u2f` | The mux waits forever for a silent device. | Give up on a hung device. | 1 |
| `qubes-app-u2f` | A check-only Authenticate request becomes enforcing. | Keep the control byte check-only. | 1 |
| `qubes-app-u2f` | Each of these four fixes has no test. | Four test commits. | 4 |
| `qubes-linux-utils` | The sender prints `Unknown error -84` for an invalid directory name. | Report a positive errno. | 1 |
| `qubes-linux-utils` | The receiver leaks the path of every directory it creates. | Free the path. | 1 |
| `qubes-linux-utils` | The display sanitizer drops a character that exactly fills the buffer. | Keep it. | 1 |
| `qubes-linux-utils` | An interrupted read aborts `copy_file`. | Retry the read. | 1 |
| `qubes-linux-utils` | `get_through_dvm` fails on a file name with a colon. | Open the file whatever its name. | 1 |
| `qubes-linux-utils` | The sanitizer and colon fixes have no test. | Two test commits. | 2 |

The bundle lists each base commit in `trees.json`. Two harnesses built with AddressSanitizer and UBSan cover the split-gpg client and server against a fake `gpg2`, and the unpack, copy and sanitizer code of `qubes-linux-utils`. Both fail on the base and pass on the patched tree.

## Bundle 2: fwupd, USB proxy, input proxy, video companion

Four repositories with 25 commits: 16 fixes and 9 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `qubes-fwupd` | The update VM check, the empty device menus and the `--help` and `--url=` options misbehave in dom0. | Fix the handling in `qubes-fwupdmgr`. | 1 |
| `qubes-fwupd` | An unknown Heads device model, the checksum choice and an existing update directory fail. | Fix `update-heads`. | 1 |
| `qubes-fwupd` | Neither fix has a test. | Two test commits. | 2 |
| `qubes-app-linux-usb-proxy` | A trailing backslash in `usb-export` joins two commands, so qubesd never hears about a removed device. | Put the write on its own line. | 1 |
| `qubes-app-linux-usb-proxy` | `usb-import` runs under dash but uses non-POSIX test syntax. | Use POSIX syntax. | 1 |
| `qubes-app-linux-usb-proxy` | `usb-import` reports success when the vhci port is missing. | Fail instead. | 1 |
| `qubes-app-linux-usb-proxy` | The name sanitizer loses the text after an invalid hex escape. | Keep the text. | 1 |
| `qubes-app-linux-usb-proxy` | The fallback helpers get the wrong argument type. | Pass a `Port`. | 1 |
| `qubes-app-linux-usb-proxy` | None of the above has a test. | Two test commits. | 2 |
| `qubes-app-linux-input-proxy` | The trigger starts a sender for the virtual device with a seat tag. | Skip that device. | 1 |
| `qubes-app-linux-input-proxy` | A tablet service keeps running after the device is unplugged. | Stop the service of a removed device. | 1 |
| `qubes-app-linux-input-proxy` | sudo asks for a password for `event10` and later. | Allow event numbers above 9 in sudoers. | 1 |
| `qubes-app-linux-input-proxy` | The receiver closes the uinput descriptor twice when `register_device()` fails. | Close it once. | 1 |
| `qubes-app-linux-input-proxy` | None of the above has a test. | Two test commits. | 2 |
| `qubes-video-companion` | A shutting-down frontend keeps its webcam attached. | Detach the webcams. | 1 |
| `qubes-video-companion` | A failed detach removes the cache entry. | Keep the entry. | 1 |
| `qubes-video-companion` | A sender publishes the stream before it has the parameters. | Compute them first. | 1 |
| `qubes-video-companion` | A sender crashes without a camera format or when the monitor dialog is cancelled. | Exit with status 1 and a message. | 1 |
| `qubes-video-companion` | The receiver refuses `-h`. | Accept it as the short form of `--help`. | 1 |
| `qubes-video-companion` | None of the above has a test. | Three test commits. | 3 |

The bundle lists each base commit in `trees.json`.

## What was and was not tested

All checks ran as unit tests, harnesses and sanitizer builds on a Linux build host, and each bundle has a script that rebuilds the trees from the patches. The new tests fail on the base commits and pass with the fixes.

| Bundle | New tests on base | New tests on patched sources |
|---|---|---|
| 1, sanitizer harnesses | fail | pass |
| 1, tests with the fixes reverted | fail | not applicable |
| 2, `qubes-fwupd` | 10 failed | 38 ran, all passed, 15 skipped |
| 2, `qubes-app-linux-usb-proxy` | 6 failed | 8 passed |
| 2, `qubes-app-linux-input-proxy` | 5 failed | all passed, builds with `-Wall -Wextra -Werror` |
| 2, `qubes-video-companion` | 7 failed | all passed, `shellcheck` clean |

No patch ran on a live Qubes OS system, and nothing ran with a physical FIDO2 token, USB device, input device or webcam. The dom0 integration tests of split-gpg and the full split-gpg2 suite need a Qubes test system or a working `gpg-agent`, so only the new tests ran there. Two tests in `qubes-app-u2f` already fail on the base and are unchanged.

<details id="models-used"><summary>Models used</summary>

| Step | Models |
|---|---|
| Bundle 1 discovery | Gemini 4 Neon |
| Bundle 2 discovery | Gemini 4 Carbon |
| Patches, tests, harnesses and this report | Claude Sonnet 5.5 |
| Bundle 1 review | Gemini 4 Carbon |
| Bundle 2 and report review | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote patches, tests and text, and Gemini 4 Carbon and Neon reviewed them.
