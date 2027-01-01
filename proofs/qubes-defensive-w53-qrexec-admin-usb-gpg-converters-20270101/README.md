# Eight small fixes for USB, split-gpg2, qrexec policy, RemoteVM, updates and the PDF converter

These are eight hardening and reliability fixes in seven Qubes OS repositories, in sixteen commits. Every fix comes with a test in a separate commit. None of the fixes is presented as a security fix with a demonstrated attack. The patch series are in `patches/`, and `verify.sh` rebuilds and checks every tree.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `QubesOS/qubes-app-linux-input-proxy` | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | `c4e717046b62eed9f461892ddbf60d7d8ffc2a47` | `9d8f0c4c928b880cd0dbf174ef8fa4e4661da5d2` |
| `QubesOS/qubes-app-linux-usb-proxy` | `7c09f19ec50519fafa578d7edace23e6f8be8760` | `ef8fd8ca097a24593994f42485fba01103b71e5c` | `195c1f5fdaf49b6cb539acaa51c6e89673ff8117` |
| `QubesOS/qubes-core-qrexec` | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `0ef28bcdfed1aa915c1e72e63cbb264961d83af6` | `5e76c0cfc7add7e557e77341d175084c33385549` |
| `QubesOS/qubes-core-admin` | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `1559d35b941a35f21d2997d90dcd171b579b30b5` | `e37d74c7193d2df62f09d9406cc888b8e7330be4` |
| `QubesOS/qubes-core-admin-linux` | `1405ac16d3270b9dc404c3c68374df01b3c9e84e` | `4b89215d0abf224774f1b2590c839fa0f456acf2` | `84de5006679b8a83c13c77aef62be2d1de983dae` |
| `QubesOS/qubes-app-linux-pdf-converter` | `653c74b0ada4b3661eb18b8fc6f290e7d26c9ccf` | `8e5bfb301d4030dd4d39f0da1f971761fd5f78d2` | `3bb3539b6561aa6be24b821666c7a0f457754554` |
| `QubesOS/qubes-app-linux-split-gpg2` | `c72f19ce425e16f5120322422c52ad1568ffcbb2` | `e037e0ab16a9c246c5cca43db2dd2fe1a0e69ad5` | `8909d84e791f4977967deefc63b41ff2b621a91b` |

## What each fix changes

**qubes-app-linux-input-proxy**

- The udev rules skip an input device that has `LIBINPUT_IGNORE_DEVICE=1`, so the user can keep it out of the input proxy. `qubes-input-trigger --all` runs at the start of every session and never looked at the property, so it started a sender service for the device anyway. It now skips the device.

**qubes-app-linux-usb-proxy**

- The device description that the USB qube sends is split at a colon before the hex escapes are decoded. An escaped colon in the vendor or the product ID came out as a real colon and gave the device ID more parts than it has. The two IDs no longer allow a colon. The serial keeps it, because serial numbers may contain colons.

**qubes-core-qrexec**

- `policy.Replace` checks a new policy file with a parser that splits lines at a line feed only. The files on disk are read with universal newlines, so a lone carriage return also ends a line there. A comment followed by a carriage return and a rule passed the check as one comment, and was later read as a comment and a rule. The check now reads the text the way the disk parser does.

**qubes-core-admin**

- The permission handlers of the admin extension were hooked to local qubes only, and a RemoteVM is not one. A RemoteVM caller therefore skipped the checks for prohibited features, properties and tags. It also skipped the check for denied device interfaces and the output filters of the list, events and stats calls. The handlers are now hooked to the base class of all qubes.

**qubes-core-admin-linux**

- `vmupdate` copies its agent archive into a qube, and a failing write there, for example on a full disk, raised `CalledProcessError`, which the function did not catch. The update of that qube then ended in an unhandled exception after the connection had already reported it as done. The failure is now returned as a result like the other errors of this function.

**qubes-app-linux-pdf-converter**

- A phone video often has a display matrix that turns it by 90 or 270 degrees. FFmpeg applies it when it decodes, so the raw frames are height by width, while the server still sent width and height. The frame size check passes because both sizes have the same area, and the client cut the frames at the wrong width. The converted video came out sheared. The server now swaps the two values for a quarter turn.
- An average frame rate with a zero step, such as `30/0`, was used instead of the real frame rate and then rejected. The server now falls back to the real frame rate when either part of the average is zero.

**qubes-app-linux-split-gpg2**

- `gpg-agent` keeps a secret key after it expired or was revoked and does not know either fact. `gpg` checks them before it signs, but a client that talks to the server directly could ask for a signature with such a key. The server now reads the validity of each key and subkey from the key listing and filters `PKSIGN` when the selected key or its primary key is expired, revoked or invalid. `RESET` now forgets the selected key, as it does in the agent. Decryption is not changed, so old mail can still be read.
- A disabled key is filtered too, but only when the server reads the source keyring itself, with `source_keyring_dir = no`. In the default mode the server first copies the subkeys into `qubes-auto-keyring` with `gpg --export-secret-subkeys`. GnuPG 2.4.4 does not export the disabled flag, so the copy still shows a disabled key as usable, while expired and revoked keys keep their state.

## How it was checked

| Evidence | What ran | What it shows |
|---|---|---|
| Three arms per fix | Each fix has a test that fails on the base, passes with the fix, and fails again with the fix reverted, for the reason the test names. The `RESET` line of the split-gpg2 fix has a test that fails without it | The tests exercise the changed lines |
| Normal use | Tests that pass on the base and on the patched tree, for example signing with a valid key, decrypting, an ordinary mouse, a colon in a serial number and a comment that ends in a CR LF pair | The fixes do not change the normal case |
| Suites | The touched test suites run on the base and on the patched tree, and no test fails on the patched tree that passes on the base | No other test of those suites broke |
| Lint | `black -l80` on the changed files of three repositories, `mypy --strict` and `pylint` on split-gpg2, and a compile of the changed Python files | No new findings |

Everything ran on plain Linux with Python 3.12.3, GnuPG 2.4.4 and FFmpeg 6.1.1. The tests replace the udev tools, the service manager and the qube that receives the archive with stand-ins. `gpg` runs in a private home directory. Nothing is attached, shut down, sent or installed. Each commit has the author and committer `faycalbaklouti`, equal dates, no trailers, and `git diff --check` reports nothing.

To check it yourself, put clones of the seven repositories in one directory. Then run this:

```sh
REPOS_DIR=<directory> bash verify.sh
```

The update tests import `qubesadmin`. The script uses a clone of `qubes-core-admin-client` in that directory if there is one, and otherwise writes small stand-in modules to its scratch directory. The script needs the modules and tools named at the top of `verify.sh`. It exits 2 on a setup error and otherwise ends with `ALL CHECKS PASSED`. `verification.log` is the log of the run behind these results.

## What was not tested

- Nothing ran on Qubes OS. No USB device was attached or detached, no qube was updated, and no RemoteVM called the admin API over qrexec. The RemoteVM test calls the admin API in a test app.
- The split-gpg2 tests drive the real server against a real `gpg-agent`, with keys that expired in 2020. Revoked and disabled keys are tested only through a sample key listing, and a disabled key is not refused in the default mode.
- The rotated video test needs FFmpeg and is skipped without it.
- Some tests of the admin API fail on this machine because `libqubes-pure` is missing. They fail the same way on the base, and `verify.sh` compares the two.
- We claim no security impact for any of these fixes.

## Left out

The audit reported twenty items in ten repositories, and only seven of those repositories have a fix here. Four of the items, three in `xfwm4` and one in `qubes-dom0-update`, are handled separately. The other items without a fix were dropped for one of these reasons.

- Earlier patches already cover the same defect. Examples are the limit of entries in `qubes.FeaturesRequest`, the cache of PCI devices and the appmenu fixes. Some USB and PDF converter items were covered too.
- The fix needs a design decision from the maintainers. Three items are affected. One is enforcing the denied device interfaces on device assignment and at qube start. Another is following a symlink that the user passes to the converters. The last is a time limit for the clipboard helper that holds the GUI daemon lock.
- The claim did not hold up against the source, or we could not test it here. This covers the output coders of the image converter and the second half of the policy ask-target item. It also covers the error message after a failed repository update in `qubes-receive-updates`.
- The USB detach fix called a `usbguard` subcommand that does not exist. The command can only allow, block or reject a device, and blocking would also hit devices that the policy allows. We dropped the patch. The problem stays open: after a detach, a local driver can bind to a device that `usb-export` allowed and the policy blocks.
- Atomic staging of the policy files needs a change in how `policy.Replace` and the USB policy cleanup share a directory, which we did not want to mix into a small series.

<details><summary>Commits</summary>

`QubesOS/qubes-app-linux-input-proxy`

- `ca2bb3c18b0aff64c1a2c283983c663277fbab84` Skip LIBINPUT_IGNORE_DEVICE devices in qubes-input-trigger
- `c4e717046b62eed9f461892ddbf60d7d8ffc2a47` tests: check that qubes-input-trigger skips ignored devices

`QubesOS/qubes-app-linux-usb-proxy`

- `1cd9dde5642cd9ab8a52ce7903a89f3efaba210c` core3ext: reject colons in the USB vendor and product ID
- `ef8fd8ca097a24593994f42485fba01103b71e5c` tests: cover escaped colons in the USB vendor and product ID

`QubesOS/qubes-core-qrexec`

- `a21065c3dc6f9d35c2b18e10518a599f4b0e2d86` policy: split replaced files into lines like the disk parser
- `0ef28bcdfed1aa915c1e72e63cbb264961d83af6` tests: replace a policy file that has a bare carriage return

`QubesOS/qubes-core-admin`

- `d642c09ab59a6d09af5c2efc48b435f17a7c1e03` ext/admin: apply the caller checks to a RemoteVM
- `1559d35b941a35f21d2997d90dcd171b579b30b5` tests: check the prohibited settings for a RemoteVM caller

`QubesOS/qubes-core-admin-linux`

- `5f07a599f6f9df76dfdde5d55c2c0a990b8129d0` vmupdate: report a failed copy of the agent archive
- `4b89215d0abf224774f1b2590c839fa0f456acf2` tests: copy the agent archive to a qube that cannot write it

`QubesOS/qubes-app-linux-pdf-converter`

- `555106f660d89a1b71fdb70816e21ab4d308fcf8` server: use the turned size of a rotated video
- `d52b66aae0e157d82fe2a673ff8a8c331d78e5b2` tests: check the frame size of a rotated video
- `f4262dde16483910358df9095542b31202c6b2cf` server: use the real frame rate when the average has no step
- `8e5bfb301d4030dd4d39f0da1f971761fd5f78d2` tests: cover a video with a zero frame rate step

`QubesOS/qubes-app-linux-split-gpg2`

- `467e16b868e323d0e1d3b0757582a4bdb6d6db18` Refuse to sign with an expired or revoked key
- `e037e0ab16a9c246c5cca43db2dd2fe1a0e69ad5` tests: sign with valid, expired and revoked keys

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Neon and Gemini 4 Carbon |
| Patches, tests, harness and this text | Claude Sonnet 5.5 |
| Cross-family review of the patches | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, tests and text, and Neon reviewed them, with no hand checks.
