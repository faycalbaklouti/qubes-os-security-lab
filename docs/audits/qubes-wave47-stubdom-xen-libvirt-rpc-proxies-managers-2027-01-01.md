# Wave 47: stubdomain, Xen and libvirt patch queues, RPC proxies, converters and desktop managers

This wave audited 10 Qubes OS repositories for Qubes OS 4.3.2. It published 26 tracker-only commits (18 fixes and 8 test commits) in all 10 of them, in two verified proof bundles. We submitted nothing upstream, and that includes the Xen and libvirt projects.

The audit tracks rated none of their 24 findings as a candidate for a Qubes Security Bulletin. Every fix is a reliability or hardening change. We tested none of them on a live Qubes OS, on Xen or in a real qube, and no person has read the patches yet.

Bundle 1 covers the downstream patch queues for libvirt, Xen and the Linux stubdomain. Bundle 2 covers the USB, U2F and split GPG proxies, the PDF and image converters and the two desktop manager packages.

## Scope

Two audit tracks read the code and checked each finding with a test or a source check against the unchanged source. A finding can bundle more than one defect.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| Downstream patch queues for libvirt, Xen and the Linux stubdomain | 3 | 15 | 3 |
| USB, U2F and split GPG proxies, converters and desktop managers | 7 | 9 | 7 |

A repository with a commit can still have open findings (see the section on findings without a patch). The second track suggested a low-severity security tag for two of its findings. The section after Bundle 2 describes them.

## Bundle 1: patch queues for libvirt, Xen and the Linux stubdomain

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-core-libvirt` | 2 | An unknown emulator type is reported before its string is freed, and a later parse error no longer frees the same pointer twice. A failed guest pause unpauses the stubdomain again. The resume runs the stubdomain first and pauses it again if the guest then fails to resume, so libvirt and Xen agree on the state. The stubdomain state query initializes and disposes its `libxl_dominfo`. Two fixes. |
| `QubesOS/qubes-vmm-xen` | 3 | Device removal returns an error when the xenstore read of the backend path fails, instead of crashing the toolstack on a NULL pointer. The MFN hypercall releases its domain and p2m locks on every error path, and only dom0 can call it. The insecure PV passthrough check uses `strtok_r()` and atomic access to its cache, and it opens `/proc/cmdline` only when no answer is cached. Three fixes. |
| `QubesOS/qubes-vmm-xen-stubdom-linux` | 2 | The legacy VBIOS copy now maps `/dev/mem`, so the guest gets the host VBIOS and no longer 128 KiB of zeroes. The `init` script stops waiting for the QMP socket when QEMU has died, so the stubdomain no longer hangs without a message. Two fixes. |

Proof bundle: [qubes-defensive-stubdom-vmmxen-libvirt-patches-20270101](../../proofs/qubes-defensive-stubdom-vmmxen-libvirt-patches-20270101/README.md), also as a [folder at commit a0828e5](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a0828e56040f911dc269a0aaa41e95e740d05074/proofs/qubes-defensive-stubdom-vmmxen-libvirt-patches-20270101). It holds 7 commits in 3 repositories, one defect per commit, on top of `release4.3`. The file `trees.json` records every base, commit and tree.

Six of the seven commits edit downstream `.patch` files in place, because that file holds the code. The seventh edits the stubdomain `init` script. Each commit changes 2 to 29 lines of code.

## Bundle 2: USB, U2F and split GPG proxies, converters and desktop managers

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-app-linux-usb-proxy` | 3 | A quick detach and attach no longer lets the old `usb-export` remove the entries of the new one. An exiting export now removes them only when `x-pid` holds its own process. The notification to the watchers is a command of its own now, so they receive it. With an ask-to-attach assignment, the device is looked up again after the user answers, and the attach is skipped when it no longer matches the assignment. Two fixes, 1 test commit. |
| `QubesOS/qubes-app-u2f` | 4 | Kernel requests for a HID report get a reply, where the uhid reader used to fail with an `AttributeError`. The serial option of `qctap-proxy` accepts its values, because the value is encoded instead of passed to `bytes()`. Two fixes, 2 test commits. |
| `QubesOS/qubes-app-linux-split-gpg2` | 2 | The refresh of `qubes-auto-keyring` runs under an exclusive lock next to the keyring, so parallel `qubes.Gpg2` calls no longer remove the directory while another call builds or uses it. One fix, 1 test commit. |
| `QubesOS/qubes-app-linux-pdf-converter` | 2 | A list with files that share a stem in one directory is refused before anything is converted. Two files such as `report.docx` and `report.xlsx` no longer overwrite each other's output, and the option that removes or archives the originals can no longer lose both. One fix, 1 test commit. |
| `QubesOS/qubes-app-linux-img-converter` | 1 | `qvm-set-wallpaper` removes the empty `wallpaper-*.png` file when it cannot save the image, for example on a full disk, and passes the error on. A file that the user names with the output option stays. One fix. |
| `QubesOS/qubes-desktop-linux-manager` | 5 | The updater replaces bad bytes in qube output and skips progress lines for unknown qubes, so its pipe reader no longer stops and the update no longer hangs. All four attach entries of the device menu now mark a blocked target through a common base class. After `devices_denied` changes, the tray refreshes the disposable templates too. Three fixes, 2 test commits. |
| `QubesOS/qubes-manager` | 2 | The backup wizard disconnects the finished signal of its thread before it sends the cancel request. Cancel no longer opens a second error box, and a backup that just finished no longer runs the poweroff of the "turn off when done" option. One fix, 1 test commit. |

Proof bundle: [qubes-defensive-rpc-proxies-converters-managers-20270101](../../proofs/qubes-defensive-rpc-proxies-converters-managers-20270101/README.md), also as a [folder at commit 8f82b3c](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8f82b3c81c2598659254b6c4b986e9d11b5f2652/proofs/qubes-defensive-rpc-proxies-converters-managers-20270101). It holds 19 commits in 7 repositories on top of `main`, and `trees.json` records every base, commit and tree.

The tests are in their own commits after the fix they need, except one commit in `qubes-app-u2f` that first updates two existing tests. The `usb-export` fix and the image converter have no test commit, because neither keeps shell or script tests, so their checks live in the bundle.

## Two findings at a trust boundary

The second track suggested a low-severity security tag for two of its findings. We keep both as hardening, because we tested neither on a live Qubes OS.

With an ask-to-attach USB assignment, `qubes-app-linux-usb-proxy` attached whatever sat on the port after the user clicked Allow. If another device took the port while the dialog was open, the qube got that device and not the approved one. The new test shows this with stand-in devices, and no real USB device or sys-usb qube was involved. The swap has to happen during the dialog, and the assignment has to be ask-to-attach.

In `qubes-desktop-linux-manager`, three of the four attach entries did not mark a target as blocked when its `devices_denied` list matched the device. A disposable does not inherit the list of its template, so nothing else stopped such an attach. The user has to pick that entry.

## Verification

Each bundle has a `verify.sh` that applies its commits to clean clones and compares every commit and tree with the recorded hashes. The script runs each check on the base tree, where the new checks must fail, and again on the patched tree, where all must pass. Both logs end with `ALL CHECKS PASSED`.

| Run | Check | Result |
|---|---|---|
| Bundle 1, patch application | The commits are applied with `git am` to clean clones of the three base commits. The whole libvirt 10.5.0 and Xen 4.19.6 patch queues are applied with GNU `patch` and no fuzz. | Every commit and tree matches `trees.json`. 19 libvirt patches and 86 Xen patches apply. |
| Bundle 1, compile and models | `domain_conf.c` is compiled with the fixed libvirt queue. Six C harnesses take the code of the edited patch files and run it with the address and undefined behavior sanitizers against small models of the functions it calls. A seventh shell harness runs the wait loop of the `init` script in dash, bash and BusyBox sh. | `domain_conf.c` builds, and the new error text is in the object file. All 37 scenarios pass on the fixed tree, and 19 of them fail on the base tree. |
| Bundle 2, tests | Six repositories run their new tests and the suites around them with `pytest`, and the real `usb-export` and `qvm-set-wallpaper` scripts run against stand-ins. The tests use stand-ins for USB devices, the FIDO key, qubesd and qrexec, and the GUI tests run under `Xvfb` or the Qt offscreen platform. | 18 checks fail on the base and pass with the fixes. The suites pass with 20, 76, 8, 98, 146 and 433 tests, and each script passes 5 checks. |

Applying a patch to the real source and compiling one file show that the patches fit the code. They do not show that a fix works. The harnesses and tests do that for the changed code only.

Nothing ran on a Qubes OS system, on Xen or in a real qube. Nobody booted a stubdomain or started the libvirt daemon, and the tests used no real USB device, FIDO key, qrexec call, qubesd or backup. The build compiled `domain_conf.c` against the real libvirt sources. It did not compile the Xen hunks, the QEMU hunk or the libxl driver. Nobody race tested the atomic operations in the PV passthrough fix. The split GPG test shows that the rebuild holds the lock, but it does not start parallel `qubes.Gpg2` calls.

Not every suite ran in full. The USB proxy run covers its `TC_30_USBProxy_core3` class. The split GPG run covers the `TC_Config` tests, because the `TC_Server` tests hang on the build host, also on the base. The desktop manager run covers the tray widgets and the updater. The `qubes-manager` run skips one screenshot test that needs a screenshot folder. The converter run deselects one test that fails for root on any commit.

## Findings without a patch

| Repository | Left unpatched | Why |
|---|---|---|
| `qubes-core-libvirt` | Restoring a domain with a replacement XML skips the ABI stability check and the second access check. `virPCIDeviceReset()` leaves a stale error after a `nostrictreset` success, and the parser ignores invalid values of that attribute. The spec file appends its `libvirtd.conf` settings after the build step. | Not part of this series. All three sit in dom0 or in packaging. |
| `qubes-vmm-xen` | For a vchan client, `libxenvchan_close()` calls the server unshare function with the client handle. | Our open pull request [QubesOS/qubes-vmm-xen#224](https://github.com/QubesOS/qubes-vmm-xen/pull/224) already changes patch 0602. |
| `qubes-vmm-xen` | The stubdomain suspend code leaks an event channel and its lock file, and `libxl__dm_resume()` unpauses a crashed stubdomain. | Needs a change of its own. |
| `qubes-vmm-xen` | The IGD permission code of patch 1017 targets dom0 when an HVM has no stubdomain. The `mwait-idle-acpi` patch has four defects, among them a write to read-only memory at runtime. | Not part of this series. Both are opt-in, and only dom0 can trigger the second. |
| `qubes-vmm-xen-stubdom-linux` | The socket proxy helper spins on `EAGAIN`, closes a descriptor twice, rejects the `-r` option and reads an empty socket path as descriptor 0. | The dom0 copy of the proxy needs the same change. |
| `qubes-vmm-xen-stubdom-linux` | The MSI-X patch guards code with a macro that no build defines. The `init` script still mishandles an empty audio domain and two `ifname` entries. | Not part of this series. |
| `qubes-app-linux-usb-proxy` | The attach event still fires when the target qube has stopped. A new attach within one second of a detach can still see the old `connected-to` entry, because the detach does not wait for the old export. | Not part of this series. |
| `qubes-app-u2f` | The make-credential service still exits with status 0 after a failed registration. Resyncing a busy channel and running concurrent commands on one channel are also open. | The client turns any non-zero status into "not satisfied" and drops the CTAP error, and an existing test expects the status 0. The channel handling needs a design decision. |
| `qubes-app-linux-split-gpg2` | The claimed mix-up of fingerprints in the key description could not be reproduced with GnuPG 2.4.4. The s-expression parser still refuses a space after a length-prefixed token. | The agent does not send that space. |
| `qubes-app-linux-pdf-converter` | A video header for an input with a pdf name is still accepted, and a render task leaks on the server. | The client re-encodes the output, and the leak happens inside the disposable that is destroyed afterwards. |
| `qubes-app-linux-img-converter` | The Nautilus entry for files without an extension and the move without a double dash are unchanged. | Not part of this series. The move gets an absolute path from Nautilus, so it cannot start with a dash. |
| `qubes-desktop-linux-manager` | The Ansible handler and the blocking creation of a disposable are unchanged. | Both need larger changes. |
| `qubes-manager` | The path picker still checks the path from a qube with `assert`, which Python skips under `-O`. The refresh of the template list is unchanged. | Its callers catch every exception and show one warning, and a path picked in a qube points into that qube. |

## Result

We ran no exploit against Qubes OS and confirmed no Qubes OS security impact. The 26 commits are 18 reliability or hardening fixes and 8 tests for them.

The patches are not ready to send. They carry no `Signed-off-by`, and no person has read them. The libvirt project declines patches derived from AI generated content, so the two libvirt fixes would need a human author before anyone sends them to libvirt itself.

Five packages sit on interfaces between qubes. They are the USB, U2F and split GPG proxies and the two converters, and only local harnesses tested them.

<details><summary>Commit and tree hashes</summary>

Bundle 1 sits on `release4.3` and Bundle 2 on `main`, at the commits the audit read.

| Repository | Base | Commits | `HEAD^{tree}` |
|---|---|---|---|
| `qubes-core-libvirt` | `6075db6be6e742790b767891ac7233937d904a87` | `ce79991861ff2d2742b0f43bed61f59f210522bb`<br>`592bf80c239c67040867010ef352704332ebe5c1` | `5e9969aead3ca099970a6860689782d03710f176` |
| `qubes-vmm-xen` | `bc267922e79e60d5e75827c02862807404a43011` | `5f88178de11d673b5d50de4248c22f1f9aac545f`<br>`ad468e3dacdea958f69d36dac23157e916414b21`<br>`11799b5927df91e3ecc90b4c1f44247706971011` | `3d44d3a46a39e4d67ace3ea5cde318a8610396b1` |
| `qubes-vmm-xen-stubdom-linux` | `45b6b8687b080947b2643910c5897ad3d95ddc50` | `d26a29fdec715882021c6c8e56f4f0af1c5e435a`<br>`188e6e7a3a35682c53b1d24dab12b5a785f4939f` | `071518de5ddc4d8a98a077b1c6e5b1d4a6ef33fb` |
| `qubes-app-linux-usb-proxy` | `7c09f19ec50519fafa578d7edace23e6f8be8760` | `0c32f5f159d1d4b3d2a9867a274cd69364d6b149`<br>`b34aed5b2752856538a0f47ce02d3af5f43ffee9`<br>`a7dbb67264c0ed24196e7a4a5f3c659976ac9c45` | `e15a9b0543b672eddc726f4c0a9db2a7b26eee69` |
| `qubes-app-u2f` | `c3e581b080c4315a3d311bdc4d5ac873cfcfa796` | `e00fdbe163a12898d501f817e79b052e71983b88`<br>`74966ab84d88bec330aadef18f236ff495a6d960`<br>`278b9108c1e6562cdfe56ccfaa59b7625f76fd22`<br>`324614ed0caa7d3ca5644fa7ef98e280c92e3397` | `2532a9c61675e7719b807fcd11e85cf0f5c89e69` |
| `qubes-app-linux-split-gpg2` | `c72f19ce425e16f5120322422c52ad1568ffcbb2` | `325dd74489653027810d8b45f72ba741332a0199`<br>`476602a5f1582ea5d989d886d7c415d5f8d10fd3` | `d980a08e5829b75699086b5571a816714c5e404f` |
| `qubes-app-linux-pdf-converter` | `653c74b0ada4b3661eb18b8fc6f290e7d26c9ccf` | `048fb01a97e2bd8b0a180522605f569f4ce7c4c3`<br>`d76e29bee28f5f7cf72600a94e7ff1b3716bd79f` | `56e4131c8b07383934077409883cbc9d23a3893c` |
| `qubes-app-linux-img-converter` | `75af5cf5c3730aafe678cc93c7e44d24e08b316d` | `1e49dbf7c4bedb014be58206318c717cea936f19` | `929efd191a26168849a885ba11850a5c54ed6b25` |
| `qubes-desktop-linux-manager` | `29328b587ebcd80ad524d02ff3253600e35747ee` | `a5439cb2abbc5512650a161d9bac07a8545b1eea`<br>`dccedfa77e3f48c1e4026972670eb9cfede9c2a1`<br>`0f837b515fc564fe676791710ed832e4688105a4`<br>`11ebc1428190a789b3d93a106a97f8b8a62f3349`<br>`0c00d9cd2b0307bb85d8ba14695de253690bfe24` | `458d1e0fd00ff3c64952274c2aba84fc8d426ea3` |
| `qubes-manager` | `a12e503d527ddbf4d9214bf6b39f5b1d9ec801d9` | `0d959f778cfa15d61a40f5fb95c67c3bac7ced6b`<br>`b931ca57b99683ad06bb004f0ef34792b47c906a` | `5bb6f277aad6a87cd8f69007290b5d777267e1e1` |

</details>

<details><summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in Track 1 | Gemini 4 Neon |
| Bug finding in Track 2 | Gemini 4 Carbon |
| Patches, tests, harnesses and bundle texts | Claude Sonnet 5.5 |
| Review of Bundle 1, four rounds | Gemini 4 Neon |
| Review of Bundle 2, two rounds | Gemini 4 Neon |
| This report | Claude Sonnet 5.6 (initial reads), Claude Sonnet 5.5 |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the defects, Claude Sonnet wrote the fixes, tests and this report, and Gemini 4 Neon reviewed both bundles and this report, without hand checks.
