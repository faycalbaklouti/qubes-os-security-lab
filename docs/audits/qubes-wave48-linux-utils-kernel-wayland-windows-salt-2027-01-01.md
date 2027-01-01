# Wave 48: Linux utils, kernel updater, Wayland and Windows agents, admin client, appmenus and Salt

This wave audited 11 Qubes OS repositories for Qubes OS 4.3.2. It published 23 tracker-only commits (19 fixes and 4 test commits) in all 11 of them, in two verified proof bundles. We submitted nothing upstream.

None of the 33 findings is a confirmed security issue, and none of the fixes is presented as one. Two findings in the optional Windows Tools involve a peer qube. The audit read them in the source, did not run them and did not patch them.

Bundle 1 covers the Linux utils, the kernel updater, the Wayland GUI agent and the two Windows agents. Bundle 2 covers the admin client, appmenus and four Salt repositories.

## Scope

Two audit tracks read the code. Track 1 read it without running it. Track 2 confirmed each finding with a test against the unchanged upstream source. A later step wrote the fixes and a before and after check for each one.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| Linux utils, kernel updater, Wayland GUI agent, Windows agent and Windows GUI agent | 5 | 21 | 5 |
| Admin client, appmenus and Salt | 6 | 12 | 6 |

Every audited repository has at least one commit. That does not make any of them clean, because a repository with a commit can still have open findings (see the last table). The Bundle 2 checks also read `qubes-mgmt-salt-base` as a pinned test dependency. The audit did not cover it, and it has no commit.

Both tracks compared each finding with open issues, pull requests, Qubes security bulletins and earlier waves. They set aside 28 candidates that these already cover. One more lead checked safe: `lxml` 5.2.1 does not resolve external entities in the XML files of a backup by default.

## Bundle 1: Linux utils, kernel updater, Wayland agent and Windows agents

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-linux-utils` | 3 | If `gptfix` cannot read the partition table, it exits with the I/O error status instead of 0, so the dracut init stops with an error instead of waiting for `/dev/xvda1` forever. `gptfix` also rejects a header that names another sector as its own and a partition that ends before it starts, and falls back to the other copy of the table. `qubes-dmroot-udev` triggers the new rule through `/sys/class/block`, because a partition has no entry under `/sys/block`. Three fixes. |
| `QubesOS/qubes-linux-kernel` | 1 | `kernel-updater.py` matches the branch version itself or the branch version followed by a dot, so `stable-6.1` no longer reports an update to 6.12 or 6.18. One fix. |
| `QubesOS/qubes-gui-agent-wayland` | 2 | Pasting an empty clipboard no longer aborts the compositor. An X11 window that loses its transient parent no longer makes it read a null pointer. Two fixes. |
| `QubesOS/qubes-core-agent-windows` | 2 | `qopen-in-vm.exe` calls its error callback only when one is set, so an error no longer crashes it before the message box. `clipboard-copy.exe` compares the UTF-8 conversion result with `ERROR_SUCCESS`, so a text that is too long or has an unpaired surrogate fails the copy instead of copying zero bytes. Two fixes. |
| `QubesOS/qubes-gui-agent-windows` | 1 | `CaptureTeardown()` keeps the shared framebuffer when revoking its grants failed, so the GUI domain cannot map pages that Windows reuses. One fix. |

Proof bundle: [qubes-defensive-linux-utils-kernel-wayland-windows-20270101](../../proofs/qubes-defensive-linux-utils-kernel-wayland-windows-20270101/README.md), also as a [folder at commit 334c628](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/334c628c931ff5e3fe2c210dcd5382cf073893f0/proofs/qubes-defensive-linux-utils-kernel-wayland-windows-20270101). It holds 9 commits in 5 repositories, one problem per commit, and no test files in the repositories. The checks live in the bundle.

Some fixes change behavior. `gptfix` now rejects two kinds of partition table that the old code accepted, and falls back to the other copy. The Windows framebuffer now leaks when its grants cannot be revoked, instead of being freed while the GUI domain can still map it. The kernel updater patch applies to every branch, because the script is the same file on `main` and on the 6.1, 6.12 and 6.18 stable branches.

## Bundle 2: admin client, appmenus and Salt

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-core-admin-client` | 4 | The log of a paranoid-mode restore keeps a tilde instead of turning it into a dot. `DeviceInfo.subdevices` no longer raises `AttributeError` for every device. Two fixes, 2 test commits. |
| `QubesOS/qubes-desktop-linux-common` | 4 | `sanitise_categories()` returns an empty string instead of a lone semicolon, so a desktop entry no longer starts with an empty category. A localized key such as `Comment[es_419]` now parses as a key and is skipped. The old pattern found a `name:Key=value` sequence in the value and created an application entry from it. Two fixes, 2 test commits. |
| `QubesOS/qubes-mgmt-salt` | 1 | `ssh-wrapper` passes non-ASCII text through instead of ending with `UnicodeEncodeError`. One fix. |
| `QubesOS/qubes-mgmt-salt-dom0-update` | 2 | `_sanitize_output()` removes every color sequence, so `_[0m` no longer reaches the package list parser as a token. `latest_version()` reports a failed update call with the intended Salt error instead of a `TypeError`. Two fixes. |
| `QubesOS/qubes-mgmt-salt-dom0-qvm` | 2 | Detaching a device with `qvm.devices` builds the assignment with `DeviceAssignment.new()` and no longer fails with a `TypeError`. The service, feature and tag functions no longer skip entries while they remove duplicates. Two fixes. |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | 1 | The shared qube template passes the `devices` and `firewall` settings to the `qvm.vm` state instead of dropping them. One fix. |

Proof bundle: [qubes-defensive-admin-client-appmenus-salt-dom0-20270101](../../proofs/qubes-defensive-admin-client-appmenus-salt-dom0-20270101/README.md), also as a [folder at commit 1490c68](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/1490c6828b0f6512ce21933fdf0ad54cedf8ae11/proofs/qubes-defensive-admin-client-appmenus-salt-dom0-20270101). It holds 14 commits in 6 repositories: 10 fixes and 4 test commits. The two Python repositories carry their tests in separate commits. The four Salt repositories have no test fixtures, so their checks are harnesses in the bundle.

The audit read in the code that the menu entry from the locale key bug belongs to the qube that sent the data. The entry carries that qube's name and color and starts a program inside that qube. So nothing crosses a qube boundary, and the audit did not rate the bug as a security issue.

A review dropped two more changes, because no real input shows their effect. The Track 2 tests had confirmed both defects in isolation. The GUI daemon config check never receives a non-ASCII value, and the empty default whitelist prints the same output as before. We kept neither change.

## Three findings that need a closer look

The audit read these three findings in the source and did not run them. None has a patch. The last table lists the main items that stay open.

### The u2mfn kernel module

The 6.12 and 6.18 kernel packages still build the `u2mfn` kernel module from an old branch of `qubes-linux-utils`. The pin is on `release4.0`, and the file is gone from `main`. In that file, the mmap handler keeps a kernel address from `__get_free_page()`, and the release handler passes the same address to `__free_page()`, which expects a pointer to a page structure. The ioctl handler also walks page tables without the mmap lock.

The audit rated this high severity, because a local user of the module can corrupt kernel memory, but it found no effect across qubes. The module is not loaded by default, and `/proc/u2mfn` is a local file, so the damage stays inside the qube that loads it.

We left it alone for three reasons. The source lives only on the old branch, so a commit on `main` cannot carry a fix. A check needs a kernel build, which the audit host could not run. And dropping the module from the two kernel packages is the maintainers' decision.

### Two findings in the optional Windows Tools

Two findings in `qubes-core-agent-windows` involve a peer qube. In `qrexec-wrapper.exe`, which runs as `SYSTEM`, a peer that disconnects or sends a bad message makes the event loop return while the output threads of the child still run. The wrapper then closes the vchan and frees the child record under them. In `get-image-rgba.exe`, a short input is read past its end. An icon that is not 32 bits per pixel makes the program write more bytes to the RPC output than it allocated, so the reply carries heap bytes.

Any qube that policy lets call the service can trigger either one. `qubes.GetImageRGBA` normally serves dom0 only. Qubes Windows Tools are optional and community-maintained, so the audit rated both outside the bulletin bar. Both need a Windows qube to reproduce. We did not run either one, wrote no patch for them, and claim no confirmed break.

## Verification

Each bundle has a `verify.sh` that rebuilds the patched trees from the patches on clean clones and compares every commit and tree with the recorded hashes. The script runs each fix check on the base tree, where it must fail, and again on the patched tree, where it must pass. Both logs end with `ALL CHECKS PASSED`.

| Run | Check | Result |
|---|---|---|
| Bundle 1 | The real `gptfixer/gpt.c` compiles with the address and undefined behavior sanitizers and reads disk images that the check builds. The real `qubes-dmroot-udev` runs with `bash` in a private mount namespace. `kernel-updater.py` loads as a module with `requests.get()` replaced. The Wayland and Windows code compiles with `gcc` against stand-in headers, and two functions are copied out of their files unchanged. | 23 cases. The 10 `fix-*` cases fail on the base and pass with the patches. The 13 `keep-*` cases pass both times. The repository's own `gptfixer/test.sh` passes before and after. |
| Bundle 2 | Each fix has a test that must pass with the fix, fail on the base and fail again with the fix reverted. The touched upstream suites run with `pylint` as their CI runs it. The Salt modules import under Salt 3007.1 with a mocked Admin API, and the Jinja template renders outside Salt. | All 10 fixes pass the three arms. The admin client suite goes from 81 to 83 tests and the appmenus suite from 22 to 24. `pylint` exits 0 on both. |
| Review | An independent review rebuilt every commit and tree on fresh clones, ran both `verify.sh` scripts again and read all 19 fixes. | Both bundles were cleared. Each fresh log matched the shipped log byte for byte. |

Nothing ran on a Qubes OS system, in a real qube or in a Windows qube. Track 1 read its findings in the source only, and its checks cover the fixes, not the findings left alone. The Windows sources never saw MSVC or the EWDK, so a compiler warning or a Windows behavior that the stand-in headers hide would not show. The Wayland code ran without `wlroots`, a GUI daemon or a Xen vchan. The kernel updater never contacted `kernel.org`, and no kernel or package was built. The `gptfix` check calls an internal function, so the exit status that the initramfs scripts see, which depends on `main()`, was not run.

The Salt fixes ran on plain Linux with Python 3.12.3. No `qubesctl` run touched a dom0, and we did not confirm that `qubes-dom0-update` prints a reset sequence followed by a newline. The detach fix is checked only up to the call to `unassign()`. The other test suites of the patched repositories did not run, apart from `gptfixer/test.sh` and the two upstream suites above.

## Observations without a patch

A fix can close one defect of a finding and leave its others open. This table lists the main items that stay open, and it leaves out smaller defects of the same findings. Each item was read in the source or shown in a local test, and none ran on Qubes OS.

| Repository | Left unpatched | Why |
|---|---|---|
| `qubes-linux-utils` | `u2mfn.c`, described above. | Maintainers' decision, and a check needs a kernel build. |
| `qubes-linux-kernel` | The Xen block and network backend crash fix in `stable-6.12` lacks two changes that `stable-6.18` has, and the audit read a possible probe deadlock from the gap. The `%preun` script of `kernel.spec.in` matches names with an unescaped pattern. | Porting needs a kernel build. The second is not part of this series. |
| `qubes-gui-agent-wayland` | Window ids go stale after a reconnect. `qubes_buffer_create()` allocates four bytes too few for a one-page buffer. The keymap offset is off by eight. The clipboard pipe can block the compositor. A window title, app id or class that is NULL reaches `strncpy()`. | Each needs a running compositor to check. |
| `qubes-core-agent-windows` | The race in `qrexec-wrapper.exe`, unchecked message lengths in the agent service and the over-read in `get-image-rgba.exe`. `clipboard-copy.exe` unlocks the clipboard memory after it closes the clipboard. `wait-for-logon.exe` and `file-receiver` have smaller problems. | Need a Windows qube to reproduce. |
| `qubes-gui-agent-windows` | Races in the resolution thread, a division by zero in the pointer code, and missing NULL checks and handle leaks in the capture code. | Need a Windows qube to reproduce. |
| `qubes-core-admin-client` | `verify_rpm()` in `qvm-template` does not compare the version in the package header with the requested one. By the audit's reading, an update qube could serve an older signed package. The test used a mocked header. The restore treats `vm1` as a prefix of `vm10`. The paranoid restore reads logs and tokens without a size limit. Device serials with `+` or `*` are mangled and then fail to parse. `qvm-start-daemon` crashes on a non-integer `gui-*` feature. | Need a larger change or a design decision. |
| `qubes-desktop-linux-common` | Menu entries stay after an uninstall, because `xdg-desktop-menu uninstall` gets paths it cannot match. The appmenus extension loses queued updates and removals when they race. `get_appmenus()` crashes on input that is not UTF-8. | Need a larger change. |
| `qubes-mgmt-salt` | The copy of `/srv` for a management disposable includes files outside the configured roots and follows symlinks. `qubes.SaltLinuxVM` merges the `_tops` directories in unsorted order. `qubesctl` crashes on an empty command and ignores unknown `--targets`. | Exposure needs a non-default layout of dom0. The rest needs a larger change or a design decision. |
| `qubes-mgmt-salt-dom0-update` | `_yum_pkginfo()` reads the package list in groups of three words. A status line such as `Repositories loaded.` shifts every later group, and the function returns no upgrades. | Needs a larger change to the parser. |
| `qubes-mgmt-salt-dom0-qvm` | `qubesctl qvm.devices <qube> attach <device>` fails in `parse_device()`. The `qvm.devices` list state crashes on a dict, and `template_installed` returns a tuple as its comment. | The first came up during the fix. Neither is part of this series. |
| `qubes-mgmt-salt-dom0-virtual-machines` | `sys-audio.sls` ignores `qvm:sys-audio:name`, `sys-gui-gpu.sls` omits the backlight package and service, and `usb-keyboard.sls` conflicts with the input policy of `sys-usb.sls`. | Not part of this series. |

## Result

No exploit was run against Qubes OS and no Qubes OS security impact is confirmed. The 19 fixes are reliability or hardening changes, and the other 4 commits are tests.

Two of the patched packages take input from less trusted places. `qubesappmenus` in dom0 parses menu data that any qube sends, and the paranoid-mode restore of the admin client prints a log that a disposable writes. Their fixes were tested only in local harnesses, not on Qubes OS.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in Track 1 | Gemini 4 Neon |
| Bug finding in Track 2 | Gemini 4 Carbon |
| Patches, tests, harnesses and bundle texts | Claude Sonnet 5.5 |
| Review of both bundles | Gemini 4 Neon |
| This report | Claude Sonnet 5.5, after Claude Sonnet 5.6 read the first inputs before a provider fallback |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, tests and this report, and Gemini 4 Neon reviewed the patches, without hand checks.
