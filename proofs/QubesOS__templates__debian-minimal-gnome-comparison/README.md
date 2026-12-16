# Debian, GNOME and minimal templates compared with Fedora 44 Xfce

The Debian and Fedora agent packages share 86 scripts whose interpreter lines differ, and every other text file they share is identical. But the templates confine the Qubes tools differently. Fedora 44 Xfce confines the receiver of copied files with SELinux. The Debian 13 Xfce and GNOME templates load AppArmor, but no profile for a Qubes tool. Neither minimal template runs SELinux or AppArmor.

The comparison found no security issue. Two differences turned out to be low-priority bugs, and each has its own record: [file names that only a Debian qube accepts](../QubesOS__qubes-linux-utils__debian13-file-name-allowlist/README.md) and [a network setting that only Debian templates get](../QubesOS__qubes-core-agent-linux__drop-unsolicited-na-debian-only/README.md).

## What was compared

| Template | State | `qubes-core-agent` |
|---|---|---|
| `fedora-44-xfce` | image of the test system, updated by earlier tests | 4.3.48-1.fc44 |
| `debian-13-xfce` | image of the test system, updated by earlier tests | 4.3.48-1+deb13u1 |
| `debian-13` (GNOME) | version 4.3.0-202607181304, as downloaded | 4.3.46-1+deb13u1 |
| `debian-13-minimal` | version 4.3.0-202607181310, as downloaded | 4.3.46-1+deb13u1 |
| `fedora-44-minimal` | version 4.3.0-202607140136, as downloaded | 4.3.46-1.fc44 |

A script ran as root in each template and recorded its packages, units, Qubes RPC services with checksums, access control state, privilege rules, listening sockets, setuid files, kernel settings and repositories. A second script asked for the registered default handler of 34 file names and five URL schemes. The results are in [`inventory/`](inventory/), one folder per template. The full list of unit files is empty for `debian-13` and `fedora-44-minimal`, but their running and failed units were recorded. This run also updated `fedora-44-xfce` after recording it, but the template stopped answering before a second recording was saved, so the inventory here is the one from before that update.

The templates ran on Qubes OS 4.3.2 in a virtual machine (dom0 `qubes-core-dom0` 4.3.53, Xen 4.19.6-7, qube kernel 6.18.64-1.qubes.fc41). KSM was on at the host of that virtual machine. The copy test in "The receiver of copied files" ran on Qubes OS 4.3.2 on bare metal with KSM off. Apart from the inconclusive traffic test, the start times it reports and the steps that timed out, no result on this page depends on timing. None depends on memory accounting.

The two Xfce templates had been updated and used by earlier tests. Their repository settings are not those of a fresh install: the Qubes security-testing repository is enabled in `debian-13-xfce`, and the RPM Fusion and Chrome repositories in `fedora-44-xfce`.

## Differences

| | `fedora-44-xfce` | `debian-13-xfce` | `debian-13` | `debian-13-minimal` | `fedora-44-minimal` |
|---|---|---|---|---|---|
| Mandatory access control | SELinux, enforcing | AppArmor, 16 profiles enforcing | AppArmor, 21 profiles enforcing | none | none |
| Passwordless root | yes | yes | yes | no | no |
| nftables | 1.1.6 | 1.1.3 | 1.1.3 | 1.1.3 | not installed |
| `iptables` command | yes, on nftables | no | no | no | no |
| Qubes firewall and network units | installed | installed | installed | not installed | not installed |
| Listening sockets | 5, on loopback | 1, on loopback | 1, on loopback | 1, on loopback | not recorded |
| `kernel.yama.ptrace_scope` | 0 | 1 | 1 | 1 | not recorded |
| `fs.suid_dumpable` | 2 | 0 | 0 | 0 | not recorded |
| setuid or setgid files | 26 | 25 | 26 | 17 | 20 |
| Entries in `/etc/qubes-rpc` | 49 | 46 | 46 | 36 | 36 |

Notes on the rows:

- The Debian 13 Xfce and GNOME templates have no AppArmor profile for a Qubes tool. The 16 and 21 profiles belong to programs of the distribution, such as the manual viewer, the print service and the document viewer.
- `fedora-44-minimal` has the SELinux policy packages, but SELinux is off there. Its kernel command line lacks the `selinux=1` parameter, and the status command reports SELinux as disabled.
- The socket in every Debian template is the updates proxy on 127.0.0.1 port 8082, held by systemd. `fedora-44-xfce` has that one and four of `systemd-resolved`.
- `fedora-44-minimal` has neither the ss nor the sysctl command, so the script recorded no sockets there and `NA` for each kernel setting.
- The entries are the service files and links under that directory. The Debian 13 Xfce and GNOME templates have the same 46, and the two minimal templates the same 36. The three entries that only `fedora-44-xfce` has are menu services:
  - `qubes.SyncAppMenus`
  - `qubes.UpdateAppMenusFor`
  - `qubes.RemoveAppMenusFor`
- The account `user` has an empty password in the `debian-13-xfce` image and a locked one in the four other templates. That image had been used by earlier tests, so a fresh template may differ. The account has passwordless root there in any case.

[`difference-tables.generated.md`](difference-tables.generated.md) is the table the comparison script wrote. It has more rows, among them the installed Qubes packages per template. For `fedora-44-minimal` it prints 0 listening sockets because the socket list there is empty, so the true number is unknown.

### Redirect settings in a firewall qube

Two firewall qubes built the same way, one from each Xfce template, differ in their ICMP redirect settings. The comparison is [`walk-diff.txt`](../QubesOS__templates__debian13-reruns/logs/net/walk-diff.txt) in the record of the Debian reruns.

| Setting | Fedora 44 | Debian 13 |
|---|---|---|
| IPv4 `send_redirects` (`all`, `default`, `eth0`) | 0 | 1 |
| IPv4 `accept_redirects` (`default`, `eth0`) | 0 | 1 |
| IPv4 `accept_redirects` (`all`) | 0 | 0 |
| IPv6 `accept_redirects` (`all`, `default`, `eth0`) | 0 | 1 |

`fedora-44-xfce` has a file `/usr/lib/sysctl.d/50-libreswan.conf` that the Debian templates don't have. It is probably the source of the Fedora values. The inventory lists the file and not its content.

No test sent a redirect. Going by the kernel documentation, a qube that forwards IPv4 accepts a redirect only if the setting is on for `all` and for the interface, and `all` is 0 in both. The Qubes packages set redirects only in a file that is off by default, `81-qubes.conf.optional`, which both distributions ship.

## The package files

A script unpacked the published `qubes-core-agent` packages, version 4.3.48, and compared them file by file: nine packages for Debian 13 and ten for Fedora 44. On that day the Debian packages of this version were in the security-testing repository and the Fedora packages in the stable one. Before it compares, the script gives one name to each directory that the two distributions name differently, such as the merged `/usr` directories and the two Python module directories. It leaves out Python bytecode caches and build-ID links.

| | Paths |
|---|---|
| in the Debian packages | 413 |
| in the Fedora packages | 388 |
| in both | 366 |
| identical | 267 |
| text files that differ in their first line only | 86 |
| text files that differ beyond the first line | 0 |
| compiled programs and compressed manual pages that differ | 12 |
| a symbolic link on one side, or links with different targets | 1 |

The 86 first lines are interpreter lines. In 81 of them the path differs, for example `#!/bin/sh` on Debian and `#!/usr/bin/sh` on Fedora. In the other 5 only a space after `#!` differs. So every script that both distributions ship has the same body.

The 47 paths that only the Debian packages have are mostly APT configuration, keyrings, documentation and file manager actions. One of them is `/etc/sysctl.d/80-qubes.conf`, the file behind the second bug named above. The 22 paths that only the Fedora packages have include the three SELinux policy modules, the units that relabel the file systems, and DNF configuration.

The Debian 12 template was not installed. As a stand-in, the Qubes package repositories for Debian 12 and Debian 13 were compared. Of 133 packages that both have, 131 have the same upstream version, among them the agent, qrexec, the GUI agent and `qubes-utils`. 122 of them also have the same packaging revision. The nine Salt packages differ only in that revision, and `xfwm4` and its debug package differ upstream (4.18.0 and 4.20.0). Six notification packages exist only for Debian 13. The log calls the 122 "same upstream version", because its script removes only the Debian release suffix before it compares.

Both comparisons ran on 14 December 2026 at 20:11 UTC. Their scripts and outputs are in [`package-comparison/`](package-comparison/).

## The receiver of copied files

A qube received a 400 MB file with `qvm-copy-to-vm` while the test read the security label of the receiving process.

| Receiving qube | `qfile-unpacker` runs as | The received file is labeled |
|---|---|---|
| Fedora 44 Xfce | SELinux type `qubes_qfile_unpacker_t` | SELinux type `qubes_unpacked_file_t` |
| Debian 13 Xfce, current packages | `unconfined` | not at all |

This is a difference in defense in depth. It is not a vulnerability by itself, and no attack on the receiver was tried. A flaw in the receiver would meet one more barrier on Fedora than on Debian.

## Default handlers for files from other qubes

`qvm-open-in-vm` hands a received file to the default handler of the target qube. The table shows the defaults that gio reports for the types that matter most. The inventories also record the answer of `xdg-mime`, which differs for some of these files:

| File | `fedora-44-xfce` | `debian-13-xfce` | `debian-13` | `fedora-44-minimal` |
|---|---|---|---|---|
| `.desktop`, `.DESKTOP`, `.kdelnk` | panel launcher handler | panel launcher handler | GNOME Text Editor | `qvm-open-in-dvm` |
| `.theme` | panel launcher handler | panel launcher handler | GNOME Text Editor | `qvm-open-in-dvm` |
| `.sh` | geany | vim | GNOME Text Editor | `qvm-open-in-dvm` |
| `.flatpakref` | geany | mousepad | GNOME Text Editor | `qvm-open-in-dvm` |
| `.deb`, `.rpm` | xarchiver | xarchiver | GNOME Software | none |
| `.iso`, `.AppImage` | xarchiver | xarchiver | disk image mounter | none |
| `.pdf` | atril | atril | LibreOffice Draw | `qvm-open-in-dvm` |

In the two Xfce templates, the panel launcher handler is the one behind an earlier result of this tracker, a desktop entry that runs its command. The [reruns on Debian 13](../QubesOS__templates__debian13-reruns/README.md) show it live for both. In the GNOME template the registered handler for a desktop entry is a text editor, which would show the file and not run it.

These are registrations, read without a desktop session. They are not live opens. `debian-13-minimal` has no `gio`, so its column is missing. `xdg-mime` there reports `qvm-open-in-dvm` for HTML files and web links, among others, and no handler for a desktop entry.

## Minimal templates as a firewall qube

The [documentation for minimal templates](https://doc.qubes-os.org/en/latest/user/templates/minimal-templates.html) names `qubes-core-agent-networking` as the package a firewall qube needs, plus `iproute` on Fedora. A clone of each minimal template got those packages, and a firewall qube was started from it.

In both, the Qubes firewall, iptables and network services were active, forwarding was on, and the five nftables tables of Qubes existed. So the documented package set is enough for the services to start.

The traffic part of this test is inconclusive. The uplink qube captured no packet at all, not even the allowed ones, so the capture says nothing about filtering. The run notes call the test system CPU-starved at that time, and the firewall qube needed 186 seconds to start from the Debian clone and 99 seconds from the Fedora clone.

A bare-metal test on 15 December 2026 captured the traffic. In normal use every allowed flow arrived and no forbidden packet did, and two known failure cases leaked as they do on the full templates. It has [a record of its own](../QubesOS__qubes-core-agent-linux__minimal-template-firewall-qubes/README.md).

## Not covered

- `fedora-44-gnome` never finished installing, and `debian-12-xfce` was not installed.
- Updated versions of the three downloaded templates. Their inventories describe them as installed, with agent 4.3.46.
- Live opens of files in the GNOME and the minimal templates. In `debian-13-minimal` the session check timed out, and the log ends after the first file.
- The Whonix and Kicksecure templates.

## Added on 15 December 2026: Whonix 18, Debian 12 and Fedora 44 GNOME

A later audit reused the scripts on four more templates and tested desktop entries live in a Whonix 18 workstation qube. It found no new bug or security issue.

| Template | Version | `qubes-core-agent` | Recorded on |
|---|---|---|---|
| `whonix-gateway-18` | 4.3.0-202607021547 | 4.3.46-1+deb13u1 | Qubes OS 4.3.2 in a virtual machine, KSM on at its host |
| `whonix-workstation-18` | 4.3.0-202607021744 | 4.3.46-1+deb13u1 | the same |
| `debian-12-xfce` | 4.3.0-202512180024 | 4.3.37-1+deb12u1 | Qubes OS 4.3.2 on bare metal, KSM off |
| `fedora-44-gnome` | 4.3.0-202607140136 | 4.3.46-1.fc44 | the same |

The templates were recorded as installed, before any update.

- AppArmor enforces 28 profiles on the Whonix 18 gateway template and 26 on the workstation template. No Qubes tool has a profile there either, so the receiver of copied files runs unconfined, as on Debian 13. Both templates have 10 setuid and setgid files and `ptrace_scope` 3. Only members of the sysmaint group can run sudo there.
- The file-name table of both Whonix 18 templates has 116,248 code points, the larger table of Debian 13. So the [file-name bug](../QubesOS__qubes-linux-utils__debian13-file-name-allowlist/README.md) applies to them too. `debian-12-xfce` and `fedora-44-gnome` have the smaller table with 115,608 code points, like Fedora 44.
- Both Whonix 18 templates and `debian-12-xfce` install `/etc/sysctl.d/80-qubes.conf`. A Whonix 18 workstation qube had the IPv6 option `drop_unsolicited_na` set to 1. `fedora-44-gnome` lacks the file, like the other Fedora templates in the [network setting record](../QubesOS__qubes-core-agent-linux__drop-unsolicited-na-debian-only/README.md).
- `fedora-44-gnome` runs SELinux in enforcing mode and ships Flatpak 1.18.0 and GNOME Software 50.3, with the same third-party repository files as `fedora-44-xfce`.

In a Whonix 18 workstation qube, `qubes-open` handed three desktop entries to FeatherPad, a text editor. The extensions were .desktop, .DESKTOP and .kdelnk. It sent a file ending in .theme to a disposable. None of the four files ran its command. The audit's second run repeated the `.desktop` case in a qube of its own, with the same result ([`postchecks.txt`](../Whonix__qubes-whonix__uplink-without-firewall/logs/postchecks.txt)). Neither run had a display. FeatherPad didn't start, but handler selection doesn't require a display. So the result of [the desktop entry record](../QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md) on Xfce templates doesn't carry over to Whonix 18 workstations.

The four new template folders are in [`inventory/`](inventory/), each with its handler and code-point file beside it. The table script wrote the [nine-template table](difference-tables-nine-templates.generated.md). The open checks and settings of the workstation qube are in [`logs/whonix-18/`](logs/whonix-18/). That qube is named `workstation` there, and the short tag of these runs reads `tst`.

## Names in the logs

The test qubes had unique names on test systems that other tests share. The logs show them with the prefix `test-`.

| Name in the logs | Role |
|---|---|
| `test-cpsrc`, `test-cpdst` | sending and receiving qube of the copy test |
| `test-d13x` | clone of the Debian 13 Xfce template with the current packages |
| `test-d13min-fw`, `test-f44min-fw` | clones of the two minimal templates with the networking package |
| `test-fwmin`, `test-up`, `test-cd` | firewall qube, uplink qube and client of the firewall test |
| `test-dst` | target qube of the attempt to open files in `debian-13-minimal` |
| `bare-metal-host`, `nested-qubes` | two other test systems that the notes mention |

In file names and test names, a short tag reads `tst` now. Host names and work directories were replaced in the same way. Nothing else was changed. `logs/install-templates.excerpt.txt` holds only the lines of the install log that name a template. The log of the copy test is one section of a longer run log.

The run notes also name qubes and tags of sibling runs, for example `test-usrc` of the [file-name record](../QubesOS__qubes-linux-utils__debian13-file-name-allowlist/README.md) and `H1` of the [reruns record](../QubesOS__templates__debian13-reruns/README.md). `logs/minimal-firewall-check.log` ends with the cleanup list of the shared firewall script, which names qubes of the reruns record too.

## Files

- [`inventory/`](inventory/) `<template>/`: what the first script recorded, one file per topic.
- [`inventory/`](inventory/) `<template>.mime.tsv`: the registered handlers.
- [`inventory/`](inventory/) `<template>.uni.json`: the code points the template accepts in file names, used in the first record linked above.
- [`difference-tables.generated.md`](difference-tables.generated.md): the generated tables.
- [`package-comparison/`](package-comparison/): the two package comparisons with their scripts.
- [`logs/unpacker-confinement.log`](logs/unpacker-confinement.log): the copy test. Two of its lines end in the NUL byte that the kernel prints after a security label, so GitHub shows this file only as raw text.
- [`logs/minimal-firewall-check.log`](logs/minimal-firewall-check.log): the firewall qubes from the minimal templates.
- [`logs/openinvm-debian-13-minimal.log`](logs/openinvm-debian-13-minimal.log): the attempt to open files in `debian-13-minimal`.
- [`logs/`](logs/) `pipeline-*.log`: how each template was started and recorded, with the steps that timed out.
- [`logs/run-notes.log`](logs/run-notes.log): the notes of the runs.
- [`logs/install-templates.excerpt.txt`](logs/install-templates.excerpt.txt): the lines of the install log that name a template.
- [`scripts/`](scripts/): the scripts of the original runs, which recorded the templates and wrote the tables. The table script expects the working layout of those runs, which its `INV` line sets. There, what is `inventory/<template>/<file>` here sits under `fresh/<template>/tstinv/`. The handler and code-point files of a template sit beside that folder, as `fresh/<template>.mime.tsv` and `.uni.json`.

Models used: tests by Claude Opus 5.5 and Claude Fable 5.2, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5. The additions of 15 December 2026: inventories and the first open check by Gemini 4 Neon, the second open check by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
