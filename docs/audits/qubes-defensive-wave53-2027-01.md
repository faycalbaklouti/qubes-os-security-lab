# Wave 53: an xfwm4 window-close crash, a dom0 update lock gap and seven defensive fixes

This wave filed two low-priority security reports, each with a signed fix pull request, and published one bundle of 16 defensive commits in 7 Qubes OS repositories. The Qubes security team has not assessed either report, and neither is a Qubes Security Bulletin.

Both reports carry the `sec:low` tag and use the Minor bug report template. The bundle makes no security claim. Only the `xfwm4` fix ran on a Qubes OS system, and only as a binary started by hand.

| Item | Where | State on 1 January 2027 |
|---|---|---|
| `xfwm4` use-after-free report | [QubesOS/qubes-issues#11532](https://github.com/QubesOS/qubes-issues/issues/11532) | Open, `sec:low` |
| `xfwm4` fix | [QubesOS/qubes-desktop-linux-xfce4-xfwm4#29](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/29) | Open, one signed commit |
| Update transfer lock report | [QubesOS/qubes-issues#11533](https://github.com/QubesOS/qubes-issues/issues/11533) | Open, `sec:low`, unreleased `main` only |
| Update transfer lock fix | [QubesOS/qubes-core-admin-linux#260](https://github.com/QubesOS/qubes-core-admin-linux/pull/260) | Draft, two signed commits |
| Defensive bundle | [Bundle page](../../proofs/qubes-defensive-w53-qrexec-admin-usb-gpg-converters-20270101/README.md) | 16 commits in 7 repositories, published on the proof page |

## Report 1: `xfwm4` reads freed memory when a qube closes its window during a grab

The attacker is any running qube, which controls only its own window. The boundary is qube to dom0, and the target is the default Xfce window manager of Qubes OS 4.3.2 (`xfwm4-4.18.0-4.fc41`). The precondition is that the user drags or resizes a window, or holds a titlebar button, while the qube closes that window. Four code paths read a freed `Client` struct, and an AddressSanitizer build reported each one every time. The stock build did not crash on its own, and no code execution was shown.

| # | Where | Trigger |
|---|---|---|
| 1 | `clientButtonReleaseFilter`, `src/moveresize.c:627` | Drag a normal window, press Escape, the qube destroys it, release the button |
| 2 | `clientMoveEventFilter`, `src/moveresize.c:886` | Drag a shaded window, the qube destroys it, move the pointer |
| 3 | `clientResizeEventFilter`, `src/moveresize.c:1393` | Alt+right-click resize of a shaded window, the qube destroys it, move the pointer |
| 4 | `clientButtonPressEventFilter`, `src/client.c:4256` | Hold a titlebar button on a shaded window, the qube destroys it, release the button |

The move, resize and button filters watch only for `UnmapNotify`, which a shaded window skips when it is destroyed. The release filter ignores window events. The fix adds 49 lines and removes 7 in three source files. Each filter now also matches `DestroyNotify` and stops using the window once it is gone.

| Run | Build | Result |
|---|---|---|
| Before | `4.18.0` with the nine Qubes patches, sanitizers, virtual X server | 4 of 4 cases report a heap use-after-free |
| After | Same plus the fix, three runs | 0 of 4 in each run |
| Regression | Fix applied, sanitizer build and Fedora 41 release build | 10 of 10 pass on each build |
| Live dom0 | Fix applied, release build, Qubes OS 4.3.2 | Move, Escape cancel, Maximize and all four destroy cases pass, and the `xfwm4` process ID does not change |

The live run started the patched binary by hand with `--replace --compositor=off`, and the stock binary was restored afterwards. `rpm -V xfwm4` was clean before and after. KSM was off in dom0 and on the outer host. The ten regression cases are move, Escape cancel, Alt+right-click resize, Close, Minimize, Maximize and the four destroy cases.

Upstream Xfce `xfwm4` at [`24e2847ffa78`](https://gitlab.xfce.org/xfce/xfwm4/-/tree/24e2847ffa78172ee86d0a379e2229c053a1ed38) has the same code, and we have not reported it to Xfce yet. Two earlier reports about the same window manager, [#11505](https://github.com/QubesOS/qubes-issues/issues/11505) and [#11506](https://github.com/QubesOS/qubes-issues/issues/11506), cover other code paths.

Proof bundle: [grab-lifecycle-uaf](../../proofs/QubesOS__qubes-desktop-linux-xfce4-xfwm4__grab-lifecycle-uaf-20270101/README.md), also as a [folder at commit 7709b55](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7709b55d394257d18a7889cdba125b806a77dd12/proofs/QubesOS__qubes-desktop-linux-xfce4-xfwm4__grab-lifecycle-uaf-20270101).

## Report 2: a compromised UpdateVM can keep a dom0 update transfer running

Only the unreleased development branch is affected, through commits `07d3c73` and `1405ac1`. The shipped Qubes OS 4.3.2 packages do not contain the first one.

The attacker controls the open `qubes.ReceiveUpdates` connection of the UpdateVM, and the boundary is UpdateVM to dom0. The precondition is an update run that failed or was interrupted. A transfer locks the file `keyring.asc`, and `qubes-dom0-update` deletes that file without the lock. The next run then locks a new file and starts a second transfer beside the first. In a test the second transfer exits 0 where 1 is expected. Packages still need a valid signature, and no installed package was shown.

The fix locks the directory `/var/lib/qubes/updates` during each transfer and during the removal of the keyring. Transfers also import keys from the file they opened. The fix adds 25 lines and removes 17 in three files, and a second commit adds the tests.

| Run | Tree | Result |
|---|---|---|
| Before | Base `1405ac16d327` plus the new tests | 3 failed, 14 passed |
| After | Fixed head `63563d57d8d3` | 17 passed, none skipped |
| Repeat | `test_receive_updates.py`, 8 runs | 2 passed in every run |
| Regression | All `vmupdate/tests` on a host without `dnf5` | 47 passed, 15 skipped |
| Lint | `black -l80`, `pylint`, `mypy` on the test files | Clean, `pylint` 10.00/10 |

The pull request is a draft, because no live dom0 ran `qubes-dom0-update` with a real UpdateVM. The tests mock the external commands and use the real `flock`. A separate check with the real `flock` showed that the removal waits for a running transfer. A check with the real `rpmkeys` showed that it reads keys from an opened descriptor.

Proof bundle: [dom0-update-transfer-lock](../../proofs/QubesOS__qubes-core-admin-linux__dom0-update-transfer-lock-20270101/README.md), also as a [folder at commit d02a73d](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/d02a73dd0dd610250bdbec3e5b67842dff01ab67/proofs/QubesOS__qubes-core-admin-linux__dom0-update-transfer-lock-20270101).

## Bundle: USB, split GPG, qrexec policy, RemoteVM, updates and the PDF converter

The bundle holds 8 fixes and 8 test commits in 7 repositories. Every fix has its test in a separate commit, and none is presented as a security fix.

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-app-linux-input-proxy` | 2 | `qubes-input-trigger --all` ignored `LIBINPUT_IGNORE_DEVICE=1` and started a sender service for the device. It now skips the device. |
| `QubesOS/qubes-app-linux-usb-proxy` | 2 | An escaped colon in a vendor or product ID turned into a real colon after decoding, so the device ID had too many parts. Both IDs now reject a colon, and the serial keeps it. |
| `QubesOS/qubes-core-qrexec` | 2 | `policy.Replace` checked a new file with a parser that splits lines at a line feed only. A comment followed by a lone carriage return passed the check and was later read as a comment and a rule. The check now splits lines like the disk parser. |
| `QubesOS/qubes-core-admin` | 2 | The permission handlers of the admin extension were hooked to local qubes only, so a RemoteVM caller skipped the checks for prohibited features, properties and tags, denied device interfaces and the list, events and stats filters. They now hook the base class of all qubes. |
| `QubesOS/qubes-core-admin-linux` | 2 | A failed copy of the `vmupdate` agent archive into a qube, for example on a full disk, raised an unhandled `CalledProcessError`. It is now returned as a result like the other errors. |
| `QubesOS/qubes-app-linux-pdf-converter` | 4 | A video rotated by 90 or 270 degrees was cut at the wrong width, because the server sent the unrotated size. The server now swaps the two values. An average frame rate such as `30/0` is now replaced by the real frame rate. |
| `QubesOS/qubes-app-linux-split-gpg2` | 2 | The server signed with a key that had expired or was revoked when a client asked for it directly. It now filters `PKSIGN` for those keys, and `RESET` forgets the selected key. A disabled key is filtered only when the server reads the source keyring itself. |

Proof bundle: [qubes-defensive-w53-qrexec-admin-usb-gpg-converters](../../proofs/qubes-defensive-w53-qrexec-admin-usb-gpg-converters-20270101/README.md), also as a [folder at commit a2b3de4](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a2b3de468b3bf2a00fa5534778cb02d5e2464dce/proofs/qubes-defensive-w53-qrexec-admin-usb-gpg-converters-20270101). Its `verify.sh` rebuilds every tree from the patches.

## What was left out

The two audits reported twenty items across ten repositories. Four of them became Reports 1 and 2, and the bundle dropped the remaining items that were not confirmed, need a design decision or overlap earlier submissions.

| Group | Why no commit |
|---|---|
| Limit of `qubes.FeaturesRequest` entries, the cache of PCI devices, appmenu items, some USB and PDF converter items | Earlier submissions of ours cover them. |
| Denied device interfaces at assignment and qube start, symlinks passed to the converters, a time limit for the clipboard helper | They need a design decision from the maintainers. |
| Output coders of the image converter, the second half of the policy ask-target item, the error message after a failed repository update | The claim did not hold against the source, or it could not be tested here. |
| USB detach cleanup | The patch called `usbguard apply-device-policy`, which is not a command of `usbguard`. Blocking the device instead would also hit devices that the policy allows. We dropped the patch, and the problem stays open. |
| Atomic staging of policy files | It needs a change in how `policy.Replace` and the USB policy cleanup share a directory. |

Three `xfwm4` items of the first audit became Report 1, and one `qubes-dom0-update` item became Report 2.

## An earlier report merged

The lock-screen key leak [QubesOS/qubes-issues#11531](https://github.com/QubesOS/qubes-issues/issues/11531) got around the 4.3.23 fix of QSB-134. Our fix, [QubesOS/qubes-gui-daemon#213](https://github.com/QubesOS/qubes-gui-daemon/pull/213), was approved and merged by marmarek on 1 January 2027 at 12:10 UTC, and the issue closed as completed. The merge commit is `954b409b8107`. A merge in the source repository is not a shipped package, and we have not checked whether a package exists.

## Verification

Each fix check must fail on the base tree, pass on the patched tree and fail again with the fix reverted. The bundle's `verify.sh` ends with `ALL CHECKS PASSED`, and the verification log of the bundle matches a clean run byte for byte.

| Run | Check | Result |
|---|---|---|
| Report 1 | Sanitizer runs of the four cases, ten regression cases on two builds, live dom0 run | 4 of 4 before, 0 of 4 after in three runs, 10 of 10 twice, live cases pass |
| Report 2 | 17 tests, 8 repeat runs, the whole `vmupdate/tests`, `black`, `pylint`, `mypy`, `bash -n`, `shellcheck` | 3 failed before, 17 passed after. `shellcheck` shows the same 14 findings in `qubes-dom0-update` before and after. |
| Bundle | One test per fix with stand-ins for the udev tools, the service manager and the receiving qube, suites on both trees, `black`, `mypy --strict`, `pylint` | All 8 fixes pass the three arms, and no test that passes on the base fails on the patched tree |
| Commits | Author, committer, dates, trailers and `git diff --check` of the bundle | Author and committer are equal, no trailers, and `git diff --check` reports nothing |
| Review | A reviewer from another model family read every patch | See the table below |

The decisive lines:

```text
# Report 1, unpatched build
ERROR: AddressSanitizer: heap-use-after-free ... READ of size 8
    #0 in clientButtonReleaseFilter src/moveresize.c:627
ASAN_ERROR_LOGS: 4

# Report 2, base plus new tests, then the fixed head
FAILED vmupdate/tests/test_receive_updates.py::test_no_parallel_transfer_after_keyring_replaced
========================= 3 failed, 14 passed in 0.80s =========================
============================== 17 passed in 0.81s ==============================
```

| Review | Rounds and outcome |
|---|---|
| `xfwm4` patch | The patch review raised one blocking point in its first round and passed in its second. |
| Update lock patch | The patch review raised blocking points in three rounds and the patch shrank each time. A final check on the exact tree found none. |
| Bundle | Four rounds. The first failed on the `usbguard` patch, which was dropped (18 commits became 16), and on a check script. The second failed on an internal ID in the text and a missing credit for the review. The third failed on a verification log corrupted by two overlapping runs. The fourth passed. |
| Texts | A plan review blocked both texts at first, with four points for `xfwm4` and three for the update lock. The issue texts then went through two cut-and-read rounds each, the `xfwm4` pull request text through two rounds and the update lock pull request text through one. All of them ended clean. |

## What was not tested

- Report 1: no installed package build of the patched RPM, no live run of the unpatched binary with a before screenshot, and no Wayland, GUI domain, compositor-on or bare-metal run. Upstream `HEAD` got a dry-run apply only. The popup callback `show_popup_cb` did not reproduce under the sanitizer, so the fix leaves it alone.
- Report 2: no live dom0 run with a real UpdateVM, no test that a package signed by a disabled repository's key is rejected, and no test of any release other than `main`.
- Bundle: nothing ran on Qubes OS. No USB device was attached, no qube was updated and no RemoteVM called the admin API over qrexec. The rotated video test needs FFmpeg and is skipped without it. Revoked and disabled keys are tested only through a sample key listing, and a disabled key is not refused in the default split GPG mode. Some admin API tests fail on the test host for a missing library, on both trees.

## Result

No exploit was run against a Qubes OS system, and no Qubes OS security impact is confirmed. Report 1 shows memory reads in a sanitizer build and a clean run of the fix on a live dom0. Report 2 shows a test-level gap on unreleased code. The bundle's 8 fixes are reliability or hardening changes with 8 test commits.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the bugs | Gemini 4 Neon audited the GUI and input repositories and found the `xfwm4` flaws and the input proxy item. Gemini 4 Carbon audited the core service repositories and found the update lock gap and the other bundle items. Carbon started four Gemini 4 Neon sub-audits: two finished, one errored with no output after it started sub-audits of its own, and one was aborted before it finished. Two GPT 6.3 Astra sub-audits were declined with a cybersecurity flag. |
| Patches, tests, proof pages, issue and pull request texts, and this report | Claude Sonnet 5.5 |
| `xfwm4` crash reproduction | Gemini 4 Neon and Carbon built the unpatched sanitizer build and read the code. Neon, Carbon and GPT 6.3 Astra then stopped on content filters or a cybersecurity flag when asked to write the crash tests, and a separate Neon verification request was also refused. The test programs behind the first crash traces and the live dom0 run have no recorded transcript, so no model is named for them. Claude Sonnet 5.5 built the patched binaries and ran the before, after and regression runs. |
| Review of the patches and texts | GPT 6.3 Astra reviewed the `xfwm4` and update lock patches, the text plans, the issue texts of both reports and the `xfwm4` pull request text. In the first `xfwm4` shape round, Gemini 4 Neon and Carbon calls failed with 502 errors, and Astra completed it after three failed calls. One Astra round on the update lock pull request text failed with a stream buffer error, and Gemini 4 Neon did that round. Gemini 4 Neon reviewed the bundle in four rounds. |
| Review of this report | Gemini 4 Neon |
| Provider fallbacks | Transient 502 errors hit the first bundle fix run and the second update lock fix run. In both runs every fallback attempt to Claude Sonnet 5.6 failed with zero tokens, and both went on with Claude Sonnet 5.5. In the first attempt to write this report, Claude Sonnet 5.5 hit an out-of-credit reply and Claude Sonnet 5.6 completed one inspection turn before a 503 error. It wrote no file, and Claude Sonnet 5.5 wrote this report in a fresh run. In one aborted review round of the update lock pull request text, a helper of GPT 6.3 Astra ran one turn on Claude Sonnet 5.6 and four on Claude Sonnet 5.5 before that round failed, and Gemini 4 Neon redid it. |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, tests and this report, and Gemini 4 Neon reviewed this report, without hand checks.
