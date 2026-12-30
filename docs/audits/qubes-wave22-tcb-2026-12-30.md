# Audit update 30 December 2026: Wave 22, GUI tools, Windows Tools, installers and builders, and the Mirage, Whonix and vchan code

On 30 December 2026 we read the newest upstream code of 43 Qubes OS, Qubes Windows Tools, Whonix and Mirage repositories. Four parallel tracks covered the GUI daemon and desktop tools, the Windows agents and PV drivers, the installer, Salt and builder code, and the firewalls, vchan libraries, stubdomain and small RPC apps. We found no new QSB break in default Linux Qubes OS 4.3.2. We did find one 4-byte stack leak in the optional Qubes Windows Tools, and 53 defensive bugs.

The leak is in `file-receiver.exe`, which sends 4 bytes of uninitialized stack memory in the status of every file transfer. We rate it `sec:low` and keep it in our tracker, because new upstream submissions are paused. See [the leak in file-receiver](#the-leak-in-file-receiver) for the grounds.

148 patch files in four proof bundles now cover 52 of the 54 findings, in whole or in part. The bundles touch 32 repositories. The tests are unit, sanitizer and helper harnesses that ran on a build host. No patch ran on a Qubes OS system, in a Windows qube or on Xen, and we opened no upstream pull request or ticket.

Every candidate was checked against the current upstream history, against the Qubes security bulletins up to QSB-132, against our earlier waves and against open upstream pull requests. Each patch bundle was reviewed by a model from another family than the one that wrote the patches. The [model list](#models-used) names every model.

| Track | Area | Repositories | Discovery model turns | Findings | With a patch | In shipped Qubes OS 4.3.2 |
|---|---|---:|---:|---:|---:|---|
| 1 | GUI daemon, desktop tools, window manager settings, menu and manager | 10 | 35 | 13 | 12 | Yes, as reliability bugs in dom0 and GUI domain tools |
| 2 | Windows agents, Windows utility library, PV drivers and the Windows qube creator | 6 | 60 | 9 | 9 | Only in the optional Qubes Windows Tools and a user-run helper script |
| 3 | Installer, Salt, Ansible, builders, split-GPG signing and the Whonix add-on | 13 | 45 | 16 | 16 | Mostly yes. Builder code runs on build hosts only |
| 4 | Mirage and Whonix firewalls, video companion, vchan, stubdomain, libvirt and small apps | 14 | 58 | 16 | 15 | Mostly yes. Two of the 14 repositories are retired or not shipped |

Track 2 has 8 defensive bugs and the 4-byte leak. The other tracks have only defensive bugs, 13, 16 and 16 of them.

## Defensive patches for these findings

Each patch fixes one defect and its test fails on the unpatched source and passes with the fix. Every bundle names the model from another family that reviewed it, and says what its tests did not cover.

| Proof bundle | Track | Patch files | What it covers | Published in commit |
|---|---:|---:|---|---|
| [GUI daemon, desktop manager and menu](../../proofs/qubes-defensive-gui-daemon-desktop-manager-menu-20261230) | 1 | 46 | `qubes-gui-daemon`, `qubes-desktop-linux-manager`, `qubes-desktop-linux-menu`, `qubes-manager`: 23 fixes and 23 tests | `5a97f47ce7c1` |
| [Windows Tools and PV drivers](../../proofs/qubes-defensive-windows-qwt-pvdrivers-20261230) | 2 | 20 | `qubes-core-agent-windows`, `qubes-gui-agent-windows`, `qubes-windows-utils`, `qvm-create-windows-qube`, `xeniface`, `xennet`, plus test harnesses | `ba20c57e0406` |
| [GPG signing, builders, Salt and installer](../../proofs/qubes-defensive-gpg-sign-builder-salt-installer-20261230) | 3 | 43 | 11 repositories: 27 fixes and 16 tests | `c427753af056` |
| [Mirage, Whonix, video, vchan and stubdomain](../../proofs/qubes-defensive-mirage-whonix-qvc-vchan-stubdom-20261230) | 4 | 39 | 11 repositories: 33 fixes and 6 tests, plus test harnesses | `2c4eb591c43b` |

The count of 32 repositories counts the two PV driver submodules, `xeniface` and `xennet`, each on its own. None of the patches carries a `Signed-off-by`, so a person has to review them first. Two findings have no patch, and each is explained under [Bugs without a patch](#bugs-without-a-patch).

## Track 1: GUI daemon, desktop tools, menu and manager

We read the GUI daemon, the shared GUI protocol, the KDE, i3 and awesome desktop packages, the common desktop code, the application menu, the desktop manager tray tools and `qubes-manager`. The audit was a source read. The patch tests are C and Python programs, and one of them runs the GUI daemon code on a real X server. In every row the code that misbehaves runs in dom0 or the GUI domain. It reacts to state that dom0 or the window manager controls, so none of these lets an untrusted qube break out of its qube.

| Where | What goes wrong | Who notices | Patch group |
|---|---|---|---|
| `qubes-gui-daemon`, `xside.c` | Reading a window property can loop forever when the property grows between two reads, and 8 bit data comes back as an array of `long`. After a failed read of `_NET_WM_STATE` the daemon tells the qube that every window flag is cleared. | A window manager that changes `_NET_WM_STATE` | 01 |
| `qubes-gui-daemon`, `icon-receiver` | A late `DestroyNotify` of a window removes the map entry of a newer window that reuses the same remote ID. | A qube that reuses window IDs quickly | 02 |
| `qubes-desktop-linux-manager`, devices tray | "Detach and attach to new disposable qube" detaches from the disposable template and not from the qubes that hold the device, so a qube keeps the microphone. Other detach paths loop over a set that the detach event changes. | Users of devices that several qubes can hold | 04 |
| `qubes-desktop-linux-manager`, devices tray | One queue for all device classes loses the attachments of the second class. The `internal` feature handler has an inverted test. Removing a device raises `AttributeError` when no `dom0:mic` device exists. | Devices tray users | 05 to 07 |
| `qubes-desktop-linux-manager`, domains tray and Qubes Update | The "your qubes have been paused" notification never shows while any qube is halted. Canceling an update before it starts marks only the first qube as canceled. | Domains tray and Qubes Update users | 08, 09 |
| `qubes-desktop-linux-manager`, clipboard tray and global config | A copy of 0 bytes shows the size of an older file, and rebuilding the menu empties the status row. `qmemman.conf` is corrupted when `vm-min-mem` or `dom0-mem-boost` is missing. | Clipboard tray and global config users | 10, 11 |
| `qubes-desktop-linux-menu` | Running qubes are not sorted by name, a tall menu window is resized to its height as its width, the recent apps list drops the wrong entry, and removing a qube stops at the first entry without a parent. | App menu users | 12 |
| `qubes-manager` | A character split between two reads of the install output stops the install dialog without an OK button. Removing a qube leaves its row in the template switcher. | Template manager users | 13 |

The groups are numbered as in the bundle, and group 03 does not exist because that finding has no patch. Each group applies alone to the base commit. The bundle applies without a conflict on top of the open pull requests of the same repositories. They are numbers 198, 199, 200, 201, 208 and 209 of the GUI daemon, 365, 366 and 368 of the desktop manager, and 484 of `qubes-manager`.

The tests ran on a build host. The C harness builds with the address and undefined behavior sanitizers and `-Werror`. It runs on a real X server through `xvfb-run`, with a stand-in for `libvchan`. After all patches, the full test directory of `qubes-desktop-linux-manager` passes (469 passed, 1 skipped). The three failing tests in `test_appmenu.py` of `qubes-desktop-linux-menu` fail the same way on the base commit, because the GtkLayerShell typelib is missing on the build host. None of the GUI behavior was looked at on a real screen.

Left unpatched on purpose:

- **i3 colors.** The settings package ships `client.background <label> <color>` lines, and the parser in the i3 patch takes one color. Fixing it changes the config grammar, so the maintainers should choose the direction. See [Bugs without a patch](#bugs-without-a-patch).
- **Clipboard source on clear.** The clear action writes `dom0` as the source and the clipboard daemon writes an empty name. The lines sit in code that `qubes-desktop-linux-manager#365` changes, so a patch would conflict.
- **Downgradable templates in `qubes-manager`.** The list is always empty. A correct list needs a version comparison, which is a design change.

Six of the ten repositories have no patch. The [table of repositories read without a patch](#repositories-read-without-a-patch) lists them with their commits.

## Track 2: Windows Tools, PV drivers and the Windows qube creator

This track read the Windows agents, the Windows utility library, the installer, the PV driver tree and `qvm-create-windows-qube`. Qubes Windows Tools are optional, so none of this touches a default Qubes OS install. The patch tests compile the real functions from the sources on Linux against a small model of Windows. No driver or agent was built with the WDK, and none ran on Windows.

| Where | What goes wrong | Patch files |
|---|---|---|
| `qubes-core-agent-windows`, `file-receiver` | The 16 byte status of every transfer holds 4 bytes of stack memory. A transfer that stops before its end marker is reported as done. A file named `NUL`, `CON.txt` or `sub\AUX` is not created, because Windows opens a device. | 01a to 03a |
| `xeniface`, `xencontrol` | A grant or map request writes its result into a stack frame that has returned, and closing the handle leaves the request pending. | 05a |
| `xennet` | A packet with no hash gets an undefined hash type. | 06a |
| `qubes-windows-utils`, pipe server and helpers | A client can be freed between its lookup and its reference count. Disconnecting kills the reader and writer threads. A failing `CreateNamedPipe()` makes the server retry for ever. A read error in the middle of a copy gives a truncated file and a success. `GetArgument()` reads past the end of the command line. | 07a to 11a |
| `qubes-core-agent-windows`, `qrexec-agent` and `autologon` | A service config file with only white space crashes the agent, and a file of 0 bytes gives a success with no command. Only the first `Autostart` entry starts. The autologon step asks session 0 for a user and fails. | 12a to 14a |
| `qubes-gui-agent-windows` | The watchdog starts the agent as SYSTEM with an unquoted path, leaks its tokens, and counts any process whose name starts with `gui-agent.exe` as the agent. Window titles go out with stack memory after the name. `HandleMotion()` reads the window list without its lock. | 15a to 19a |
| `qvm-create-windows-qube`, `mido.sh` | Most curl errors are reported as crashes or signals. A failed download deletes the finished ISO and keeps the bad partial file. | 20a, 21a |

There is no patch 04a. An earlier revision had one for a device list that `XcOpen()` leaks. Upstream fixed that leak on its master branch in commit `e2ae4b01` on 11 December 2026, so we dropped the patch and kept the numbers of the others. Patch 05a applies on that commit. The Qubes repository pins an older `xeniface`, so the leak fix reaches Qubes with a bump of that pin.

`verify.sh` of the bundle runs 61 cases. 41 fail on the base commits and pass with the patches, and the other 20 are controls that pass both ways. After the harnesses, 10 of the changed C files compile with the MinGW-w64 headers, and the patched files show no diagnostic that the base files lack. The `xennet` file needs the WDK headers and can't be checked this way.

Some items are left unpatched on purpose. One is the ignored status of `CreateIpForwardEntry()`, because a live Windows run has to settle whether it is deliberate. Another is a screen size overflow that pull request 15 of the GUI agent already removes. A third is shell quoting in the qube creator, because the default user name and ISO names contain no spaces. The bundle page lists the reasons for the rest.

### The leak in file-receiver

The attacker is any qube that may send files to the Windows qube with `qubes.Filecopy`. It receives a 16 byte status after every transfer, whether the transfer worked or not. Bytes 4 to 7 of the status are padding that `file-receiver.exe` never writes, so they hold whatever was on its stack. The helper exits right after sending the status. The Linux receiver in `qubes-linux-utils` writes `hdr._pad = 0` for the same field.

The harness fills the stack below the caller with a pattern. The unpatched function sends the pattern and the patched one sends zeros. The audit notes report that the shipped `file-receiver.exe` of Qubes Windows Tools 4.2.2 and 4.3.0 leaves the same field unwritten, and the bundle page did not repeat that check. We do not know what the 4 bytes hold on a Windows qube, so we keep it as `sec:low` in our tracker. We would not file it as a security issue until someone shows what the bytes contain.

## Track 3: installer, Salt, Ansible, builders and signing

This track read the installer and its add-on, the four Salt repositories, the Ansible collection, the RPM, Arch Linux and v2 GitHub builders, the split-GPG signer and the Whonix and Kicksecure add-ons. Each fix is its own commit and each test is its own commit. The tests are plain scripts or unit tests in each repository's own `tests/` directory. They ran with fakes or on localhost. Nothing ran on a running Qubes OS system, no template was built, and the installer patch was not applied to the upstream Anaconda tarball.

| Where | What goes wrong | Who notices |
|---|---|---|
| `qubes-app-linux-gpg-sign` | The signer upper-cases a lowercase fingerprint, so a qrexec deny or ask rule for the upper-case form does not match the lowercase spelling of the same key. | Anyone who denies one key and allows the others with a wildcard rule |
| `qubes-builder-rpm` | `/.qubes-relabeled` is created with mode 0022 because of `umask 0755`. `yumGroupInstall` installs without `group`, and `verifyPackages` rejects every signed package on RPM 4.14 and later. | Fedora template builders |
| `qubes-builder-archlinux` | The bootstrap tarball is checked against the builder's default GnuPG keyring, and `die()` calls an undefined `error`. | Arch Linux template builders |
| `qubes-builderv2-github` | A signed Upload-component command for several distributions is refused, words after `all` are accepted, and an inherited `PYTHONPATH` removes the builder directory. `cleanup-updates-status` closes an older issue as superseded even if the newer build failed. `BuildLog` leaves an empty log file, and the webhook secrets are compared with `!=`. | Release managers and build servers |
| `qubes-core-admin-addon-whonix` | Adding a Whonix-Workstation disposable template raises `KeyError` when its template's default disposable is not a Whonix one. `whonix-default-gw` and `whonix-default-dispvm` ignore an AppVM, because the feature comes from its template. | Whonix users with custom gateways or disposable templates |
| `qubes-anaconda-addon` and `qubes-anaconda` | A root file system on a whole USB disk is not detected, USB keyboard names are not escaped, the spoke resets the preload choice and writing the kickstart section can raise `TypeError`. An LTS kernel whose version starts the version of `kernel-latest` pulls in `kernel-latest`. | People who install from a USB disk, and installer image builds |
| `qubes-mgmt-salt-dom0-update` | `pkg.latest_version` passes `available` to dnf5 and crashes with `TypeError` on failure. The module loads for any virtual subtype that is a substring of `xen dom0`. The DSA-6607 mitigation of `update.qubes-vm` is skipped on Ubuntu templates. | dom0 Salt users and Ubuntu templates |
| `qubes-mgmt-salt-base` and `qubes-mgmt-salt-base-topd` | `Status` returns the stdout as stderr, and `update()` fails on Python 3.10 and later. `top.disable` raises `ValueError` when two file roots hold a disabled top file with the same path. | Salt users |
| `qubes-ansible-collections` | A path with a single quote breaks `bind-dirs.conf` and runs shell code at boot, a relative path creates `/rw/bind-dirsetc/...`, and a string `rc_local_lines` is cut at every comma. | Users of the `bind_dirs` and `qsvc` playbooks |

The only item with a security angle is the first one. A qube that may use the signing service for any key except one denied key can sign with the denied key by writing the fingerprint in lowercase. The package is optional and not installed by default, and a policy that allows only named keys is not affected. This is a hardening fix.

Left unpatched on purpose:

- **The broken symlink part of `top.disable`.** Open pull request 18 of the Salt top-file repository already switches the check to `lexists`, so only the `ValueError` is fixed here. Both apply together.
- **Whonix handlers.** Open pull requests 32 and 33 of `qubes-core-admin-addon-whonix` rework the same handlers. The patches apply on top of both. `qubes-core-admin-addon-kicksecure` has no patch, because its open draft pull request 4 changes the same handler.
- **dnf5 output parsing.** The `_yum_pkginfo` line parser and the color suffix in `_sanitize_output` depend on how dnf5 prints its progress lines. That could not be checked against a real dom0.
- **Old builder v1 script.** The same mistakes in `prepare-chroot-base` of `qubes-builder-archlinux` are not touched, because that builder is not supported any more.

## Track 4: Mirage and Whonix firewalls, video, vchan, stubdomain and small apps

This track read the Mirage firewall, the Whonix firewall, the video companion, the image converter, the YubiKey and Thunderbird apps, both vchan libraries, the Linux stubdomain, libvirt and the admin client. Where a repository has its own test suite, the new tests are separate commits. The other repositories have no test suite, so the bundle has programs that run the real code with stand-ins for Xen, XenStore, QubesDB, PulseAudio, qrexec and libvirt. The OCaml fix was built against small stand-ins for the modules it uses, and the whole firewall was not built.

| Where | What goes wrong | Fix |
|---|---|---|
| `qubes-mirage-firewall`, `my_dns` | The resolver for `dsthost=` rules matches a response to its query by the 16-bit DNS id alone, so the random source port protects nothing, and a cancelled query keeps its port. | Key pending queries by port and id, and release the port when the query ends |
| `whonix-firewall` | The workstation firewall fails to load for an empty Qubes DNS entry and accepts UDP port 53 to any address when only one DNS server exists. `EXTERNAL_UDP_OPEN_PORTS` and `EXTERNAL_OPEN_ALL` also open the internal interfaces of the gateway. `firewall-restarter` can miss the first `/run/sdwdate/first_success`. | Add DNS rules only for a non-empty address, match the external interface, and check once `inotifywait` reports its watches |
| `qubes-video-companion` | Persistent webcams with auto-attach fail with `AttributeError`. `on_device_get_webcam` returns devices for a prefix such as `d`. The receiver fails when the 6-byte header arrives in two reads. `webcam-formats` crashes on Stepwise intervals. | Six small fixes, one for each defect |
| `qubes-app-linux-img-converter` | `qvm-set-wallpaper` gives GNOME a wrong file for paths with a space, `#` or `%`. The Nautilus extension stops at the first selected file that is gone. | Build the URI with `Path.as_uri()`, and skip only the missing file |
| `qubes-app-yubikey` and `qubes-app-thunderbird` | The documented hash command makes a hash that `yk-auth` never accepts, and a corrupted `nk-hotp-secret` becomes a short HMAC key. "Open in DispVM" fails on a message with several attachments. | Document the form `yk-auth` uses, exit when `base32 -d` fails, start `qvm-open-in-dvm` once for each file |
| `qubes-core-vchan-socket` and `qubes-core-vchan-xen` | A write-only connection breaks after about 64 KiB of wake-ups. `libvchan_close()` leaks descriptors and may destroy an uninitialized mutex. `libvchan_recv()` and `libvchan_send()` block for ever above the ring size. `libvchan_client_init_async_finish()` loses the `@releaseDomain` event of a dead peer and waits. | Treat a full pipe as signalled, start descriptors at -1, move data in parts, and check that the peer is alive |
| `qubes-vmm-xen-stubdom-linux` | `qubes.SetAudioVM` stops under `set -e` when `module-vchan-sink` is not loaded. Only `hda-duplex` gets `audiodev=qemupa`. `vchan-socket-proxy` waits for ever at socket EOF and passes data of the old session to the new peer. The 2048x1080 VBE modes are numbered like 1280x1080. | Ignore the failed unload, add the backend for six more devices, fix the wait and the buffer, use free mode numbers |
| `qubes-core-libvirt` | `VIR_DOMAIN_EVENT_STOPPED_REBOOT` sits before the others in patch 0020, so virsh reports it as unknown. | Add it after `RECREATED` and give virsh its name |
| `qubes-core-admin-client` | `qvm-template repolist` fails with `--enablerepo` or `--disablerepo`. `start_expert()` leaves the temporary `--cdrom` assignment when the qube fails to start. `qvm-notes` edits the wrong files for a path with a space. `qvm-template-postprocess` fails for an empty `qubes` group. Restore in a disposable raises `IndexError`. A core2 backup never gets `no-strict-reset`. | Seven small fixes |

The base had one test file that pinned an old call. The `qvm-start` test now expects an unassign call where it expected a detach call, and that is the point of the fix.

Left unpatched on purpose:

- **Mirage client teardown.** The client teardown and VIF re-add in `dispatcher.ml` are rewritten by `mirage/qubes-mirage-firewall#232`, so a fix would only conflict with it. This is the second bug with no patch.
- **Whonix timesync mode.** Moving the `timesync-fail-closed` return above the `EXT_IF` loop changes which ports open in that mode, and the maintainers should decide that.
- **Video companion sender.** The sender script `webcam.py` overlaps pull requests 52 and 53 of the video companion.
- **Small items.** A `#` at the start of `login-pass` still counts as a comment. The Nautilus extension still accepts files without an extension. `libvchan_wait()` has no `strdup()` check.

Three repositories were retired or clean. `qubes-app-linux-tor` is unmaintained since April 2020 and not shipped in Qubes OS 4.3.2. `qubes-vmm-xen-stubdom-legacy` is the old Xen 4.13 Mini-OS stubdomain that `qubes-vmm-xen-stubdom-linux` replaced. `qubes-lvm2` has nothing new in its packaging files.

The libvirt fix changes the patch file for version 12.8.0 and adds the `Reboot` string to virsh. The vchan-socket library does not build with the gcc of the build host because one `write()` in `init.c` ignores its result. The base has the same problem, so the checks build with `-Wno-error=unused-result` and leave the file alone.

## Bugs without a patch

| Bug | Why there is no patch |
|---|---|
| `qubes-desktop-linux-i3` color grammar | The i3 patch takes one color for `client.background`, and `qubes-desktop-linux-i3-settings-qubes` ships `client.background <label> <color>`. A fix changes the grammar, so the maintainers have to choose the direction. Checking it also needs an i3 build with the Qubes patch, which the build host lacks. |
| `qubes-mirage-firewall` client teardown | `mirage/qubes-mirage-firewall#232` rewrites the same code in `dispatcher.ml`. |

## What this changes for readers

No fixed package exists for any of these bugs, and we have not submitted them upstream. Nothing here asks you to change a default install. The Windows items matter only if you run Qubes Windows Tools. If you use them and send files to a Windows qube, the sending qube today sees 4 bytes of that qube's stack memory after each transfer.

If you run the Whonix gateway firewall with `EXTERNAL_UDP_OPEN_PORTS` or `EXTERNAL_OPEN_ALL` set, those ports are also open on the internal interfaces today. If you deny a single key in the split-GPG signer and allow the others with a wildcard rule, switch to a policy that allows only named keys. That policy is not affected.

## Repositories read without a patch

| Repository | Track | Commit read | Result |
|---|---|---|---|
| `qubes-gui-common` | Track 1 | `f8237f662f1b` | Protocol header and tray definitions. Every size and buffer rule checked out, and nothing new turned up. |
| `qubes-desktop-linux-kde` | Track 1 | `1d5bd00adbcf` | Colour palette script, panel and systray code. Nothing new beyond what earlier waves cover. |
| `qubes-desktop-linux-i3` | Track 1 | `40bb085eec2b` | One grammar mismatch with the settings package, see [Bugs without a patch](#bugs-without-a-patch). |
| `qubes-desktop-linux-i3-settings-qubes` | Track 1 | `7eb0a20abfa8` | Read together with `qubes-desktop-linux-i3`, same open question. |
| `qubes-desktop-linux-awesome` | Track 1 | `27ed9f58e0f5` | `qubes.lua.in` and the seven patches. Nothing new. |
| `qubes-desktop-linux-common` | Track 1 | `992d022cd39b` | Application menu receiver and the qrexec wrappers use strict allow-list patterns for names, so no injection path was found. |
| `qubes-installer-qubes-os-windows-tools` | Track 2 | `90dcb223b225` | Its autologon step is fixed on the `autologon.exe` side, in the core agent. The installer file itself needs no change. |
| `qubes-vmm-xen-windows-pvdrivers` | Track 2 | `b3a10ee8e659` | The umbrella repository. The two patched drivers, `xeniface` and `xennet`, are submodules. `xenbus`, `xenvbd` and `xenvif` gave no new bug in this wave. |
| `qubes-mgmt-salt-base-config` | Track 3 | `24f610884248` | The one defect it has was already covered by an earlier wave. |
| `qubes-core-admin-addon-kicksecure` | Track 3 | `a889f1999fff` | An open draft pull request (number 4) already changes the same handler. |
| `qubes-app-linux-tor` | Track 4 | `c1a9dc8ba9bf` | Retired since April 2020 and not shipped in Qubes OS 4.3.2. Its README says to use Whonix. Nothing new in 25 files. |
| `qubes-vmm-xen-stubdom-legacy` | Track 4 | `63ae2dadc418` | The old Xen 4.13 Mini-OS stubdomain. `qubes-vmm-xen-stubdom-linux` replaced it in Qubes OS 4.3.2. Nothing new in 51 files. |
| `qubes-lvm2` | Track 4 | `71e3c838dfdd` | The 10 packaging files are clean once earlier findings are set aside. |

## Patch bundles, base commits and trees

Every bundle has a `trees.json` with the full 40-character commit and tree hashes. The tables show their first 12 characters. The base commit is the upstream HEAD of 30 December 2026, except for `xeniface`, whose base is upstream `origin/master` at the commit that already holds the device list fix.

### Bundle 1: GUI daemon, desktop manager and menu

Commit `5a97f47ce7c1`, 46 patch files. Each group is its own series on the base commit.

| Group | Repository | Base commit | Tree after the group | Fixes + tests |
|---|---|---|---|---|
| 01 | `qubes-gui-daemon` | `04fa479dd3b6` | `91b30ee49914` | 2 + 2 |
| 02 | `qubes-gui-daemon` | `04fa479dd3b6` | `6531b9dd0c03` | 1 + 1 |
| 04 | `qubes-desktop-linux-manager` | `29328b587ebc` | `9b4051128d9a` | 2 + 2 |
| 05 | `qubes-desktop-linux-manager` | `29328b587ebc` | `92df613103fd` | 1 + 1 |
| 06 | `qubes-desktop-linux-manager` | `29328b587ebc` | `3df4325d7314` | 1 + 1 |
| 07 | `qubes-desktop-linux-manager` | `29328b587ebc` | `1dc4de061d71` | 1 + 1 |
| 08 | `qubes-desktop-linux-manager` | `29328b587ebc` | `87e6dc35a1e4` | 2 + 2 |
| 09 | `qubes-desktop-linux-manager` | `29328b587ebc` | `2501c2153854` | 1 + 1 |
| 10 | `qubes-desktop-linux-manager` | `29328b587ebc` | `c60430113e33` | 2 + 2 |
| 11 | `qubes-desktop-linux-manager` | `29328b587ebc` | `f6320fd1508b` | 4 + 4 |
| 12 | `qubes-desktop-linux-menu` | `2b378998d238` | `6bb684849aa0` | 4 + 4 |
| 13 | `qubes-manager` | `a12e503d527d` | `58c1eb1bce1a` | 2 + 2 |

### Bundle 2: Windows Tools and PV drivers

Commit `ba20c57e0406`, 20 patch files. The patches of one repository apply in order.

| Repository | Base commit | Tree after the last patch | Patch files |
|---|---|---|---|
| `qubes-core-agent-windows` | `02d51a15f681` | `ef3f63db4717` | 6 |
| `xeniface (submodule of qubes-vmm-xen-windows-pvdrivers)` | `e2ae4b01e407` | `35267adf135d` | 1 |
| `xennet (submodule of qubes-vmm-xen-windows-pvdrivers)` | `cea857289225` | `edd5d8c833a5` | 1 |
| `qubes-windows-utils` | `4bc6bebc827e` | `b1e94ebf3d38` | 5 |
| `qubes-gui-agent-windows` | `e32cf3a072f7` | `ebb942b91a73` | 5 |
| `qvm-create-windows-qube` | `03920d6662f4` | `80c00a9fe23b` | 2 |

### Bundle 3: GPG signing, builders, Salt and installer

Commit `c427753af056`, 43 patch files.

| Repository | Base commit | Final tree | Patch files |
|---|---|---|---|
| `qubes-app-linux-gpg-sign` | `22cf7879463b` | `e8e755d5ae55` | 2 |
| `qubes-builder-rpm` | `5f6a2e6cce56` | `aff471f5eb1f` | 4 |
| `qubes-builder-archlinux` | `15378956eba9` | `133e5f7f8bd6` | 3 |
| `qubes-builderv2-github` | `6a1359f737ee` | `c2b4c774be87` | 9 |
| `qubes-core-admin-addon-whonix` | `cc2b3689c8e0` | `7445e96d790e` | 4 |
| `qubes-anaconda-addon` | `60965dbc265f` | `f821d2bc02a4` | 5 |
| `qubes-anaconda` | `388f85b243a9` | `a463bb63bb00` | 2 |
| `qubes-mgmt-salt-dom0-update` | `320420b88ee3` | `a4cf5470b96e` | 5 |
| `qubes-mgmt-salt-base` | `1e7a34012603` | `692f31aadced` | 3 |
| `qubes-mgmt-salt-base-topd` | `2faac0e0b4a0` | `7b41363ea866` | 2 |
| `qubes-ansible-collections` | `71aa2456e238` | `6778827e91a0` | 4 |

### Bundle 4: Mirage, Whonix, video, vchan and stubdomain

Commit `2c4eb591c43b`, 39 patch files.

| Repository | Base commit | Final tree | Patch files |
|---|---|---|---|
| `qubes-mirage-firewall` | `6188bf46460b` | `f99fb2108886` | 1 |
| `whonix-firewall` | `919cbd6973ba` | `841a3f366a0a` | 4 |
| `qubes-video-companion` | `7ac36a3ba6eb` | `fbd878d22b7a` | 6 |
| `qubes-app-linux-img-converter` | `75af5cf5c373` | `cfd23a65b248` | 2 |
| `qubes-app-yubikey` | `d823c88352a2` | `30eefb22940a` | 2 |
| `qubes-app-thunderbird` | `20cd3542d28a` | `4c0a356d3f6d` | 1 |
| `qubes-core-vchan-socket` | `e1da6dacf190` | `cb5c368ab9c4` | 4 |
| `qubes-core-vchan-xen` | `866285adb878` | `412a64bba36b` | 1 |
| `qubes-vmm-xen-stubdom-linux` | `33cfacfd50a1` | `e0e04f114545` | 5 |
| `qubes-core-libvirt` | `7f449469129c` | `1548183499e1` | 1 |
| `qubes-core-admin-client` | `e25f8150ed96` | `9486854f5785` | 12 |

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Track 1 discovery, GUI daemon and desktop tools, 35 model turns | Gemini 4 Neon |
| Track 2 discovery, Windows Tools, 60 model turns | Gemini 4 Carbon |
| Track 3 discovery, installer, Salt and builders, 45 model turns | Gemini 4 Neon |
| Track 4 discovery, firewalls, vchan and apps, 58 model turns | Gemini 4 Carbon |
| Patches, tests, harnesses, commit messages and bundle pages | Claude Sonnet 5.5 |
| Cross-family review of bundles 1 and 2 | Gemini 4 Neon |
| Cross-family review of bundles 3 and 4 | Gemini 4 Carbon |
| This page and the root README update | Claude Sonnet 5.5 |
| Cross-family review of this page and the root README update | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found items and reviewed bundles, Sonnet 5.5 wrote patches and text, and Carbon reviewed this page and README, with no hand check.
