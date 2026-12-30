# Audit update 29 December 2026: Wave 20, a sweep of the whole trusted code base

Wave 20 read four more areas of the Qubes OS trusted code. They are the Xen hypervisor patch stack and the Linux kernel with its Xen drivers. The others are the boot and installer path with its trust anchors, and the apps and admin client. The wave also checked that the audit covers every repository. We did not demonstrate a break of a Qubes isolation boundary on a running system, so none of the 25 verified bugs is a security advisory.

Every candidate was checked against the current upstream code, against our earlier submissions and against the Qubes threat model. A second reviewer from a different model family then re-ran all eight test programs and re-read the cited code on the exact commits. That review confirmed 20 items and corrected 5. It dropped none. The test programs and the repository coverage matrix are in [proofs/wave20-harnesses-2026-12-29](../../proofs/wave20-harnesses-2026-12-29). The patches for the Windows Tools logging and `xenvbd` items from the last wave are in [proofs/windows-tools-log-xenvbd-20261229](../../proofs/windows-tools-log-xenvbd-20261229).

All 25 items stay in this tracker and we opened no tickets. [submissions.md](../submissions.md) lists every issue and pull request the audit has opened so far.

| Area | Bugs that stay here | In shipped Qubes OS 4.3.2 |
|---|---:|---|
| Xen hypervisor and toolstack patches | 5 | Three in default builds, two need a boot option |
| Linux kernel and Xen drivers | 8 | Seven are driver bugs in the shipped kernel, each needing local device access or an unused module. One is a kernel config and packaging hardening item, and part of it applies to `main` only |
| Boot, installer, libvirt, LVM and secpack | 6 | Two installer cases need custom boot arguments, one needs a non-default LVM layout, two are key or package hygiene, and one is in a package that is no longer shipped |
| Apps, admin client and Salt | 6 | Yes, all six |

## Defensive patches for these findings

Fifteen of the 25 items have a defensive patch and a test in four proof bundles of this tracker, and the Windows Tools bundle from the last wave sits beside them. The other 10 items have none, and the table names the parts of other items that stay unpatched.

| Item | What the patch changes | Proof bundle |
|---|---|---|
| Sub-page MMIO writes, Qubes patch 0301 | Writes at the requested offset and ignores wider stores with the existing warning | [MMIO, builder, Thunderbird and purge bundle][pb-b3] |
| `xen.spec.in` configure order | Moves the Qubes flags above `./configure`, so `xen-shim` is no longer built. The Arch checksum count and the ABI number on `main` have no patch | [Xen spec, admin client and Salt bundle][pb-b6] |
| `CONFIG_SCRUB_DEBUG` in the release config | Turns the scrub check off in the release hypervisor. The missing Xen fixes are not backported here | [Xen spec, admin client and Salt bundle][pb-b6] |
| Event channel static bind | Refuses a restricted descriptor, and checks IRQ ownership and the reference count | [Linux Xen drivers bundle][pb-b2] |
| `gntalloc` close and `mmap` error path | Tracks the grants of each mapping and fixes the undo path | [Linux Xen drivers bundle][pb-b2] |
| `gntdev` async unmap | Allocates one work item per unmap range | [Linux Xen drivers bundle][pb-b2] |
| `gntdev` dma-buf export | Keeps the exported map off the file list, so the unmap ioctl cannot free it | [Linux Xen drivers bundle][pb-b2] |
| Installer boot argument copy | Writes each repeated option separately and keeps every `rd.qubes.hide_pci`. The quote handling and `skip_grub` parsing have no patch | [GuiVM, reconnect, installer and builder bundle][pb-b7] |
| First-boot thin pool detection | Finds the volume group of a plain LVM root and keeps minor numbers above 255. The setup screen selection has no patch | [GuiVM, reconnect, installer and builder bundle][pb-b7] |
| `thunderbird-qubes` package paths | Installs under `/usr/lib64/mozilla` as an `x86_64` package | [Xen spec, admin client and Salt bundle][pb-b6] |
| Thunderbird attachment host | Starts `qvm-open-in-dvm` with `--view-only` | [MMIO, builder, Thunderbird and purge bundle][pb-b3] |
| Admin client device parser | Keeps `_` padding in USB serials. The `*` and `+` round trip and the sub-device crash have no patch | [Xen spec, admin client and Salt bundle][pb-b6] |
| `qvm-template purge` | Follows only the qubes based on the template | [MMIO, builder, Thunderbird and purge bundle][pb-b3] |
| Admin client smaller defects | Refuses port 65536, reads a pool flag of `False` as false and refreshes the cache without a `RuntimeError`. The other items have no patch | [Xen spec, admin client and Salt bundle][pb-b6] |
| Salt `topd` rendering and merging | Renders with an explicit environment, uses separate renderers and keeps the order when merging | [Xen spec, admin client and Salt bundle][pb-b6] |

Each patch is a defensive fix with a test that fails on the unpatched source and passes with the fix. The tests are unit, sanitizer and model harnesses that ran on a build host. None ran on a Qubes OS system, on Xen or in a Windows qube. These are not Qubes Security Bulletins. We have not sent them upstream, because new upstream submissions are paused, and they carry no `Signed-off-by`, so a person has to review them first. Each bundle page names the model from another family that reviewed it and lists what its tests did not cover. The reviewer did not see the final revision of the Windows Tools bundle, and its page says so.

[pb-b2]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a8890a557aea/proofs/linux-xen-drivers-defensive-20261229
[pb-b3]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0ac9146adc43/proofs/qubes-defensive-mmio-builder-thunderbird-purge-20261229
[pb-b6]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/eccc4c0d649c/proofs/qubes-defensive-xen-spec-admin-client-salt-20261230
[pb-b7]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0dc1032a99e7/proofs/qubes-defensive-guivm-reconnect-anaconda-builder-20261230

## Xen hypervisor and toolstack

We read the Qubes patch stack for Xen 4.19.6 on the `release4.3` branch and on `main`, which carries Xen 4.22.1. We compared it with upstream Xen and with the fixes that Xen published after 4.19.6. We ran C and Python models of the bugs, and we did not boot Xen.

| Where | What goes wrong | Where it applies |
|---|---|---|
| Qubes patch 0301, sub-page MMIO writes | Writes to a partly read-only page land at the start of the page instead of the requested offset. The offset-zero protection can be bypassed. Aligned 16-byte stores hit an assertion. Upstream Xen already fixed both. | Only with the Xen USB3 debug console, `dbgp=xhci`. Xen documents `share=yes` there as not security supported |
| `xen.spec.in` and the Arch build file | The spec runs `./configure` before the Qubes flags and `autoreconf -i`, so the flags never apply. `xen-shim` and the default iPXE path are still built. `main` still names ABI 4.19 for Xen 4.22.1. The Arch file lists nine sources and eight checksums. | Default packages, build hygiene only |
| `libxl` PCI attach | A failed attach removes the owner record of a device that another qube already uses. A retry then sees the device as free, and the Qubes change that attaches devices to the PV stubdomain early does not stop it. | Default code, but it needs two conflicting attach requests from dom0 tools. `qubesd` does not send them |
| Release hypervisor config and missing Xen fixes | The release build turns on `CONFIG_SCRUB_DEBUG`. The 4.19.6-10 package lacks the upstream fix for XSA-511, which orders the TLB flush before page scrubbing, and the fixes for XSA-509, 510, 517, 518, 519 and 520. | XSA-511 needs `scrub-domheap` with SILO, which is not the default. The others are an availability bug, a leak, or unreachable here |
| `mwait-idle` ACPI patch and EFI check | The patch calls a function that Xen frees after boot. The EFI memory check updates a limit before it skips empty entries. | The ACPI path needs `mwait-idle-acpi`. The EFI check runs at boot only |

I confirmed that every missing fix exists upstream on the Xen 4.19 stable branch and that none is in the Qubes patch stack. I did not re-derive how far each of them reaches. A refresh of the patch stack should pick all of them up.

Twelve surfaces came back clean. They were the XSA patches already in the stack, the PAT patches, the package C-state register reads and the PCI remove fast path. The others were the remaining `libxl` patches, the ACPI table fixup and the EFI boot patches. They also included the hypervisor config options, the systemd units, the log rotation, and the XenStore quotas with the hotplug scripts.

## Linux kernel and Xen drivers

We read the Xen character and backend drivers in Linux 6.18.71, in the Qubes 6.18.66 kernel and in mainline, plus the Qubes kernel patches and config. All eight items are local to the qube or dom0 that runs the driver. None gives a guest a way into another qube or into dom0 on a default setup.

| Where | What goes wrong | Where it applies |
|---|---|---|
| Event channel driver | The static bind ioctl skips the domain restriction that every other bind ioctl checks. It also overwrites a reference count. A restricted process can take over or close event channels that belong to others and trigger a kernel `BUG`. | Needs access to the device. Qubes does not use the restricted mode. Present upstream |
| `gntalloc` | Closing a mapping walks the global list instead of the list of that file. A second open file can then free grants that are still in use. The error path also miscounts and leaks a page. | Device is `root:qubes` with mode 0660 |
| `gntdev` async unmap | One embedded work item serves several unmap ranges. The second range resets a timer that is still armed. | Needs a partial unmap with a hole. Qubes callers map whole ranges |
| `gntdev` dma-buf export | An exported map keeps one reference and stays on the file list. The unmap ioctl can free it while the dma-buf still points to it. | Qubes enables dma-buf for the GUI daemon. That daemon does not use the export call |
| `gntdev` index | The map index is shifted as a signed 32-bit number. Large values sign-extend and the unmap ioctl misses its map. | Needs about two gibibytes of index space |
| `gntdev` grant copy | One flag for the whole batch is overwritten per segment, so pinned pages get the wrong dirty state. | Functional |
| `xen-scsiback` | An empty alias underflows an index. A failed port group registration returns NULL instead of an error. Removal ignores a busy error. A partial device number scan is accepted. | The module is built but not loaded by default |
| Qubes kernel config and packaging | `main` drops random `kmalloc` caches. The module signing script passes SHA-256 while the config names SHA-512 and ML-DSA. `kexec` file loading is on while plain `kexec` is off. The legacy `u2mfn` module is still built on `stable-6.18`. | Hardening choices. The shipped 4.3.2 kernel on `stable-6.18` keeps random `kmalloc` caches and RSA module signing, so those two points apply to `main` only |

Six surfaces came back clean. They were the block and PCI backends, the `xenbus` backend probe and the Qubes kernel patches. They also included the dummy backlight module and the way the dom0 GUI daemon uses the grant device. That daemon maps whole ranges and never uses the dma-buf or grant copy calls, so a remote qube cannot reach the `gntdev` items in dom0.

## Boot, installer, libvirt, LVM and the security pack

This track read the installer and its first-boot addon, plus the libvirt and LVM packages. It also read the Qubes security pack with its keys and signatures, and the retired legacy stubdomain package.

| Where | What goes wrong | Where it applies |
|---|---|---|
| Installer, Salt state and dracut script for `rd.qubes.dom0_usb` | Each part expects a different spelling of the same PCI address. One spelling hands the keyboard controller to `sys-usb`. Another makes the installer turn on a USB keyboard rule that lets `sys-usb` send keyboard input to dom0. | Needs the opt-in kernel argument on a machine with several USB controllers |
| Installer boot argument copy | Repeated options collapse to the last one and quotes are dropped. A second `modprobe.blacklist` module is not blacklisted, and only the last `rd.qubes.hide_pci` device is kept. A bare `skip_grub` is off and `skip_grub=0` is on. | Needs custom boot arguments from the administrator |
| First-boot thin pool detection | On a plain LVM install the code finds the physical volume instead of the volume group. It truncates device numbers above 255, and the setup screen does not select an existing pool. | Installs with a non-default layout |
| libvirt and LVM packaging keys | The `release4.3` libvirt package carries a maintainer key that expired in July 2025 and a 1024-bit DSA key. The LVM package keeps a key that expired in 2022. The group setting in the libvirt config has no effect with the modular daemon sockets. | Build-time signature checks and a dead setting |
| Security pack keys and tools | A revocation packet has no matching key, so `gpg --import` returns an error. Two doc-signing keys are expired or about to expire. One canary keeps a stale signature file. The transaction combine script is still Python 2. | Key hygiene. We found no bad signature |
| Legacy stubdomain package | The package is retired and the 4.3 build config does not build it. The libvirt template keeps a dead branch for it. The old Mini-OS and lwIP code has bounds bugs. | Not shipped in Qubes OS 4.3.2 |

Six surfaces came back clean. They were the installer offline posture with its disk mount block and clock check, the addon D-Bus setup, and the libvirt disk and network attribution. The rest were the pinned LVM tarball with its device-file isolation and the fail-closed legacy stubdomain setting. They also covered the security pack signatures, from the master key down to the 4.3.1 and 4.3.2 digests.

## Apps, admin client and Salt

This track read the Thunderbird integration, the admin client, the Salt base, config and `topd` modules, and the LVM and legacy stubdomain repositories for a second time.

| Where | What goes wrong | Where it applies |
|---|---|---|
| `thunderbird-qubes` package | The spec marks the package `noarch` and installs under `%{_libdir}`. On Fedora 41 that expands to `/usr/lib`, but 64-bit Thunderbird reads `/usr/lib64`. The extension and its native host are not found, so the context menu entries are missing. | Fedora templates with the package. I rebuilt it on Fedora 41 and saw the `/usr/lib` paths. I did not start Thunderbird |
| Thunderbird attachment host | It runs the open-in-disposable command without `--view-only`. Edits made in the disposable come back and are deleted, and the disposable can write into the temporary directory of the app qube. Pipes leak into children, and names above 255 bytes fail. | Default, no cross-qube code execution |
| Admin client device parser | Seven underscores in an identifier always become the unknown category marker, which breaks valid USB serials. The command-line form does not round-trip `*` and `+`. Reading sub-devices crashes for any device without a parent. | Default tools, functional |
| `qvm-template purge` | It follows every kind of dependency, such as network and default disposable qubes, not only templates. Purging an old template can remove qubes that use other templates. | The interactive prompt lists the qubes. `--yes` skips it |
| Admin client smaller defects | A pool flag with the text `False` reads as true. The cache refresh deletes while it iterates. Firewall accepts port 65536, a rule never equals a string, and a non-ASCII comment crashes the save. `qvm-start-daemon` crashes on some keyboard atoms and Unicode spaces. `qvm-console` does not quote its target. | Default tools, functional |
| Salt `topd` and base | Rendering a top file crashes with an explicit environment. The renderer cache ignores the pillar flag. Merging mixes match types and randomizes state order. An empty `name:` sits in `user-dirs.sls`, and the base module uses the removed `collections.Mapping`. | Default dom0 tooling, functional |

Nine surfaces came back clean. They included the Thunderbird native messaging restrictions and file name cleanup, the admin client response parser and event reader, and table printing. They also included paranoid-mode backup restore and the escape filtering in `qvm-run`.

## Repository coverage

The audit directory holds 70 entries. Sixty-eight are upstream Qubes OS and ecosystem repositories. Two of them are the shipped Mirage and Whonix firewall repositories, and the other 66 belong to the `QubesOS` organization. One entry is a bundle of four dependency clones for the R4.4 graphics preview, and one is a local scratch copy. Every repository head matches the commit we read, no repository has uncommitted changes, and each one has been read at least once across Waves 1 to 20. The sys-usb Salt state comes from a repository outside that directory. We read it from an earlier clone at the commit listed below.

## What the second review changed

The second review corrected five items, all on line ranges. The debug scrub setting sits at line 150 of the Xen config and the dma-buf setting at line 130 of the Qubes kernel config. The libvirt socket setting sits at lines 1596 to 1599 of its spec. The two admin client reports point to other lines of the device, storage, base and firewall modules. The review also found that the Thunderbird packaging result depends on the RPM version. RPM 4.18 on Ubuntu installs under `/usr/lib64`, and RPM 4.20 on Fedora 41 installs under `/usr/lib`. We rate that item medium.

The cross-family review of this page made one more correction. It removed the claim that the `mwait-idle` patch reads a zero-size table. Xen sets the idle state count to two before it reads the ACPI states, so the table always has at least two entries. When dom0 reports no C1 state, the patch rejects the table and frees it. The other two defects in that item stand, and the count stays at 25.

## What this changes for readers

No fixed package exists for any of these bugs, and we have not submitted them upstream. Nothing here asks you to change a default install.

If you run Thunderbird in a Fedora template and the Qubes attachment menu is missing, the package paths are the likely cause. If you use `qvm-template purge`, read the confirmation list before you accept it, and avoid `--yes`. If you boot Xen with `dbgp=xhci`, do not share the controller with other qubes.

## Source references

The commits we read, all of them full SHAs. The admin client and the Salt base config list their `main` head, and every defect reported for them is also present on `release4.3`, at the commits in the last two rows of this group.

| Repository | Commit |
|---|---|
| `qubes-vmm-xen (release4.3, tag v4.19.6-10)` | [`bc267922e79e`](https://github.com/QubesOS/qubes-vmm-xen/commit/bc267922e79e60d5e75827c02862807404a43011) |
| `qubes-vmm-xen (main)` | [`2b5ce0da2461`](https://github.com/QubesOS/qubes-vmm-xen/commit/2b5ce0da24613a60fce335a47cbf0f646e306769) |
| `qubes-linux-kernel (main)` | [`869282ab7274`](https://github.com/QubesOS/qubes-linux-kernel/commit/869282ab7274c7b4f04c313398fea806e10ec51a) |
| `qubes-linux-kernel (stable-6.18)` | [`bca48be27d32`](https://github.com/QubesOS/qubes-linux-kernel/commit/bca48be27d32876ff03a27b5348d6cf18e4427f5) |
| `qubes-linux-utils (u2mfn pin)` | [`97271bab41f5`](https://github.com/QubesOS/qubes-linux-utils/commit/97271bab41f588b0c9dc8cbcf3ff70bd775e1ec3) |
| `qubes-anaconda` | [`388f85b243a9`](https://github.com/QubesOS/qubes-anaconda/commit/388f85b243a922c3f3efd08f9a3c0d64f351eedd) |
| `qubes-anaconda-addon (main)` | [`60965dbc265f`](https://github.com/QubesOS/qubes-anaconda-addon/commit/60965dbc265fd3cca55f0642051eb110052a6fd6) |
| `qubes-anaconda-addon (release4.3)` | [`d19b7de1a14d`](https://github.com/QubesOS/qubes-anaconda-addon/commit/d19b7de1a14db30e59918a16077499faa7c2bb16) |
| `qubes-core-libvirt (release4.3)` | [`6075db6be6e7`](https://github.com/QubesOS/qubes-core-libvirt/commit/6075db6be6e742790b767891ac7233937d904a87) |
| `qubes-lvm2` | [`71e3c838dfdd`](https://github.com/QubesOS/qubes-lvm2/commit/71e3c838dfdd5c344e0d60a99a037ae571d5d418) |
| `qubes-secpack` | [`32b11ee0eeb1`](https://github.com/QubesOS/qubes-secpack/commit/32b11ee0eeb16f630e806f228e47c63baf928b3c) |
| `qubes-vmm-xen-stubdom-legacy` | [`63ae2dadc418`](https://github.com/QubesOS/qubes-vmm-xen-stubdom-legacy/commit/63ae2dadc418c53239ad7e1bb928a25f92866846) |
| `qubes-app-thunderbird` | [`20cd3542d28a`](https://github.com/QubesOS/qubes-app-thunderbird/commit/20cd3542d28ae970917cc0ef3d0143753572eabb) |
| `qubes-core-admin-client (main)` | [`e25f8150ed96`](https://github.com/QubesOS/qubes-core-admin-client/commit/e25f8150ed9631953c43d79fd1939bcd8ce3d510) |
| `qubes-mgmt-salt-base` | [`1e7a34012603`](https://github.com/QubesOS/qubes-mgmt-salt-base/commit/1e7a3401260365e2943b072875a7d4ef9e3d8252) |
| `qubes-mgmt-salt-base-config (main)` | [`24f610884248`](https://github.com/QubesOS/qubes-mgmt-salt-base-config/commit/24f6108842484faa0dd5b0e71c35b57a26d336f7) |
| `qubes-core-admin-client (release4.3)` | [`57a4b6c6baff`](https://github.com/QubesOS/qubes-core-admin-client/commit/57a4b6c6baff05217abf071452da141e5a800f33) |
| `qubes-mgmt-salt-base-config (release4.3)` | [`b3d2837ddae2`](https://github.com/QubesOS/qubes-mgmt-salt-base-config/commit/b3d2837ddae21dfcc2a01aac73eb8c37b2934188) |
| `qubes-mgmt-salt-base-topd` | [`2faac0e0b4a0`](https://github.com/QubesOS/qubes-mgmt-salt-base-topd/commit/2faac0e0b4a00604f9bc3098b2f1b2b2dc9b4246) |
| `qubes-mgmt-salt-dom0-virtual-machines` | [`e0836d5424d9`](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/commit/e0836d5424d984fa4e3ba69509889efd44bb7dfe) |
| `qubes-core-admin-linux` | [`3cddca7df6b8`](https://github.com/QubesOS/qubes-core-admin-linux/commit/3cddca7df6b8223894f446ce1b2b159c8a1eddfd) |
| `qubes-core-agent-linux` | [`b7b82087aaf3`](https://github.com/QubesOS/qubes-core-agent-linux/commit/b7b82087aaf33042bae818978a7606c12079c11d) |
| `qubes-core-admin` | [`8e45f31d198d`](https://github.com/QubesOS/qubes-core-admin/commit/8e45f31d198d5e70a991e77ab38395ea60424ada) |
| `qubes-builderv2` | [`2dfa6e104f91`](https://github.com/QubesOS/qubes-builderv2/commit/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03) |
| `anaconda 41.35 (upstream)` | [`4dff289f11d9`](https://github.com/rhinstaller/anaconda/commit/4dff289f11d954babafc8895e2c643f22d841984) |
| `torvalds/linux (mainline)` | [`ec4bfec84a86`](https://github.com/torvalds/linux/commit/ec4bfec84a86f7dc056c3d44d7bf27e394e2c2d7) |
| Xen stable-4.19 (post 4.19.6 fixes) | [`43da705865dd`](https://github.com/xen-project/xen/commit/43da705865dda30f7edc7ed76710388f5d729e11) |
| Xen staging | [`fd1959f8f6f5`](https://github.com/xen-project/xen/commit/fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4) |
| Linux 6.18.71 stable tree | [`68322516d397`](https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/commit/?id=68322516d3972657bbf338e17fd1dcad276aa2ad) |
| Xen 4.19.6 tree with the Qubes patches applied (local build tree, no public URL) | `ef003c89764b79e83dd85dc6e383e3c077a75bc5` |

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Xen hypervisor and toolstack track, 40 model turns | Gemini 4 Neon |
| Linux kernel and Xen drivers track, 21 model turns | Gemini 4 Neon |
| Boot, installer, libvirt, LVM and security pack track, 33 model turns | Gemini 4 Carbon |
| Apps, admin client, Salt and repository coverage track, 45 model turns | Gemini 4 Carbon |
| Memory housekeeping after the Xen track, started in all four sessions and finished in one, with no file changed | GPT 6 Luna Fast |
| Re-run of the test programs, source re-read, Fedora 41 rebuild, corrections and this page | Claude Sonnet 5.5 |
| Review of this page | Gemini 4 Carbon |
| Defensive proof bundle links and the paragraph above them | Claude Sonnet 5.5 |
| Cross-family review of those links and that paragraph | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the items, Claude Sonnet 5.5 rechecked them and wrote this page, Gemini 4 Carbon reviewed it, Claude Sonnet 5.5 then added the defensive proof bundle links, Gemini 4 Carbon then reviewed those links and that paragraph, and nothing was checked by hand.
