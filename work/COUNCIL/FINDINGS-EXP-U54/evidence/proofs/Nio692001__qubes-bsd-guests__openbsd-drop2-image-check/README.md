# OpenBSD template, tester drop 2: the image and the source, read without booting

Tester drop 2 of the community OpenBSD 8.0 template still ships its base system without OpenBSD's patches. Its root image records no installed patch, and its libc still has the resolver bound that erratum 015 lowers. OpenBSD's nine patch archives outside the kernel install 66 regular files, and none of them is in the image in the form that the archive has. The drop 2 source adds no `syspatch` step to the image build.

Everything on this page was read from the downloaded package and the published source on a Linux host. Drop 2 was not installed on a Qubes OS system and not booted. The live results of the audit are from [drop 1](../../docs/audits/openbsd-drop1-2026-12-14.md).

## Setup

| | |
|---|---|
| Release | [`openbsd-drop2`](https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop2) of `Nio692001/qubes-bsd-guests`, one commit after drop 1 |
| Source | commit `7824c4da`, the head of `main` and the tag |
| Package | `qubes-template-openbsd-8-8.0.2-1`, built on 15 December 2026 at 00:02 UTC, full hash below |
| Inside the image | the OpenBSD 8.0 base system, the Xen kernel package <public-ip>, the Qubes agent 0.1.6.20 and the GUI agent 0.1.0.12 |
| Host | Ubuntu 24.04 with The Sleuth Kit 4.12.1, RPM 4.18.2, GnuPG 2.4.4 and GNU objdump 2.42; versions in [drop2-00-tools.log](logs/drop2-00-tools.log) |

```text
commit   7824c4da4eaa4ec72137f46003bce1b0fcde88e0
sha256   c72c80da073f683843b7efb3fff7e4b983e866f044cc8b1d1918f95b1289fde8  qubes-template-openbsd-8-8.0.2-1.noarch.rpm
sha256   6239d2b99e6a1446dc858b52eef170ad87c926ff499da58d80579038ee7fd406  root.img
```

No Qubes OS system was used, so KSM and timing play no part here. The image was never mounted: the file listing comes from `fls` and the files from `tsk_recover`.

## How to reproduce

The four scripts in `scripts/` download the release and OpenBSD's patch archives, about 670 MB in all, and unpack the image into a work directory. The first one deletes and recreates six subdirectories of that directory on every run: `assets`, `gnupg`, `rpmdb`, `pkg`, `img` and `root`. The third saves the release notes it fetches there, and the fourth keeps the patch archives in `syspatch`. They install nothing and boot nothing. A run needs about 8 GB of free space, The Sleuth Kit, RPM, GnuPG, curl, GNU tar, cpio, binutils, git, Python 3 and the Python `cryptography` package.

Run them from the `scripts/` folder, with absolute paths for the clone and the work directory:

```sh
git clone https://github.com/Nio692001/qubes-bsd-guests /path/to/qubes-bsd-guests
cd scripts
bash drop2-01-fetch-and-extract.sh /path/to/work
bash drop2-02-image-check.sh /path/to/work
bash drop2-03-source-check.sh /path/to/qubes-bsd-guests /path/to/work
python3 drop2-04-errata-check.py /path/to/work
```

The first script checks the release key against the fingerprint the project posted, verifies the signed checksum list and the package signature. It does not stop on a failed check, so read its `RELEASE KEY`, `CHECKSUM LIST` and `rc=` lines. In the logged run every check passed.

## The release

From [drop2-01-fetch-and-extract.log](logs/drop2-01-fetch-and-extract.log): the primary fingerprint of the release key is the one that the project published. The clear-signed checksum list verifies, and its signed text equals the plain file. The package matches its line in that list, and its signature is `OK` against a database that holds only the release key. The package has no scriptlet. It holds one directory and six files, four of which are the same template configuration and menu lists as in drop 1:

```text
virt-mode=hvm
kernel=
qrexec=1
gui=1
```

The release notes, saved in full in [drop2-03-source-check.log](logs/drop2-03-source-check.log), list OpenBSD as "8.0, errata up to 035" and tell drop 1 testers to run `qvm-template upgrade openbsd-8`. They describe fixes for four tester reports from the forum, one of them not yet confirmed by its reporter, and for the project's own two security findings.

## What the image shows, finding by finding

The findings are numbered as in the [audit notes](../../docs/audits/openbsd-drop1-2026-12-14.md). The log is [drop2-02-image-check.log](logs/drop2-02-image-check.log) unless a row names another one.

| # | Drop 1 finding | In the drop 2 image |
|---|---|---|
| 1 | No OpenBSD base patch installed | Unchanged. `/var/syspatch` has no entry, and the 785 regular files in the base program and library directories are dated 7 October 2026, as in drop 1. libc, zlib, libXpm, libX11 and Xorg have the hashes they had in drop 1 as shipped. The resolver bound is `0x402` in libc and in both static helpers that carry the function. The branch before `inflate_fast` in zlib is `jb`, as in the unpatched library. |
| 2 | The update check needs a service key of `1` | Unchanged. The rc script tests the key for `1` on line 13, and the late-start script on line 23. |
| 3 | SSH listens, the packet filter passes inbound connections | Changed in part. `sshd_flags=` is set, so the daemon would start at boot, and `sshd_config` sets no listen address. `pf.conf` is still OpenBSD's stock rule set, as in drop 1. It would pass inbound IPv4, except TCP to ports 6000 to 6010 on interfaces other than loopback. By the source, an app qube that gets no IPv6 address from dom0 would now drop inbound IPv6 on its uplink, apart from some ICMPv6 messages, as the list of source changes below says. The image holds no host key and no authorized key, and the three accounts with a login shell have locked password fields. |
| 4 | The repository file is enabled | Unchanged. The source and the project site serve `enabled=1` and `gpgcheck=1` (source-check log). The package repository of the agent inside the image stays off (`url=`). |
| 5 | First start can time out; `qvm-copy` as the user needs a service | Changed in part. By the release notes, user calls through `doas` are now on by default in app qubes, and not in templates or net qubes. The setup script treats an absent service key as on (its line 8 and lines 53 to 55). Before that, it [checks](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-user-calls-setup#L40-L50) that the qube provides no network and is an app qube or a disposable with a GUI. Whether the first start fits dom0's limit was not tested, because nothing was installed. |
| 6 | Net qube code in the template, documents say it is not in the drop | Changed in part. The net qube programs are in the image. `rc.local` starts the net qube script after the network setup script, and the feature script still announces `qubes-firewall=1` when the net qube script and the firewall agent are installed. `docs/PARITY.md` still says "Not in drop 2" for the role and for firewall enforcement. The firewall agent grew from 7,750 to 9,073 bytes, and its header comment says that rules under a client's IPv6 address are now applied. None of this was run. |
| 7 | USB driver could complete a transfer twice | Unchanged in the source: `git diff` between the tags shows no change to the driver or to its patch (source-check log). The new kernel binary was not disassembled. |
| 8 | Three scripts differ from the source, build leftovers | Changed in part. The three scripts are now part of the agent package in the source, and all 53 files of that package recovered from the image are identical to the source. The 54th is empty in both. These leftovers remain: the two older kernels, the unused fork server, the deleted helper directory and the build name in `/etc/myname`. A mail file for root of 3,841 bytes is there too, and its contents were not read. The listing also has two deleted backup directories under `/var/backups`. The log does not show whether the deleted entry of the service file in `/etc/qubes-rpc` remains. The pattern in the script ends at the file name, and the listing adds `(deleted)` after the name of a deleted entry. The recovered text files under `/etc` and `/usr/local` no longer name the old helper path. |

The kernel is new. The kernel that boots and its copy in the kernel package have the hash `4b9954b4...8633`. The build record of the package and the `SERIES` file of the drop 2 source both name that hash. The build record lists 36 patches, up from 33 in drop 1. Both records name 26 kernel errata, from `001_ppp` to `035_pfafto`. The kernel binary was not checked against that list. The image still boots `/bsd.xen` by `/etc/boot.conf`.

Two more things changed. The static helper `qubes-set-monitor-layout` has a new hash in drop 2 and still contains the resolver function with the `0x402` bound. The first line of `/etc/profile` is now a comment saying that in a template the package tools reach the mirrors through the updates proxy. The release notes announce that as the fix for the `pkg_add -u` reports. The script searched the file for that comment only, so the rest of the profile was not examined.

## The nine patch archives against the image

The fourth script downloads OpenBSD's signed hash list and the nine archives for the errata outside the kernel ([drop2-04-errata-check.log](logs/drop2-04-errata-check.log)). The list verifies with `/etc/signify/openbsd-80-syspatch.pub` taken from the image itself, the key that `syspatch` in the qube would use. Every archive matches the list. Then each regular file in the archives is hashed and compared with the same path in the image:

| Erratum | Files in the archive | Same as the archive | Differ | Not in the image |
|---|---|---|---|---|
| `002_nsd` | 5 | 0 | 4 | 1 |
| `005_dbupdate` | 4 | 0 | 1 | 3 |
| `006_isakmpd` | 3 | 0 | 1 | 2 |
| `007_xlibs` | 12 | 0 | 11 | 1 |
| `010_xserver` | 11 | 0 | 10 | 1 |
| `011_zlib` | 4 | 0 | 1 | 3 |
| `013_libressl` | 4 | 0 | 1 | 3 |
| `015_libcasr` | 18 | 0 | 15 | 3 |
| `020_xfontlibs` | 5 | 0 | 4 | 1 |

The 18 files that are not in the image are nine patch signature files under `/var/syspatch`, six static libraries, two manual pages and the `dbupdate` program. A hash that differs shows that the image does not hold the file from the archive. It does not by itself show what the copy in the image lacks. For the resolver and zlib, the disassembly in the table above shows that. Links in the archives were listed and not compared.

## What changed in the source

[drop2-03-source-check.log](logs/drop2-03-source-check.log) compares the two tags. 82 files changed. For the files that the findings are about:

- The image build recipe has no line with `syspatch` at either tag.
- The four update scripts that the workaround of the advisory uses changed in one comment line each.
- The two scripts that test the update-check key changed in one comment line each.
- The user-calls setup script changed its default, as the table says.
- The network setup script that every qube runs was rewritten. When dom0 gives an app qube no IPv6 address ([lines 145 to 154](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/sbin/qubes-setup-network#L145-L154)), the script loads [extra packet filter rules](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/usr/local/sbin/qubes-setup-network#L53-L71) that drop inbound IPv6 on the uplink. The rules still let neighbor discovery, router advertisements, echo replies and ICMPv6 errors in, and they keep the stock IPv4 rules in place. The script leaves the packet filter alone when the net qube ruleset file `/var/run/qubes-pf.conf` exists and is not empty. None of this was run.
- The net qube programs moved into the agent package, and the firewall agent and the net qube script grew.
- The USB driver and its kernel patch did not change.
- The repository file still has `enabled=1` and `gpgcheck=1`, in the source and on the project's site.

The tester guide of drop 2 has a section "How updates work in this drop". It says that OpenBSD errata come through `syspatch` in the template, run from the Qubes Update tool or a login shell. No numbered step of the guide runs it. Its known issues still say that X and its libraries "are only updated with a new template package".

## What was not tested

- Nothing was installed, started or updated. Whether the template's update service installs the patches in drop 2 as it did in drop 1 was not tested.
- The kernel binary was not compared with the errata list in its build record.
- The three static GUI helpers were not checked for X library code.
- The keys under `/etc/signify` were not compared with an independent copy from OpenBSD. All 36 file names there start with `openbsd-`.
- The release notes were read from GitHub's release feed, because the API refused the anonymous request that the script tries first. The log records both.

## Files

| File | What it holds |
|---|---|
| [drop2-00-tools.log](logs/drop2-00-tools.log) | tool versions and the date of the run |
| [drop2-01-fetch-and-extract.log](logs/drop2-01-fetch-and-extract.log) | downloads, key fingerprint, checksum list, package signature and header, image hashes, partitions, recovery |
| [drop2-02-image-check.log](logs/drop2-02-image-check.log) | the image, finding by finding |
| [drop2-03-source-check.log](logs/drop2-03-source-check.log) | the source between the tags, the release notes, the tester guide, the agent package against the image |
| [drop2-04-errata-check.log](logs/drop2-04-errata-check.log) | the signed list, the nine archives and every file comparison |
| `scripts/` | the four scripts, as they ran |

The logs are as the scripts printed them. They show selected commands with their results, and the scripts hold the exact commands.

Models used: drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, text by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
