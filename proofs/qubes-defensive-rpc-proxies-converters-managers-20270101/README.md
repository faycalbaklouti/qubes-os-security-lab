# Eleven small fixes in seven Qubes OS tools, each with a before and after check

Each fix below fails its check on the current upstream code and passes once its patch is applied. The patches are plain `git am` patches, so anyone can re-run them. Tests that a repository keeps are in separate commits, and its existing tests pass with the fixes.

| Repository | What was wrong | Fix |
|---|---|---|
| qubes-app-linux-usb-proxy | After a quick detach and attach, the old `usb-export` was still polling. When it ended, it removed the `connected-to` and `x-pid` entries that the new export had just written, so QubesDB showed the device as free. The `qubesdb-write` after `qubesdb-rm` was also part of the `qubesdb-rm` command line, so the watchers never got the notification. | The entries are removed only when `x-pid` holds the exiting process. The notification is a command of its own. |
| qubes-app-linux-usb-proxy | With an ask-to-attach assignment, `attach_and_notify()` looked up the device before the dialog. If another device took the port while the user decided, the qube got whatever was on the port, although the user had approved the old device. | The device is looked up again after the answer, and the attach is skipped when it no longer matches the assignment. |
| qubes-app-u2f | A `GET_REPORT` or `SET_REPORT` request from the kernel raised `AttributeError` in the uhid reader, because the handlers read `event.id`. The kernel got no reply. | The handlers read the id from the `get_report` or `set_report` member and send the reply. |
| qubes-app-u2f | `qctap-proxy` refused every value of its serial option, because argparse called `bytes()` on a string. | The value is encoded instead. |
| qubes-app-linux-split-gpg2 | Every `qubes.Gpg2` call refreshes `qubes-auto-keyring` when the source keyring is newer. Parallel calls removed and recreated the directory while another call built or used it. | The refresh runs under an exclusive lock next to the keyring. |
| qubes-app-linux-pdf-converter | `report.docx` and `report.xlsx` in one directory are both converted to `report.trusted.pdf`. The later result replaced the earlier one, and with the option that removes or archives the originals, both originals were gone. | A list with files that share a stem in one directory is refused before anything is converted. |
| qubes-app-linux-img-converter | When `qvm-set-wallpaper` could not save the image, for example on a full disk, an empty `wallpaper-*.png` stayed in the wallpaper directory. | The new file is removed and the error passes on. A file that the user named with the output option is left alone. |
| qubes-desktop-linux-manager | A line of qube output that was not valid UTF-8, or a progress line for an unknown qube, ended the reader of that pipe in the updater. The updater then stopped draining the pipe and the update could hang. | Bad bytes are replaced, and progress lines for unknown qubes are skipped. |
| qubes-desktop-linux-manager | Only "Attach to qube" marked a target as blocked when its `devices_denied` list matched the device. The entries that detach and attach, and the ones that attach to a new disposable, did not. A disposable does not inherit the list of its template, so nothing else stopped the attach. | A common base class of the four widgets makes the check. |
| qubes-desktop-linux-manager | After `devices_denied` changed, `qui-devices` refreshed the list of attachable qubes but not that of disposable templates. | Both sets are refreshed, and the loop does not stop at the first match. |
| qubes-manager | After Cancel in the backup wizard, the event loop of the "Backup aborted!" box delivered the result of the cancelled backup. The user got a second error box, and a backup that had just finished also ran the poweroff from "turn off when done". The "Error cancelling backup!" box, which opens when qubesd no longer knows the backup, did the same. | The thread's finished signal is disconnected before the cancel request. |

## Commits

The commits come out the same on every machine, so `verify.sh` compares them with these hashes and with `trees.json`.

| Repository | Base commit | Patch commits | `HEAD^{tree}` |
|---|---|---|---|
| qubes-app-linux-usb-proxy | `7c09f19ec50519fafa578d7edace23e6f8be8760` | `0c32f5f159d1d4b3d2a9867a274cd69364d6b149`<br>`b34aed5b2752856538a0f47ce02d3af5f43ffee9`<br>`a7dbb67264c0ed24196e7a4a5f3c659976ac9c45` | `e15a9b0543b672eddc726f4c0a9db2a7b26eee69` |
| qubes-app-u2f | `c3e581b080c4315a3d311bdc4d5ac873cfcfa796` | `e00fdbe163a12898d501f817e79b052e71983b88`<br>`74966ab84d88bec330aadef18f236ff495a6d960`<br>`278b9108c1e6562cdfe56ccfaa59b7625f76fd22`<br>`324614ed0caa7d3ca5644fa7ef98e280c92e3397` | `2532a9c61675e7719b807fcd11e85cf0f5c89e69` |
| qubes-app-linux-split-gpg2 | `c72f19ce425e16f5120322422c52ad1568ffcbb2` | `325dd74489653027810d8b45f72ba741332a0199`<br>`476602a5f1582ea5d989d886d7c415d5f8d10fd3` | `d980a08e5829b75699086b5571a816714c5e404f` |
| qubes-app-linux-pdf-converter | `653c74b0ada4b3661eb18b8fc6f290e7d26c9ccf` | `048fb01a97e2bd8b0a180522605f569f4ce7c4c3`<br>`d76e29bee28f5f7cf72600a94e7ff1b3716bd79f` | `56e4131c8b07383934077409883cbc9d23a3893c` |
| qubes-app-linux-img-converter | `75af5cf5c3730aafe678cc93c7e44d24e08b316d` | `1e49dbf7c4bedb014be58206318c717cea936f19` | `929efd191a26168849a885ba11850a5c54ed6b25` |
| qubes-desktop-linux-manager | `29328b587ebcd80ad524d02ff3253600e35747ee` | `a5439cb2abbc5512650a161d9bac07a8545b1eea`<br>`dccedfa77e3f48c1e4026972670eb9cfede9c2a1`<br>`0f837b515fc564fe676791710ed832e4688105a4`<br>`11ebc1428190a789b3d93a106a97f8b8a62f3349`<br>`0c00d9cd2b0307bb85d8ba14695de253690bfe24` | `458d1e0fd00ff3c64952274c2aba84fc8d426ea3` |
| qubes-manager | `a12e503d527ddbf4d9214bf6b39f5b1d9ec801d9` | `0d959f778cfa15d61a40f5fb95c67c3bac7ced6b`<br>`b931ca57b99683ad06bb004f0ef34792b47c906a` | `5bb6f277aad6a87cd8f69007290b5d777267e1e1` |

The tests are in their own commits, after the fix they need. The `usb-export` fix and `qubes-app-linux-img-converter` have no test commit, because neither keeps shell or script tests. Their checks are in `harnesses/`. In `qubes-app-u2f` the first commit changes two existing tests so that they keep passing after the fix. That is why the shape check warns about removed test lines there. The fourth commit also gives the last line of `test_qctap_proxy.py` a newline. In `qubes-desktop-linux-manager` one import line of `test_device_input_warning.py` grows by one name.

## Run it

```
REPOS_DIR=/path/to/clones PYTHON=/path/to/python ./verify.sh
```

`REPOS_DIR` holds one clone per repository, named as in the table, with the base commits in their history. The Python checks also read unpatched clones of four other repositories from `REPOS_DIR`: core-admin, core-admin-client, core-qrexec and linux-utils. The log lists their commits. `PYTHON` names an interpreter that has pytest, pytest-asyncio, pytest-qt, PyQt6, fido2, gbulb, qasync, tqdm, Jinja2 and PyGObject. `RCC` names the Qt resource compiler that builds the qubes-manager resources. The checks also need gpg, xvfb-run and make. For each repository the script does four things:

1. It clones the base commit and applies only the test commits with `git apply`.
2. It runs the checks from `harnesses/`, which must fail.
3. It applies all patches with `git am --committer-date-is-author-date` and compares every commit and tree hash with `trees.json`.
4. It runs the same checks again, which must pass.

A passing run ends `verification.log` with `ALL CHECKS PASSED`. The log in this folder comes from one such run. The script exits with status 2 and stops if a check does not build or start, for example because a module or one of the four dependency clones is missing. Such a run says nothing about the patches and never counts as a failed check.

## What the checks run

| Repository | Check |
|---|---|
| qubes-app-linux-usb-proxy | The new `TC_30_USBProxy_core3` tests and the whole class, with the real `core3ext.py` and the `qubes-core-admin` classes. Also the real `src/usb-export`, run against a directory that stands in for sysfs and a directory that stands in for QubesDB. Only the three path constants at the top of the script point at these directories. |
| qubes-app-u2f | The new tests and the whole `qubesctap/tests` suite. The report test builds a real `uhid_event`. |
| qubes-app-linux-split-gpg2 | The new test and all `TC_Config` tests, which build keyrings with the real `gpg`. |
| qubes-app-linux-pdf-converter | The new tests and the whole suite, except one test that fails for root on any commit. |
| qubes-app-linux-img-converter | The real `qvm-set-wallpaper`, loaded with stand-ins for the image library and the VM. |
| qubes-desktop-linux-manager | The new tests and the suites of the tray widgets and the updater, under Xvfb. The fake qubes come from `qubesadmin.tests.mock_app` and plain mocks. |
| qubes-manager | The new tests and the whole suite, under Xvfb with Qt's offscreen platform. The tests let the message boxes process events, as real boxes do, and replace the poweroff call, so no test can turn the machine off. |

## Not tested

None of this ran in a Qubes OS dom0 or in a qube, and no GUI screenshot was taken. The checks use stand-ins for everything below the code they run. There was no real USB device and no sys-usb qube, no qrexec call, no kernel uhid device or FIDO key, no real qubesd and no running backup.

The `qubes-app-linux-split-gpg2` test shows that the lock is held while the keyring is rebuilt. It does not start several `qubes.Gpg2` calls at once. The `TC_Server` tests of that repository start a `gpg-agent` behind the test server. They hang on this host on the unpatched base too, so they are not run here.

`qubes-app-linux-usb-proxy` has no shell tests. The `usb-export` check replaces the status update that the kernel makes and the QubesDB tools with shell stand-ins, and its fake sleep polls faster.

## Size of the desktop manager branch

The shape check warns that the `qubes-desktop-linux-manager` branch changes 40 non-test lines, above the limit of 30 (C3.1). The fix commits change 4, 33 and 3 lines. The 33 are in the widget base class: 11 lines are added and 22 are removed, because three copies of the same `__init__` go away. It warns about the repeated `__init__` signature too. Other widgets of that file, which this branch does not touch, have the same signature.

## Left alone

- qubes-app-linux-usb-proxy: the attach event still fires when the target qube has stopped. A new attach within one second of a detach can still see the old connected-to entry, because the detach does not wait for the old export.
- qubes-app-u2f: the make-credential service still exits with status 0 after a failed registration. The client turns any non-zero status into "not satisfied" and drops the CTAP error that the service wrote, and an existing test expects the status 0. Resyncing a busy channel with an init packet and running concurrent commands on one channel need a design decision.
- qubes-app-linux-split-gpg2: GnuPG 2.4.4 has no show-sigs list option, so the claimed mix-up of fingerprints in the key description could not be reproduced. The s-expression parser still refuses a space after a length-prefixed token, and the agent does not send one.
- qubes-app-linux-pdf-converter: a video header for an input with a pdf name is still accepted. The client re-encodes the output, and the disposable can only change its type. The leak of a render task on the server happens inside the disposable that is destroyed afterwards.
- qubes-app-linux-img-converter: the Nautilus entry for files without an extension is unchanged, and so is the move without a double dash. The argument is an absolute path from Nautilus, so it cannot start with a dash.
- qubes-desktop-linux-manager: the Ansible handler and the blocking creation of a disposable need larger changes.
- qubes-manager: the path picker still uses assert. Its callers catch every exception and show one warning, so a path that is not ASCII ends in the same box as before. A path picked in a qube points into that qube. The refresh of the template list is unchanged.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the issues | Gemini 4 Carbon |
| Patches, checks, `verify.sh` and this page | Claude Sonnet 5.5 |
| Independent review, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the issues, Claude Sonnet 5.5 wrote the patches, checks and this page, and Gemini 4 Neon reviewed them in two rounds, without hand checks.
