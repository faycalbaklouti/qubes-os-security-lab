# Qubes OS audit: waves 5 to 13

The Qubes OS audit has filed fifteen security reports from waves 5 to 13: fourteen on the Qubes OS issue tracker and one on the Mirage firewall tracker. Ten of the Qubes reports come with a pull request open for review, and four Xen reports went to the Xen security team. Two more findings are held and not filed. In 45 other repositories the audit found nothing new to file. Statuses are from 28 December 2026.

The audit ran in waves. Each wave read a group of related repositories for ways that a compromised qube, device or build machine could cross a Qubes OS trust boundary. Waves 5 to 13 ran on 28 December 2026 against the `main` and `release4.3` branches.

Titles end with a tag such as `sec:high`, which reads as security with priority high, mid or low. The last column of the first table says how each problem was shown, because a run on a live Qubes OS 4.3.2 system is stronger evidence than a test with mocked code.

## Filed upstream

Fourteen reports are on the Qubes OS issue tracker, from qubes-issues#11503 to qubes-issues#11516, and one is on the Mirage firewall tracker. Ten of the Qubes reports come with a pull request open for review, eleven pull requests in all, each signed with GPG. The four Xen reports have no pull request: each went to `security@xenproject.org` with an RFC patch. The Mirage report is issue first, so no pull request exists yet.

| Report | Fix | Tag | What goes wrong | How it was shown |
| --- | --- | --- | --- | --- |
| [qubes-issues#11503][i11503] | [qubes-desktop-linux-xfce4-xfwm4#26][x26] | `sec:high` | A compromised qube can hide the title bar and colored frame that dom0 draws around its window, and cover the whole workarea. | Reproduced on a live Qubes OS 4.3.2 dom0. [Logs][p11503] |
| [qubes-issues#11508][i11508] | [qubes-gui-daemon#209][g209] | `sec:high` | A compromised qube can read which keys the user types in other qubes or in dom0. | Live Qubes OS 4.3.2: keys typed in another qube reached an unfocused qube. [Logs][p11508] |
| [qubes-issues#11515][i11515] | RFC patch mailed to `security@xenproject.org`, no pull request | `sec:high` | `xeniface`, a Windows PV driver, frees granted pages even when revoking the grant failed, so a compromised qube keeps access to memory Windows has reused. | Linux C harness with mocked Windows and XenBus code under AddressSanitizer. No Windows build or live run. [Logs][pwin] |
| [qubes-issues#11505][i11505] | [qubes-desktop-linux-xfce4-xfwm4#27][x27] | `sec:mid` | A compromised qube can make xfwm4, the dom0 window manager, use freed memory after the user closes its unresponsive window. | Sanitizer build in a container. The patched build ran on a live 4.3.2 dom0. The qube side is read from source. [Logs][p11505] |
| [qubes-issues#11506][i11506] | [qubes-desktop-linux-xfce4-xfwm4#28][x28] | `sec:mid` | A compromised qube can make xfwm4 read freed memory by closing or hiding a window while the user has the Alt+Tab list open. | Real xfwm4 in a container: 8 of 13 scenarios hit freed memory on the sanitizer build. The patched build ran on a live dom0. The qube side is read from source. [Logs][p11506] |
| [qubes-issues#11507][i11507] | [qubes-video-companion#53][v53] | `sec:mid` | A compromised qube with a webcam attached can stop the user from detaching it, or keep dom0's temporary permission to use it after a detach. | Live Qubes OS 4.3.2 showed both effects. [Logs][p11507] |
| [qubes-issues#11510][i11510] | [qubes-builderv2-github#36][b36] | `sec:mid` | Three builder tools act on updates-status issues without checking who opened them, so an outside user's text can reach the release manager's signing. | Tests with mocked GitHub responses. [Logs][p11510] |
| [qubes-issues#11511][i11511] | [qubes-builderv2#284][b284] | `sec:mid` | A compromised Debian build can run commands on the machine that signs its packages, through the `.changes` file. | Reproduced on Linux on main with the real `debsign`, not in a Qubes disposable. [Logs][p11511] |
| [qubes-issues#11516][i11516] | RFC patch mailed to `security@xenproject.org`, no pull request | `sec:mid` | The Windows PV driver `xenvif` frees or reuses granted pages even when revoking the grant failed, so a compromised net qube keeps access to them. | Linux C harness with mocked Windows, NDIS and XenBus code under AddressSanitizer. No Windows build or live run. [Logs][pwin] |
| [qubes-issues#11514][i11514] | [qubes-anaconda#44][a44] | `sec:mid` | The default installer entry mounts any disk with the ISO's label and skips the media check on it. | Live KVM boot of the official 4.3.2 ISO before and after a patched initrd, plus 17 of 17 chroot tests. Not on bare metal, and no rebuilt ISO. [Logs][panaconda] |
| [mirage/qubes-mirage-firewall#247][m247] | issue first, no pull request yet | `sec:mid` | A compromised qube can make the Mirage firewall send an ICMP error to another qube, even when its own rules drop all traffic. | Isolated OCaml test of main, not a live system. [Logs][pm247] |
| [qubes-issues#11504][i11504] | [qubes-core-qrexec#276][q276] | `sec:low` | A compromised stubdomain of an HVM qube can make qrexec calls that policy denies to its own qube. | Live Qubes OS 4.3.2: the stock deny rule for the anon-vm tag did not stop the call. [Logs][p11504] |
| [qubes-issues#11509][i11509] | [qubes-core-admin-client#579][c579] and [qubes-core-admin#1072][a1072] | `sec:low` | A malicious USB device can hide that it is a keyboard in the dom0 device list. | Live Qubes OS 4.3.2 with QubesDB entries written from a qube, without a physical device. [Logs][p11509] |
| [qubes-issues#11512][i11512] | RFC patch mailed to `security@xenproject.org`, no pull request | `sec:low` | A compromised HVM stubdomain can make `libxl` call a QMP callback twice during a PCI hot-attach, which later reads freed memory in `libvirtd`. | AddressSanitizer harness on Linux with the real `libxl` source and mocked Xen, xenstore and QEMU. No live Xen host. [Logs][plibxl] |
| [qubes-issues#11513][i11513] | RFC patch mailed to `security@xenproject.org`, no pull request | `sec:low` | A failed PCI hot-attach leaves the stubdomain with access to the device: it keeps the I/O memory, I/O ports and interrupt. | Linux AddressSanitizer harness that links the real `libxl` source with mocked Xen, xenstore, sysfs and QEMU. No live Xen host. [Logs][plibxl] |

KWin, the KDE window manager, can also end up with a whole title bar off screen. The note on [qubes-issues#11503][i11503] describes the container test, which has not run on a live KDE dom0.

Xfce fixed the bug behind [qubes-issues#11505][i11505] in xfwm4 4.21.0, and dom0 of Qubes OS 4.3.2 has xfwm4 4.18.0. [qubes-issues#11509][i11509] comes with two pull requests because qubes-core-admin and qubes-core-admin-client both contain the parser.

On 28 December 2026 the audit mailed four reports to `security@xenproject.org`, one mail each, with no embargo: [qubes-issues#11512][i11512], [qubes-issues#11513][i11513], [qubes-issues#11515][i11515] and [qubes-issues#11516][i11516]. Their patches carry no `Signed-off-by`, because they come from an anonymous AI-assisted report. No downstream pull request is open on `qubes-vmm-xen` or `qubes-vmm-xen-windows-pvdrivers`. The fix for [qubes-issues#11514][i11514] is a pull request on `qubes-anaconda`, the repository that holds the installer patches.

Upstream fixed the compiled-out revoke in `xeniface` on 13 October 2026, and the version that Qubes pins is older. The same review found two other `xenvif` bugs, the unchecked ring response `id` and the unchecked receive offset, status and GSO sizes. Both were already reported to the Xen project, on 10 and 12 December.

## Held or unverified, not filed

Neither of these findings has been sent upstream or filed on the Qubes OS issue tracker. The ratings are the audit's own.

| Item | Audit rating | What goes wrong | State |
| --- | --- | --- | --- |
| libvirt, strict PCI reset can be skipped | `sec:low` | Libvirt skips its reset for devices that report function-level reset, and neither `libxl` nor `xen-pciback` checks that a reset happened, so strict reset can fail open. | Held until it runs on a live dom0. Source review and an offline model agree. No live dom0 run and no hardware measurements. |
| Awesome window manager, window cover-up | `sec:mid` | The optional Awesome session in dom0 shows the same effect as [qubes-issues#11503][i11503]. | A container test reproduced it. No independent review and no live dom0 run. |

## Not filed on the tracker

These findings do not meet the bar for a report on the Qubes OS issue tracker. Some need an opt-in setup, some are already reported or fixed elsewhere, and some are reliability bugs with no security effect.

### Narrow or already covered

| Component | What was found | Why it is not filed |
| --- | --- | --- |
| `qubes-core-admin`, `RemoteVM` | A `RemoteVM`, an experimental qube type, accepts dom0 as its relay qube and takes newlines and `../` in its transport settings. | The admin call that creates one is not installed, so it needs a hand-made `RemoteVM` and a custom delegated policy. Default installs are unaffected. The audit rated it low. |
| `qubes-core-admin`, default qubes | Resetting the default GUI or audio qube leaves old `guivm-*` and `audiovm-*` tags in place until qubesd restarts. | [qubes-core-admin#1061][a1061], an open pull request from another contributor, already fixes it. Only opt-in sys-gui and sys-audio setups are affected. |
| `qubes-core-admin`, limited sys-gui | Some admin calls that a limited sys-gui makes on other qubes are not checked against the target qube. | [qubes-issues#11423][i11423] already covers the limited sys-gui over-grant. |
| `qubes-core-qrexec`, `RemoteVM` caller | A `RemoteVM` can pass `uuid:<uuid>` as the caller, and qrexec hands that string to the target as the caller name. | It needs a `RemoteVM`, an opt-in split-gpg2 setup and a matching policy, and it cannot impersonate another qube. The fix is one line. |
| `qubes-core-admin-client` and `qubes-core-admin`, paranoid restore | After a paranoid restore with `--verify-only`, or after an abort, qubes planted by a compromised restore disposable stay and can autostart. | It needs an earlier exploit of the restore disposable, the option is command-line only, and the planted qubes still show in `qvm-ls`. |
| `qubes-builderv2`, four items | Windows timestamping can replace signed files with unchecked bytes, component files accept absolute paths, package metadata is not compared with the build plan, and `qb package diff` runs git on fetched repositories. | Each needs a compromised helper qube or a trusted component maintainer. The Debian signing bug is filed as [qubes-issues#11511][i11511]. |
| `qubes-builder-archlinux` and `qubes-builder-rpm` | Arch template builds use the host GPG keyring and accept SHA-1, and Fedora template builds import the disabled unstable repository key. | Official builds run in fresh disposables with an empty keyring, and the default repositories add their own checks. |
| `qubes-app-linux-split-ssh` | The vault agent socket is forwarded unfiltered, so a client qube can ask it to load a PKCS#11 or FIDO provider library. | Already reported publicly, including in a comment of ours on [qubes-issues#1962][i1962] on 12 December. |
| `qubes-gui-daemon`, frame extents | A window that is withdrawn and mapped again as an override-redirect window keeps a stale frame size and can land partly over the top panel. | With the frame sizes of a real 4.3.2 dom0, three of four colored borders stay visible. [Advisory 23][adv23] covers it. |
| `qubes-desktop-linux-xfce4-xfwm4`, shaded windows | Destroying a window while the user clicks the title bar of a shaded window can leave xfwm4 reading freed memory. | Guests cannot shade windows, normal title bar clicks do not trigger it, and the blind race lasts under 100 ms. |
| `qubes-core-admin-addon-kicksecure` | The `kicksecure` feature was not protected like the Whonix features. It was filed as [qubes-issues#11502][i11502] and [qubes-core-admin-addon-kicksecure#5][k5]. | Both were closed on 28 December together with the Whonix report [qubes-issues#11497][i11497], because a delegated caller can already set these tags. |
| `qubes-core-qrexec`, call race | When a child process exits at the wrong moment, qrexec-daemon drops an allowed qube-to-qube call and leaves the target service running for 120 seconds. | It only loses authorized calls and never allows a denied one. |
| `qubes-core-admin`, reliability | Overlapping `lvm_thin` cache resets can lose data, a cancelled `QubesVM.start()` can leave a qube stuck in Transient (main only), and ask-to-attach skips a recheck. | None of them gives a qube access it should not have. They are bugs found by code review only, so they stay here. |
| `qubes-vmm-xen`, patch 1009 | A missing `break;` in the xenconsole patch makes `xl console -e` skip escape-sequence filtering. | Plain `xl console` still filters, and Qubes normally opens consoles in a disposable qube. |
| `qubes-linux-kernel`, local modules | The `dummy_psu` module has a world-writable device node with races and out-of-bounds access, and the legacy `u2mfn` module has local bugs. | Both stay inside one qube. `dummy_psu` loads only where its service is enabled, and `u2mfn` is not loaded automatically. |

The audit also noted functional bugs without a security effect, for example in the Windows agents, in the PipeWire module of the Linux GUI agent and in a test library for vchan. They are not filed.

### Unshipped R4.4 preview

The virtio-gpu and Wayland preview is not part of Qubes OS 4.3. All three repositories are at version 0.0.0, and the READMEs of the two host components say that Qubes does not use them yet. The code was checked offline with models of it. All ten checks passed, and seven of them cover one finding each. Nothing ran on Xen. The ratings are the audit's own and nobody has reviewed them independently.

| Repository | Branch | Audited commit | Runs where |
| --- | --- | --- | --- |
| `QubesOS/qubes-virtgpu-host` | main | [4a3912078bbf][pv-qubes-virtgpu-host] | On the host or GUI domain, one process per qube. |
| `QubesOS/qubes-vhost-frontend` | xenbus | [66b7e6dffc3a][pv-qubes-vhost-frontend] | One root daemon in dom0 that serves all guests. |
| `QubesOS/qubes-wl-cross-domain-proxy` | qubes-dev | [8824e1e575bf][pv-qubes-wl-cross-domain-proxy] | Inside the guest, so its own bugs stay in that guest. |

| Component | What a guest can do | Audit rating |
| --- | --- | --- |
| `qubes-virtgpu-host` | After the guest releases or detaches a buffer, the cross-domain code can still write through grant pointers that are no longer valid. | `high` |
| `qubes-virtgpu-host` | A guest window can lose its colored border: stale buffer state and unchecked geometry let windows, cursors, drag icons and popups appear without borders. | `high` |
| `qubes-vhost-frontend` | A guest can deadlock the dom0 daemon that serves all guests, by resetting a 10 second wait forever while the daemon holds its global lock. | `mid` |
| `qubes-vhost-frontend` | A guest can leak file descriptors of the shared daemon until it runs out, and bad queue registers can make it panic. | `mid` |
| `qubes-virtgpu-host` | Guest commands can send the host into endless loops or exhaust its memory through size overflows and a large memory amplification. | `mid` |
| `qubes-vhost-frontend` | Two locks are taken in opposite orders, so guest I/O and device changes can deadlock each other. | `low` |
| `qubes-virtgpu-host` | The monitor privacy mode still leaks per-monitor scale changes, workspace sizes and the GPU device number, and it passes fullscreen requests through. | `low` |

## Cleared repositories

The 45 repositories below are not named in the tables above. The audit found no new security issue in them that meets the bar for a report. Some have functional bugs without a security effect, which are not filed. Three rows need a note:

- `qubes-app-linux-tor` is retired, and Qubes OS does not ship it.
- `qubes-core-vchan-socket` is a test library that production Xen Qubes OS does not use. The audit found five bugs in it, such as memory-safety errors and leaked descriptors.
- `qubes-vmm-xen-stubdom-linux` holds the stubdomain problem that is filed as [qubes-issues#11504][i11504] against qubes-core-qrexec. The repository has nothing else at the security bar.

The audit read `main` of every repository below, and in many of them also `release4.3`, the branch that Qubes OS 4.3 builds from.

<details>
<summary>Show the 45 repositories and the audited commits</summary>

| Repository | Branch | Audited commit |
| --- | --- | --- |
| `QubesOS/qubes-anaconda-addon` | main | [60965dbc265f][c-qubes-anaconda-addon] |
| `QubesOS/qubes-app-linux-gpg-sign` | main | [22cf7879463b][c-qubes-app-linux-gpg-sign] |
| `QubesOS/qubes-app-linux-img-converter` | main | [75af5cf5c373][c-qubes-app-linux-img-converter] |
| `QubesOS/qubes-app-linux-input-proxy` | main | [7d6ceb87f1b2][c-qubes-app-linux-input-proxy] |
| `QubesOS/qubes-app-linux-pdf-converter` | main | [653c74b0ada4][c-qubes-app-linux-pdf-converter] |
| `QubesOS/qubes-app-linux-split-gpg` | main | [7cf73390709f][c-qubes-app-linux-split-gpg] |
| `QubesOS/qubes-app-linux-split-gpg2` | main | [c72f19ce425e][c-qubes-app-linux-split-gpg2] |
| `QubesOS/qubes-app-linux-tor` | master | [c1a9dc8ba9bf][c-qubes-app-linux-tor] |
| `QubesOS/qubes-app-linux-usb-proxy` | main | [7c09f19ec505][c-qubes-app-linux-usb-proxy] |
| `QubesOS/qubes-app-shutdown-idle` | main | [5d99d3b3bfd9][c-qubes-app-shutdown-idle] |
| `QubesOS/qubes-app-thunderbird` | main | [20cd3542d28a][c-qubes-app-thunderbird] |
| `QubesOS/qubes-app-u2f` | main | [c3e581b080c4][c-qubes-app-u2f] |
| `QubesOS/qubes-app-yubikey` | main | [d823c88352a2][c-qubes-app-yubikey] |
| `QubesOS/qubes-core-admin-addon-whonix` | main | [cc2b3689c8e0][c-qubes-core-admin-addon-whonix] |
| `QubesOS/qubes-core-admin-linux` | main | [3cddca7df6b8][c-qubes-core-admin-linux] |
| `QubesOS/qubes-core-agent-linux` | main | [b7b82087aaf3][c-qubes-core-agent-linux] |
| `QubesOS/qubes-core-agent-windows` | main | [02d51a15f681][c-qubes-core-agent-windows] |
| `QubesOS/qubes-core-qubesdb` | main | [f018c1646439][c-qubes-core-qubesdb] |
| `QubesOS/qubes-core-vchan-socket` | main | [e1da6dacf190][c-qubes-core-vchan-socket] |
| `QubesOS/qubes-core-vchan-xen` | main | [866285adb878][c-qubes-core-vchan-xen] |
| `QubesOS/qubes-desktop-linux-common` | main | [992d022cd39b][c-qubes-desktop-linux-common] |
| `QubesOS/qubes-desktop-linux-i3-settings-qubes` | main | [7eb0a20abfa8][c-qubes-desktop-linux-i3-settings-qubes] |
| `QubesOS/qubes-desktop-linux-manager` | main | [29328b587ebc][c-qubes-desktop-linux-manager] |
| `QubesOS/qubes-desktop-linux-menu` | main | [2b378998d238][c-qubes-desktop-linux-menu] |
| `QubesOS/qubes-fwupd` | main | [6029cc32f93c][c-qubes-fwupd] |
| `QubesOS/qubes-gui-agent-linux` | main | [da90c4ff73e9][c-qubes-gui-agent-linux] |
| `QubesOS/qubes-gui-agent-windows` | main | [e32cf3a072f7][c-qubes-gui-agent-windows] |
| `QubesOS/qubes-gui-agent-xen-hvm-stubdom` | main | [9c7c0302c40b][c-qubes-gui-agent-xen-hvm-stubdom] |
| `QubesOS/qubes-gui-common` | main | [f8237f662f1b][c-qubes-gui-common] |
| `QubesOS/qubes-installer-qubes-os-windows-tools` | main | [90dcb223b225][c-qubes-installer-qubes-os-windows-tools] |
| `QubesOS/qubes-linux-utils` | main | [fc2391371f38][c-qubes-linux-utils] |
| `QubesOS/qubes-lvm2` | main | [71e3c838dfdd][c-qubes-lvm2] |
| `QubesOS/qubes-manager` | main | [a12e503d527d][c-qubes-manager] |
| `QubesOS/qubes-mgmt-salt` | main | [f3619c8a669c][c-qubes-mgmt-salt] |
| `QubesOS/qubes-mgmt-salt-base` | main | [1e7a34012603][c-qubes-mgmt-salt-base] |
| `QubesOS/qubes-mgmt-salt-base-topd` | main | [2faac0e0b4a0][c-qubes-mgmt-salt-base-topd] |
| `QubesOS/qubes-mgmt-salt-dom0-qvm` | main | [763d186277bb][c-qubes-mgmt-salt-dom0-qvm] |
| `QubesOS/qubes-mgmt-salt-dom0-update` | main | [320420b88ee3][c-qubes-mgmt-salt-dom0-update] |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | main | [e0836d5424d9][c-qubes-mgmt-salt-dom0-virtual-machines] |
| `QubesOS/qubes-rpm-oxide` | main | [7d453a288966][c-qubes-rpm-oxide] |
| `QubesOS/qubes-vmm-xen-stubdom-legacy` | main | [63ae2dadc418][c-qubes-vmm-xen-stubdom-legacy] |
| `QubesOS/qubes-vmm-xen-stubdom-linux` | main | [33cfacfd50a1][c-qubes-vmm-xen-stubdom-linux] |
| `QubesOS/qubes-windows-utils` | main | [4bc6bebc827e][c-qubes-windows-utils] |
| `QubesOS/qvm-create-windows-qube` | master | [03920d6662f4][c-qvm-create-windows-qube] |
| `Whonix/whonix-firewall` | master | [919cbd6973ba][c-whonix-whonix-firewall] |

</details>

[a1061]: https://github.com/QubesOS/qubes-core-admin/pull/1061
[a44]: https://github.com/QubesOS/qubes-anaconda/pull/44
[a1072]: https://github.com/QubesOS/qubes-core-admin/pull/1072
[adv23]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md
[b284]: https://github.com/QubesOS/qubes-builderv2/pull/284
[b36]: https://github.com/QubesOS/qubes-builderv2-github/pull/36
[c-qubes-anaconda-addon]: https://github.com/QubesOS/qubes-anaconda-addon/commit/60965dbc265fd3cca55f0642051eb110052a6fd6
[c-qubes-app-linux-gpg-sign]: https://github.com/QubesOS/qubes-app-linux-gpg-sign/commit/22cf7879463b3b1528243428ad509c33236ec0f2
[c-qubes-app-linux-img-converter]: https://github.com/QubesOS/qubes-app-linux-img-converter/commit/75af5cf5c3730aafe678cc93c7e44d24e08b316d
[c-qubes-app-linux-input-proxy]: https://github.com/QubesOS/qubes-app-linux-input-proxy/commit/7d6ceb87f1b25bdff97811a91fc508f9fe783544
[c-qubes-app-linux-pdf-converter]: https://github.com/QubesOS/qubes-app-linux-pdf-converter/commit/653c74b0ada4b3661eb18b8fc6f290e7d26c9ccf
[c-qubes-app-linux-split-gpg]: https://github.com/QubesOS/qubes-app-linux-split-gpg/commit/7cf73390709f547cfa5065d74b3c7849183d10ae
[c-qubes-app-linux-split-gpg2]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/commit/c72f19ce425e16f5120322422c52ad1568ffcbb2
[c-qubes-app-linux-tor]: https://github.com/QubesOS/qubes-app-linux-tor/commit/c1a9dc8ba9bf6b7aea889bb5ca9ebe134a71f8e7
[c-qubes-app-linux-usb-proxy]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/7c09f19ec50519fafa578d7edace23e6f8be8760
[c-qubes-app-shutdown-idle]: https://github.com/QubesOS/qubes-app-shutdown-idle/commit/5d99d3b3bfd9fcf6da17c1c8ff432a49cd297fda
[c-qubes-app-thunderbird]: https://github.com/QubesOS/qubes-app-thunderbird/commit/20cd3542d28ae970917cc0ef3d0143753572eabb
[c-qubes-app-u2f]: https://github.com/QubesOS/qubes-app-u2f/commit/c3e581b080c4315a3d311bdc4d5ac873cfcfa796
[c-qubes-app-yubikey]: https://github.com/QubesOS/qubes-app-yubikey/commit/d823c88352a2c6be8dbbb4fc3996d1043e8a1db9
[c-qubes-core-admin-addon-whonix]: https://github.com/QubesOS/qubes-core-admin-addon-whonix/commit/cc2b3689c8e0b1f7776dd377043887e4b9302dff
[c-qubes-core-admin-linux]: https://github.com/QubesOS/qubes-core-admin-linux/commit/3cddca7df6b8223894f446ce1b2b159c8a1eddfd
[c-qubes-core-agent-linux]: https://github.com/QubesOS/qubes-core-agent-linux/commit/b7b82087aaf33042bae818978a7606c12079c11d
[c-qubes-core-agent-windows]: https://github.com/QubesOS/qubes-core-agent-windows/commit/02d51a15f681ffc9207e2c02d823126c672c105d
[c-qubes-core-qubesdb]: https://github.com/QubesOS/qubes-core-qubesdb/commit/f018c1646439f1c1ae9a655798e87d6211ca864f
[c-qubes-core-vchan-socket]: https://github.com/QubesOS/qubes-core-vchan-socket/commit/e1da6dacf19056bfd4be4ecc43521bcba14e206d
[c-qubes-core-vchan-xen]: https://github.com/QubesOS/qubes-core-vchan-xen/commit/866285adb87896e3e25d97c5865e3fef1ec73689
[c-qubes-desktop-linux-common]: https://github.com/QubesOS/qubes-desktop-linux-common/commit/992d022cd39bc4523d67d62d52f2f4374b6ff0e1
[c-qubes-desktop-linux-i3-settings-qubes]: https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/commit/7eb0a20abfa89356c1dba05ca9576e9ac64811cf
[c-qubes-desktop-linux-manager]: https://github.com/QubesOS/qubes-desktop-linux-manager/commit/29328b587ebcd80ad524d02ff3253600e35747ee
[c-qubes-desktop-linux-menu]: https://github.com/QubesOS/qubes-desktop-linux-menu/commit/2b378998d238015081400da2551c386b561b22a7
[c-qubes-fwupd]: https://github.com/QubesOS/qubes-fwupd/commit/6029cc32f93ce0031c886dd0c4478e65bf4a2e24
[c-qubes-gui-agent-linux]: https://github.com/QubesOS/qubes-gui-agent-linux/commit/da90c4ff73e9db5f6a25971af29737cce039d149
[c-qubes-gui-agent-windows]: https://github.com/QubesOS/qubes-gui-agent-windows/commit/e32cf3a072f760793d6d1440830a6216ca95faf8
[c-qubes-gui-agent-xen-hvm-stubdom]: https://github.com/QubesOS/qubes-gui-agent-xen-hvm-stubdom/commit/9c7c0302c40b8c1c31accabe66fc40bff443996f
[c-qubes-gui-common]: https://github.com/QubesOS/qubes-gui-common/commit/f8237f662f1b8dd66388bad6616b5764be705a14
[c-qubes-installer-qubes-os-windows-tools]: https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/commit/90dcb223b225c55175b44704f8c3fd0deaefa582
[c-qubes-linux-utils]: https://github.com/QubesOS/qubes-linux-utils/commit/fc2391371f38e23cd996822fb6950a18a0a311db
[c-qubes-lvm2]: https://github.com/QubesOS/qubes-lvm2/commit/71e3c838dfdd5c344e0d60a99a037ae571d5d418
[c-qubes-manager]: https://github.com/QubesOS/qubes-manager/commit/a12e503d527ddbf4d9214bf6b39f5b1d9ec801d9
[c-qubes-mgmt-salt]: https://github.com/QubesOS/qubes-mgmt-salt/commit/f3619c8a669cc76961f551fae64ed618b0d6e4bb
[c-qubes-mgmt-salt-base]: https://github.com/QubesOS/qubes-mgmt-salt-base/commit/1e7a3401260365e2943b072875a7d4ef9e3d8252
[c-qubes-mgmt-salt-base-topd]: https://github.com/QubesOS/qubes-mgmt-salt-base-topd/commit/2faac0e0b4a00604f9bc3098b2f1b2b2dc9b4246
[c-qubes-mgmt-salt-dom0-qvm]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-qvm/commit/763d186277bb74a7e5d1c6bcfbf1e7ca39400591
[c-qubes-mgmt-salt-dom0-update]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-update/commit/320420b88ee3da50b62e37408c65cb2aa8135a1b
[c-qubes-mgmt-salt-dom0-virtual-machines]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/commit/e0836d5424d984fa4e3ba69509889efd44bb7dfe
[c-qubes-rpm-oxide]: https://github.com/QubesOS/qubes-rpm-oxide/commit/7d453a288966e12e0fd174be0f2208efc1c2bb6b
[c-qubes-vmm-xen-stubdom-legacy]: https://github.com/QubesOS/qubes-vmm-xen-stubdom-legacy/commit/63ae2dadc418c53239ad7e1bb928a25f92866846
[c-qubes-vmm-xen-stubdom-linux]: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/commit/33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8
[c-qubes-windows-utils]: https://github.com/QubesOS/qubes-windows-utils/commit/4bc6bebc827efdca5b97f9136152ad97ba0bd731
[c-qvm-create-windows-qube]: https://github.com/QubesOS/qvm-create-windows-qube/commit/03920d6662f483569819071e4b70e6d89f3eb322
[c-whonix-whonix-firewall]: https://github.com/Whonix/whonix-firewall/commit/919cbd6973baddadbe5de26a5b292d3c031c22db
[c579]: https://github.com/QubesOS/qubes-core-admin-client/pull/579
[g209]: https://github.com/QubesOS/qubes-gui-daemon/pull/209
[i11423]: https://github.com/QubesOS/qubes-issues/issues/11423
[i11497]: https://github.com/QubesOS/qubes-issues/issues/11497
[i11502]: https://github.com/QubesOS/qubes-issues/issues/11502
[i11503]: https://github.com/QubesOS/qubes-issues/issues/11503
[i11504]: https://github.com/QubesOS/qubes-issues/issues/11504
[i11505]: https://github.com/QubesOS/qubes-issues/issues/11505
[i11506]: https://github.com/QubesOS/qubes-issues/issues/11506
[i11507]: https://github.com/QubesOS/qubes-issues/issues/11507
[i11508]: https://github.com/QubesOS/qubes-issues/issues/11508
[i11509]: https://github.com/QubesOS/qubes-issues/issues/11509
[i11510]: https://github.com/QubesOS/qubes-issues/issues/11510
[i11511]: https://github.com/QubesOS/qubes-issues/issues/11511
[i11512]: https://github.com/QubesOS/qubes-issues/issues/11512
[i11513]: https://github.com/QubesOS/qubes-issues/issues/11513
[i11514]: https://github.com/QubesOS/qubes-issues/issues/11514
[i11515]: https://github.com/QubesOS/qubes-issues/issues/11515
[i11516]: https://github.com/QubesOS/qubes-issues/issues/11516
[i1962]: https://github.com/QubesOS/qubes-issues/issues/1962
[k5]: https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/5
[m247]: https://github.com/mirage/qubes-mirage-firewall/issues/247
[p11503]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/68f70b190d16cbca801e9659037fa84efce5d73a/proofs/QubesOS__qubes-desktop-linux-xfce4-xfwm4__keep-vm-frames-on-screen-20261228
[p11504]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/657498e96429988827d7de7d2240e65d32cdf5c9/proofs/QubesOS__qubes-core-qrexec__stubdom-dm-policy-match-20261228
[p11505]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/1685fea8c7205f18674d7356ab54e134a2a22dd5/proofs/QubesOS__qubes-desktop-linux-xfce4-xfwm4__terminate-dialog-watch-uaf-20261228
[p11506]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7af0df4b7f497e9030a0324dd80e9663dd55b08b/proofs/QubesOS__qubes-desktop-linux-xfce4-xfwm4__alt-tab-cycle-uaf-20261228
[p11507]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c0ea35af97471454c7da06e8811adaa4e3aa8ad0/proofs/QubesOS__qubes-video-companion__webcam-detach-policy-window-20261228
[p11508]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/9ca2dab0059a0ed5d2769f105f1c2b9619d981bd/proofs/QubesOS__qubes-gui-daemon__keymap-notify-keystroke-leak-20261228
[p11509]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/9297eccb1914ad5bfba6088893fed6b9651e717d/proofs/QubesOS__qubes-core-admin-client__device-protocol-quote-injection-20261228
[p11510]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/abf593227a5521ed8db42e3a196a142cf23cb1f1/proofs/QubesOS__qubes-builderv2-github__updates-status-author-20261228
[p11511]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/8e7425bbe6a8b552d13bedc33b62531e4255eb51/proofs/QubesOS__qubes-builderv2__sign-deb-changes-eval-20261228
[panaconda]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/3cf70c3a5a1678bf9c5aa1ae02a7b02320581b24/proofs/QubesOS__qubes-anaconda__diskroot-checkisomd5-20261228
[plibxl]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c2016de11f8c9cb8ee73ed14a9af72a292941526/proofs/xen__libxl__qmp-double-cb-and-pci-stubdom-rollback-20261228
[pm247]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/e30c083bf3c3dc21b082d0128c2f72a248200db2/proofs/mirage__qubes-mirage-firewall__pre-rule-icmp-cross-client-20261228
[pwin]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/281a312c0ce41a51aee9415055a1ecc0f79322b7/proofs/xen__win-pvdrivers__xeniface-xenvif-grant-revoke-20261228
[pv-qubes-vhost-frontend]: https://github.com/QubesOS/qubes-vhost-frontend/commit/66b7e6dffc3abca4d7321334bbc95d9fc26798b5
[pv-qubes-virtgpu-host]: https://github.com/QubesOS/qubes-virtgpu-host/commit/4a3912078bbf549167dd008ff45c926da1ebceea
[pv-qubes-wl-cross-domain-proxy]: https://github.com/QubesOS/qubes-wl-cross-domain-proxy/commit/8824e1e575bf994f1a31eefea918122cd64338f7
[q276]: https://github.com/QubesOS/qubes-core-qrexec/pull/276
[v53]: https://github.com/QubesOS/qubes-video-companion/pull/53
[x26]: https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/26
[x27]: https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/27
[x28]: https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/28

## Disclosure

Written with AI assistance: Gemini 4 Carbon and Neon audited, triaged and reviewed, Claude Sonnet 5.6/5.5 wrote patches and texts, GPT 6.3 Astra and Opus 5.5 reviewed patches, Neon reviewed this page, no hand check.
