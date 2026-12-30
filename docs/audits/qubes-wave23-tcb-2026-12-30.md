# Audit update 30 December 2026: Wave 23, the Rust GUI library, infrastructure, kernel modules, split-SSH and Windows cross builds

On 30 December 2026 we read the newest upstream code of 44 more Qubes OS repositories. Four parallel tracks split the work. They covered the Rust GUI library and small desktop repositories, the infrastructure and dnf repositories, and the firmware, kernel and TPM code. The last track read split-SSH, OpenSSH, the Python USB and HID libraries and the Windows cross build tools. We found no new QSB break in shipped Qubes OS 4.3.2. Discovery listed 62 defensive bugs, and 48 of them now have a patch, in whole or in part.

The discovery models flagged three items as possible QSB breaks. One is the split-SSH opcode filter that we posted on 12 December. The other two are grant revocation bugs in the legacy Xen Windows driver forks, which earlier rounds from 28 to 30 December already covered. We excluded all three instead of reporting them twice. The discovery models rated none of the other 59 items as a QSB break.

Four checks back the "no new break" result. The three kernel modules that these patches touch are not loaded in a live Qubes OS 4.3.2 dom0. They are the dummy power supply, the dummy backlight and the `v4l2loopback` modules. The PGP key certifications in `qubes-secpack` verify against the Qubes Master Signing Key. Every candidate was compared with the current upstream history and with the Qubes security bulletins up to QSB-132. Each patch bundle was reviewed by a model from another family than the one that wrote it.

121 patch files in four proof bundles cover 26 repositories. The tests are unit, sanitizer and helper harnesses that ran on a build host. No patch ran on a Qubes OS system, in a Windows qube, on Xen or with real hardware, and we opened no upstream pull request or ticket. The [model list](#models-used) names every model.

Two status repositories have no commits at their `HEAD`, so there was nothing to read. They are `build-commands-status` and `updates-status-devel`. The kernel patches reach three more repositories, which the kernel package pulls in as submodules. They are the repositories of the three modules above, `qubes-dummy-psu` and `qubes-dummy-backlight` among them. That is why the bundles cover 26 repositories while the audit read 44.

| Track | Area | Repositories | Discovery model turns | Findings | With a patch | In shipped Qubes OS 4.3.2 |
|---|---|---:|---:|---:|---:|---|
| 1 | Rust GUI library, panic report page, GitLab report tool, `gbulb`, and six small packaging repositories | 10 | 27 | 11 | 11 | Mostly no. The Rust library is not shipped |
| 2 | Release and lab infrastructure, mirrors, hardware test setup, meta packages, dnf stack, Salt overrides, `qubes-secpack` | 11 | 24 | 15 | 14 | Mostly build, test and lab code. The dnf backports are not built in R4.3 |
| 3 | Firmware updates, kernel config and modules, Xen guest tools, TPM scripts, SeaBIOS and installer helpers | 11 | 42 | 14 | 13 | Yes, in dom0 and in qube tools. The three kernel modules are not loaded in dom0 |
| 4 | Split-SSH, OpenSSH, USB and HID Python libraries, Windows cross build tools, two Xen Windows driver forks | 12 | 40 | 22 | 10 | Optional components, legacy builders and forks that current Windows Tools do not build from |

All 62 findings are defensive bugs. None is a Qubes security bulletin and none is a security advisory in our tracker.

## Defensive patches for these findings

Each patch fixes one defect. Where a repository has a test suite, its new tests are separate commits. The other repositories have harnesses that run the real code with stand-ins for Xen, the kernel, qrexec, Salt, GitLab and similar services. The harness for each repository fails on the base commit and passes with the fixes. Every bundle names the model from another family that reviewed it and says what its tests did not cover.

| Proof bundle | Track | Patch files | What it covers | Published in commit |
|---|---:|---:|---|---|
| [Rust GUI, panic report, GitLab report and gbulb](../../proofs/qubes-defensive-gui-rust-panic-g2g-gbulb-20261230) | 1 | 25 | `qubes-gui-rust`, `panic_report`, `qubes-g2g-report`, `qubes-linux-gbulb`: 20 fixes and 5 tests | `413997db3986` |
| [Infrastructure, mirrors, hardware setup, meta packages and secpack](../../proofs/qubes-defensive-infra-mirrors-hwsetup-meta-secpack-20261230) | 2 | 46 | 7 repositories: 45 fixes and 1 test | `4b173d2f94ab` |
| [Firmware, kernel modules, Xen guest and TPM](../../proofs/qubes-defensive-fwupd-kernel-psu-tpm-xenguest-20261230) | 3 | 23 | 7 repositories, among them the three kernel submodule repositories: 23 fixes | `1f16d9c5e3fe` |
| [Split-SSH, OpenSSH, HID and Windows cross builds](../../proofs/qubes-defensive-splitssh-openssh-hid-qwtcross-20261230) | 4 | 27 | 8 repositories: 27 fixes | `a951c1d72929` |

None of the patches carries a `Signed-off-by`, so a person has to review them first. The 14 findings without a patch are explained under [Bugs without a patch](#bugs-without-a-patch).

## Track 1: Rust GUI library and small desktop repositories

We read all six crates of `qubes-gui-rust`, a Rust GUI protocol library that no shipped Qubes OS 4.3.2 component uses, and checked it against the C protocol header and the vchan library. We also read the QR panic report page, the GitLab report tool, the `gbulb` packaging and six small packaging repositories. The Rust tests use a stand-in for the vchan library. The page and the report tool run under Node and Python with stand-ins for the browser and GitLab.

| Where | What goes wrong | Fix |
|---|---|---|
| `qubes-gui-rust`, connection | A peer that sends the header of an unknown message and stops makes the reader spin at full speed. The daemon side skips version negotiation, ends at version 0.7 and can block when it answers. | Return to the caller after the discard, fail on an unknown type, start in the negotiation state |
| `qubes-gui-rust`, protocol | `Event::parse()` panics on `MSG_UNMAP`. `ShmCmd` goes out with the wrong message type, and the length check of `MSG_MFNDUMP` is wrong at both ends. | Ignore the unmap, send the right type, check the length like `MSG_WINDOW_DUMP` |
| `qubes-gui-rust`, vchan | Buffers above the ring size fail, a peer can move the ring indexes after the reader checked them, and the write queue has no limit. | Loop over `libvchan_write()`, make connections non-blocking, fail at 4 MiB queued |
| `panic_report` | A log of more than about 125 KiB makes the page overflow its stack. UTF-8 comes out as garbage, and a crafted link can inflate to more than 100 MB. | Inflate in chunks, decode with `TextDecoder`, stop at 4 MiB with an error in the page |
| `panic_report` | Input such as `0x10` or `-5` is decoded as a number, and the last digit group tests a field that does not exist. | Accept only decimal digits and show an error |
| `qubes-g2g-report` | The HTML report prints job names and links as GitLab sends them, a job path can link to another host, and the `--gitlab` token goes to `gitlab.com` whatever URL is given. | Turn on autoescape, require https, send both queries through one function that uses the given URL and token |
| `qubes-linux-gbulb` | `series-debian.conf` lists two patches that do not exist, and `debian-quilt` skips a missing patch without a word. | Remove the entries and exit with an error that names the patch |

Discovery tagged two of the Rust items `sec:low`. A guest GUI agent could hang a daemon built on this library with one 12-byte header, or hold its memory through the unbounded write queue. The library is not in Qubes OS 4.3.2, so neither is a QSB break, and we keep both in the tracker.

Left unpatched on purpose:

- **`Vchan::wait()` and `Vchan::fd()`.** They still ignore the error return of libvchan. Fixing them changes public signatures and the test mock, and a failed wait already shows up as a closed connection.
- **Failed `reconnect()`.** The stream has no vchan afterwards and later calls can panic. The documentation of `Connection::reconnect()` already says so.
- **`debian-quilt` in builder v2.** The gbulb build calls the copy in `qubes-builderv2`, which still skips a missing patch. Only the copy in this repository is fixed.

## Track 2: Infrastructure, mirrors, hardware setup and the dnf stack

This track read the build infrastructure Salt formula, the mirror tools, the hardware test setup for PiKVM boards, the meta packages, the Salt overrides, the dnf stack and `qubes-secpack`. In `qubes-secpack` all 705 files were read and the signatures are clean, so only two small defects turned up in its tools and its key README. The harnesses stand in for Salt, the rpm database, GPIO pins and PiKVM. The libdnf code was compiled and run on its own, not as part of the whole library.

| Where | What goes wrong | Fix |
|---|---|---|
| `qubes-infrastructure` | Two formulas pin the GitHub RSA host key that GitHub revoked in March 2023. Without a branch in the pillar, builder v2 fetches a `master` branch that does not exist. | Pin the current key and default to `main` |
| `qubes-infrastructure` | The webhook has no secret, `rc.local` copies a unit file from `/home/user` into `/etc/systemd/system` as root, and `~/.ssh/config` is rewritten on every highstate and is world-executable. | Write the secret from the pillar when set, copy from a root-owned file, keep the settings in a mode 0600 file |
| `qubes-infrastructure-mirrors` | `mkmetalink` writes invalid XML for a mirror URL with `&`. The checker crashes on a redirect or a partial mirror and has no size or time limit. | Escape the values, catch the errors, stop at 10 MB and 30 s |
| `tests-hw-setup` | The test bed renders any `.jinja` file and puts any key line into the kickstart. `customboot-build` copies symlink targets from the PiKVM host into the boot disk. `connect-serial-console` runs the device name in a shell. | Confine the path, pass on only SSH public keys, refuse symlinks, run `picocom` with an argument list |
| `tests-hw-setup` | Rescue-mode SSH injection swaps the `cryptsetup` arguments and misspells a mount point. `gadget-control` has no `import json`, and `power-press` ignores `pulse_time`. | Fix each command and value |
| `qubes-meta-packages` | `%postun` retries `rpm -e` for 15 minutes when a key is not in the database. The VM packages never import their repository keys, and an Arch post-upgrade step fails on an existing file. | Remove the key only while present, import keys in `%posttrans`, leave an existing file alone |
| `qubes-mgmt-salt-base-overrides` | `localemod.py` fails on Python 3, and `qubessaltpatches` has a wrong `sys.modules` key and uses `collections.Mapping`. | Fix each in a way that still works on Python 2 |
| `qubes-libdnf` | Patch 0006 leaks the rpmdb path and keeps a stale error when the fallback works. Patch 0007 reads `ID` with the error of a missing `VERSION_ID` still set, so GLib logs two critical warnings. | Clear both before the fallback, keep that error apart |
| `qubes-secpack` | `multisigntx-combine` uses the Python 2 `print` statement, `proof_of_freshness.py` has no timeouts, and `keys/README.md` has an unclosed parenthesis. | Port the script, add a 30 s timeout, correct the README |

Left unpatched on purpose:

- **Builder v1 policy.** The `@anyvm` rule for two builder calls is the policy from the builder documentation, and both calls need a one-time key. A tag rule could not be tested for builder v1 disposables.
- **Release key checks.** `repo_gpgcheck = 1` and `SigLevel = Required DatabaseRequired` depend on the mirror, and neither dnf nor pacman could run on the build host. A key rotation would then block updates.
- **CentOS target.** The `centos` target of the VM spec has no repo or key files, so the build fails loudly. A fix would install the Fedora repository.
- **Expired doc-signing key.** `keys/doc-signing/unman-qubes-doc-signing-keys.asc` expired on 30 June 2026. The maintainers sign this repository, so they should refresh or retire the key.
- **Legacy repositories.** `qubes-libdnf` and `qubes-mgmt-salt-base-overrides` have no builder v2 file, so the maintainers may prefer not to take patches for them.

## Track 3: Firmware, kernel modules, Xen guest tools and TPM scripts

This track read `qubes-fwupd`, the kernel packaging and its three bundled module repositories, the Xen guest tools, the TPM identity scripts and the boot and installer helpers. The checks stand in for the kernel, qrexec, sysfs and the TPM tools. The C modules build with `-Wall -Wextra -Werror` and the address and undefined behavior sanitizers, and no kernel was built. In each module row the code runs in a qube that loads the module, so none of these crosses a qube boundary.

| Where | What goes wrong | Fix |
|---|---|---|
| `qubes-fwupd` | The Debian package lacks the patch for a duplicate `.p7b` name in the `.jcat` file, so metadata refresh crashes on Debian and Whonix UpdateVMs. | Add the patch to the Debian series |
| `qubes-fwupd` | An UpdateVM can send unlimited data into dom0, the `.p7b` signature may carry extra text or a second PEM block, and `filecmp.cmp` compares only size and time stamp. The pty wrapper leaks a descriptor and hides read errors. | Limit each copy with `prlimit`, accept one PEM block, hash in chunks, close the descriptor |
| `qubes-dummy-psu` | `/dev/dummy_psu` is writable by everyone. A reader can call the property callback before the supply is stored, parallel ioctls write past the arrays, and strings from user space are not terminated. | Create it with mode 0600, store before registering, lock the ioctls, terminate and bound the strings |
| `qubes-dummy-psu`, client | `qubes-psu-client` runs the qube name through `/bin/sh`, crashes on JSON without `NAME` or `TYPE`, and leaks every parsed object. | Check the name, use `fork()` and `execv()`, check each value |
| `qubes-dummy-backlight` | `qubes.SetBrightness` reads 08 and 09 as bad octal numbers, sets 8 percent for 010, and cannot handle more than one backlight device. | Compute in base 10 and use each device maximum |
| `qubes-linux-kernel` | `config-qubes` disables `CONFIG_KEXEC` but leaves `kexec_file_load()` on. `mod-sign.sh` signs with sha256 where the kernel uses sha512 and ignores a failing `sign-file`. | Disable `CONFIG_KEXEC_FILE`, read the hash from `.config`, stop at the first error |
| `qubes-linux-kernel` | `xen-pciback-pm-suspend.patch` dereferences driver data before the check, and `kernel.spec.in` appends to `config-qubes` on every build. | Check first and append to a copy |
| `v4l2loopback` | The control ioctl tests `copy_from_user()` with `< 0`, so a bad pointer creates or queries a device. | Return `-EFAULT` |
| `qubes-vmm-xen-guest` | `grep -q [^0-]` in the `xen-version` script is a glob in dash, so files named `0` or `^` change the result. | Quote the pattern |
| `qubes-trousers-changer` | `tpm2_id` leaves a TPM session and a temporary file behind on error. An empty TPM ID turns `/var/lib/tpm` into a link to itself, and a failed identification leaves `/var/lib/tpm.migrating`. | Clean up in an `EXIT` trap, accept only 40 hex digits or `unknown`, restore the directory |

The three module repositories are submodules of `qubes-linux-kernel`, so a patch to the kernel repository cannot change their files. The patches go to the repositories that hold the files, and the kernel maintainer then updates the submodule commits. The `v4l2loopback` base is its upstream tag `v0.15.4`.

Left unpatched on purpose:

- **`qubes-pykickstart` signing key.** The upstream key `bcl.asc` expired on 2026-10-11. Only its owner can extend it, and the repository should not carry another key without a decision by the maintainers.
- **Locks in `dummy_psu` property reads.** The power supply core reads the properties from inside `power_supply_register()` while the ioctl holds the lock, so the same lock there would deadlock.
- **Unsigned modules in the initramfs.** The initramfs is built before the signing step. Moving one of them changes the build order, which needs a real kernel build to check.
- **Size limits in `qubes-fwupd`.** The limits of 64 MiB for metadata, 64 KiB for a signature and 1 GiB for a firmware archive are our guesses. Real LVFS signatures were not tried, only PEM files made by `openssl cms`.
- **Patch numbers.** The three fwupd patches are numbered 13 to 15. A pull request that adds a patch 13 needs its numbers shifted.

## Track 4: Split-SSH, OpenSSH, HID and the Windows cross build tools

This track read split-SSH, the scrypt and OpenSSH packaging, the U2F, HID and lockfile Python packages, the Windows cross build and installer tools and two Xen Windows driver forks. The harnesses run the real scripts, Makefiles, patch series and Cython code with stand-ins for the services around them. PowerShell 7 on Linux ran the Windows build scripts with real `gpg` and `git` and throwaway keys.

| Where | What goes wrong | Fix |
|---|---|---|
| `qubes-app-linux-split-ssh` | On a vault without `~/.ssh`, the agent service leaves `~/.ssh` owned by root so the user cannot add keys. The vault name goes unchecked into an `sh -c` string. `split-ssh enroll` copies the key instead of moving it and keeps it readable by others. | Create parents as the user, accept only qrexec target characters, move the key with mode 0600 |
| `qubes-linux-scrypt` | `get-sources` ignores the pinned `scrypt-1.3.3.tgz.sha256` that builder v2 uses. | Check the pin as well as the signed list |
| `qubes-openssh` | A PKCS#11 URI without `module-path`, such as `pkcs11:`, skips the check against remote agent clients, and `ssh-agent -P ''` still loads the default module. Key migration breaks on a path with a space. | Check before the `module_path` branch, refuse the URI for an empty list, quote the name |
| `qubes-python-u2flib-host` | The HID write retry uses the wall clock and sleeps after a complete write. Patch 0009 adds a duplicate vendor ID, and the spec says `License: None`. | Use `monotonic()`, remove the duplicate, use `BSD-2-Clause` |
| `qubes-python-hid` | `close()` frees the handle but keeps the pointer, so a second call and every later call hit freed memory. A failed `malloc()` gives NULL to hidapi, and a failed read returns an empty list. | Reset the pointer, raise `IOError` or `MemoryError`, free the buffer on every path |
| `qubes-python-lockfile` | `get-sources` checks the tarball only against an MD5 sum. | Pin the SHA-256 and fetch over https only |
| `qubes-windows-tools-cross` | `Q:\QubesLogs` inherits the default ACL of a new volume. SYSTEM custom actions start `cmd.exe` and `powershell.exe` without a path. The default installation disables UAC, and `qnetwork_setup.bat` cannot set a secondary DNS server. | Create the directory for SYSTEM and Administrators only, use `[System64Folder]`, make the UAC change opt-in, fix the `netsh` line |
| `qubes-windows-tools-cross` | The MinGW builds use toolchain defaults for PE hardening, and `%prep` edits a source file in the SOURCES directory. | Pass the hardening options and a stack protector, write to the build directory |
| `qubes-builder-windows` | `get-be.ps1` clones over `git://` and fetches the master key over `hkp://` by a 64-bit ID, and `git tag -v` accepts any key in the keyring. `sign.bat` and `wix.bat` ignore failed signing and use SHA-1 and an http time server. | Use https, require the full fingerprint, verify in a keyring of its own, stop on failure, use SHA-256 |

Discovery tagged three of its own findings as possible QSB breaks, and we did not keep any of them. The split-SSH opcode filter is already in the tracker and was posted on `QubesOS/qubes-issues#1962` on 12 December 2026. The two driver fork items are covered under [Bugs without a patch](#bugs-without-a-patch).

Left unpatched on purpose:

- **Raw `socat` forwarding in `qubes.SshAgent`.** Forcing `ssh-agent -P ""` breaks PKCS#11 hardware keys (`QubesOS/qubes-issues#11101`), so none of these patches touches it.
- **`qubes-python-hid`, negative length.** A negative length for a read or a feature report raises an overflow error in Cython before any buffer is used, so nothing overflows.
- **Expired Tarsnap keys.** All five bundled keys in `qubes-linux-scrypt` are expired, the newest on 2026-02-01. They still verify the current release, and we did not invent a new key.
- **Signing options in `qubes-builder-windows`.** The makefile never exports the password option or defines the cross-certificate option that the signing scripts use. A password-protected certificate now stops the build where it used to leave unsigned files. The maintainers decide whether to export the options.
- **Open pull request 3 of split-SSH.** The root-side read of option files and the missing `--` before the key stay with it. All four split-SSH patches apply on top of it.
- **Windows runs.** Nothing ran on Windows. The `icacls` call and the log directory ACL need a run in a Windows qube before this goes anywhere.

## Bugs without a patch

| Bug | Why there is no patch |
|---|---|
| `qubes-app-linux-split-ssh` opcode filter | Already in our tracker with a patch and an advisory, and posted on 12 December 2026. Forcing `-P ""` breaks hardware keys. |
| `qubes-vmm-xen-win-pvdrivers-xeniface` and `xenbus`, 11 findings | The forks are legacy R4.0 and R4.1 forks, and current Windows Tools build from the upstream drivers. Earlier rounds reported the grant, XenStore and page-count problems to the Xen Project, and upstream `xeniface` fixed them in commit `e2ae4b01`. |
| `qubes-pykickstart` expired key | Only the key owner can extend it. |
| `qubes-librepo` patch 0003 | The claim was that `SET(CMAKE_SKIP_RPATH TRUE)` after `ADD_LIBRARY()` has no effect. A harness shows it strips the RPATH, so the claim did not hold. |

## What this changes for readers

No fixed package exists for any of these bugs, and we have not submitted them upstream. Nothing here asks you to change a default install. If you load `dummy_psu` in a qube, today every user of that qube can write to `/dev/dummy_psu`. If you use split-SSH, the vault name is passed to a shell today without a check, so keep `/rw/config/split-ssh-vault` to a plain qube name.

The Windows items matter only if you run Qubes Windows Tools. The official packages are a placeholder ISO since QSB-091, so this affects only older installs and builds you make yourself.

## Repositories read without a patch

| Repository | Track | Commit read | Result |
|---|---|---|---|
| `qubes-attachment` | Track 1 | `71b70d6c1b62` | Static website images, PDFs and diagrams. All 21 SVG files were scanned and none has script or event handlers. |
| `qubes-nautilus` | Track 1 | `862b5bce2474` | Packaging of upstream Nautilus 43.3 with two spinner patches. Not shipped in Qubes OS 4.3.2. |
| `qubes-xorg-x11-drv-libinput` | Track 1 | `1f442e1baaee` | Packaging with a SHA-512 pin and a `DPIScaleFactor` patch that only dom0 root can set. Nothing found. |
| `qubes-python-xcffib` | Track 1 | `09c10f07c1e0` | Legacy upstream packaging with no Qubes patches. Not shipped in Qubes OS 4.3.2. |
| `qubes-python-qasync` | Track 1 | `e45b762f3e1a` | Upstream packaging with a SHA-256 pin and no Qubes patches. Nothing found. |
| `qubes-xdotool` | Track 1 | `2afa974d9e6b` | Legacy R4.1 and R4.2 packaging with no Qubes patches. Not in Qubes OS 4.3.2. |
| `qubes-release-configs` | Track 2 | `0dac6e77fb03` | Signing key and maintainer fingerprints match `qubes-secpack`, and the mirror lists use https. Minor notes only. |
| `qubes-template-configs` | Track 2 | `d7a850a5774f` | Legacy builder v1 template configs that `qubes-release-configs` replaced. Nothing new. |
| `qubes-dnf` | Track 2 | `e55a7f6d605c` | Legacy R4.1 Debian backport, not built in R4.2 or R4.3, with a SHA-512 pin. Nothing new. |
| `qubes-librepo` | Track 2 | `7ff285bae906` | Legacy R4.1 Debian backport. The one claimed bug did not hold, see [Bugs without a patch](#bugs-without-a-patch). |
| `qubes-seabios` | Track 3 | `be587ae88f86` | Two Windows workaround patches. SeaBIOS runs inside the untrusted guest, so no boundary is crossed. |
| `qubes-blivet` | Track 3 | `cdfdcd098361` | Two installer patches for thin pool metadata and a `type_uuid` guard. Nothing found. |
| `qubes-pykickstart` | Track 3 | `ae7889aeefbc` | One expired upstream key, see [Bugs without a patch](#bugs-without-a-patch). |
| `qubes-flashrom` | Track 3 | `f2e351d0e9fb` | Fedora wrapper with no Qubes code patches. The hard-coded `Release: 1` ignores the `rel` file, which is cosmetic. |
| `qubes-efitools` | Track 3 | `9cb0b287ea86` | Legacy wrapper that the R4.2 and R4.3 configs do not list. |
| `qubes-tpm2-tools` | Track 3 | `bb36e809fbf1` | Legacy wrapper that the R4.2 and R4.3 configs do not list. |
| `qubes-tpm2-tss` | Track 3 | `04828457f5b1` | Legacy R4.1 wrapper. R4.3 uses the Fedora 41 package, and the archived 3.1.0 predates CVE-2023-22745 and CVE-2024-29040. |
| `qubes-python-cffi` | Track 4 | `376e56ed8894` | Obsolete Debian Jessie backport with no Qubes specific defect. |
| `qubes-python-daemon` | Track 4 | `c3a11be88de9` | Obsolete CentOS 7 wrapper with a SHA-512 check. A message says SHA256, which is cosmetic. |
| `qubes-vmm-xen-win-pvdrivers-xeniface` | Track 4 | `43032f160396` | Legacy fork, see [Bugs without a patch](#bugs-without-a-patch). |
| `qubes-vmm-xen-win-pvdrivers-xenbus` | Track 4 | `d45a3f96a6d5` | Legacy fork, see [Bugs without a patch](#bugs-without-a-patch). |

## Patch bundles, base commits and trees

Every bundle has a `trees.json` with the full 40-character commit and tree hashes. The tables show their first 12 characters. The base commit is the upstream HEAD of 30 December 2026.

### Bundle 1: Rust GUI, panic report, GitLab report and gbulb

Commit `413997db3986`, 25 patch files. The test commits of `qubes-gui-rust` follow the fix that they test.

| Repository | Base commit | Final tree | Fixes + tests |
|---|---|---|---|
| `qubes-gui-rust` | `d5fa72c40e6e` | `6ca1d8973659` | 8 + 5 |
| `panic_report` | `057d15f51beb` | `28f0d19c949b` | 5 + 0 |
| `qubes-g2g-report` | `e346cb60e33b` | `0fa648a452a2` | 4 + 0 |
| `qubes-linux-gbulb` | `a793b63b2224` | `2e23b659d706` | 3 + 0 |

### Bundle 2: Infrastructure, mirrors, hardware setup, meta packages and secpack

Commit `4b173d2f94ab`, 46 patch files. The patches of one repository apply in order.

| Repository | Base commit | Final tree | Patch files |
|---|---|---|---|
| `qubes-infrastructure` | `e7ba3cabbe14` | `5b47b64c5f14` | 10 |
| `qubes-infrastructure-mirrors` | `3832a0ad5f7f` | `5ae3df2298b3` | 7 |
| `tests-hw-setup` | `7ea9ebe49c69` | `9b068db073e1` | 14 |
| `qubes-meta-packages` | `df1b8331515c` | `7652f9eff2fb` | 4 |
| `qubes-mgmt-salt-base-overrides` | `ac7827c6e5f6` | `a04a0e915028` | 6 |
| `qubes-libdnf` | `3419064f55b3` | `4e4a82c6718c` | 2 |
| `qubes-secpack` | `32b11ee0eeb1` | `ff4d066cf95e` | 3 |

### Bundle 3: Firmware, kernel modules, Xen guest and TPM

Commit `1f16d9c5e3fe`, 23 patch files.

| Repository | Base commit | Final tree | Patch files |
|---|---|---|---|
| `qubes-fwupd` | `6029cc32f93c` | `bb9d6e49a50b` | 4 |
| `qubes-dummy-psu` | `4602afb3f9ae` | `743ec7961f8b` | 6 |
| `qubes-dummy-backlight` | `25761cb63228` | `44f1a0a8bfe0` | 2 |
| `qubes-linux-kernel` | `869282ab7274` | `6f53ca250e4e` | 5 |
| `v4l2loopback/v4l2loopback` | `0f9ee86760b7` | `075cd3d751f8` | 1 |
| `qubes-vmm-xen-guest` | `6e817bba5dd3` | `e9f76555b466` | 1 |
| `qubes-trousers-changer` | `5983773eb362` | `3294f69e0669` | 4 |

### Bundle 4: Split-SSH, OpenSSH, HID and Windows cross builds

Commit `a951c1d72929`, 27 patch files.

| Repository | Base commit | Final tree | Patch files |
|---|---|---|---|
| `qubes-app-linux-split-ssh` | `b7082e9c22cf` | `d4463fd3c5c9` | 4 |
| `qubes-linux-scrypt` | `b7f2734acc08` | `7944ec2bc558` | 2 |
| `qubes-openssh` | `0a813e44b3b6` | `4bf96500d6d3` | 3 |
| `qubes-python-u2flib-host` | `6e33113db7f0` | `896b88836a52` | 3 |
| `qubes-python-hid` | `d4a75b0bd3ba` | `8f789d575d73` | 1 |
| `qubes-python-lockfile` | `c5d611be1bd3` | `12d0dd3d365f` | 1 |
| `qubes-windows-tools-cross` | `9190f5fc5129` | `43bc1c924467` | 7 |
| `qubes-builder-windows` | `ebbf89cc0808` | `7d7371e49654` | 6 |

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Track 1 discovery, Rust GUI library and small repositories, 27 model turns | Gemini 4 Neon |
| Track 2 discovery, infrastructure and dnf stack, 24 model turns | Gemini 4 Carbon |
| Track 3 discovery, firmware, kernel and TPM, 42 model turns | Gemini 4 Neon |
| Track 4 discovery, split-SSH, OpenSSH and Windows cross builds, 40 model turns | Gemini 4 Neon |
| Patches, tests, harnesses, commit messages and bundle pages | Claude Sonnet 5.5 |
| Cross-family review of bundles 1, 3 and 4 | Gemini 4 Carbon |
| Cross-family review of bundle 2 | Gemini 4 Neon |
| This page and the root README update | Claude Sonnet 5.5 |
| Cross-family review of this page and the root README update | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found bugs, Claude Sonnet 5.5 wrote it, Carbon reviewed this page and README, no hand check.
