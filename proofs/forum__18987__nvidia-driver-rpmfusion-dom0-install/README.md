# Nvidia driver guide: dom0 accepts unsigned RPM Fusion packages built in an app qube

Readers of the forum guide "Nvidia proprietary driver installation" ([topic 18987](https://forum.qubes-os.org/t/18987)) who follow its RPM Fusion section give the build qube control of dom0 without warning. The guide suggests building the drivers on Fedora, including in an app qube. Then the reader moves them to dom0, for example on a USB stick, and installs them there with `yum install`. On Qubes OS 4.3.2, dom0 installs such a file without asking for a signature: dnf5 prints one warning line and runs the install scripts of the package as root. The exact command of the guide first fails on a local repository that has no metadata outside `qubes-dom0-update`. With that repository off, the install goes through. The "Manual installation" section further down the same guide does warn about untrusted files in dom0.

This is a documentation gap, not a Qubes OS bug or a security issue under its threat model. The reader chooses to trust the files and install them in dom0. Nobody posted to the forum.

## What was shown

The test used `u30-marker`, a benign unsigned package built outside dom0. Its only install script writes one marker file (`u30-marker.spec`). It went into a fresh app qube, came into dom0 with `qvm-run --pass-io`, and was installed as the guide says. The table quotes the report written on 13 December 2026. The original logs are gone (see Records).

| Step in dom0 | Result |
|---|---|
| `qvm-run --pass-io test-build 'cat .../u30-marker-1.0-1.noarch.rpm' > from-qube.rpm` | same SHA-256 as the file that was built: `a74a5065...` |
| `rpm -K from-qube.rpm` | `digests OK`, no signature |
| `dnf5 --dump-main-config`, `rpm -E %_pkgverify_level` | `localpkg_gpgcheck = 0`, `pkg_gpgcheck = 0`, `digest` |
| `yum install -y ./from-qube.rpm` (`yum` is dnf5) | exit 1 while loading the local `qubes-dom0-cached` repository; it failed before any signature question |
| `yum install -y --disablerepo='*' ./from-qube.rpm` | exit 0; one line `Warning: skipped OpenPGP checks for 1 package from repository: @commandline`, then `Complete!` |
| `cat /var/tmp/u30-marker-scriptlet-ran` | `scriptlet ran as uid 0 at 2026-12-13T16:32:57Z` |
| Self-check (below), installed and after `yum remove` | `[u30-marker-1.0-1 ]`, then `[]` |

All Qubes and Fedora repository files in dom0 set `gpgcheck=1`. Only local files skip the check.

## Setup

Qubes OS 4.3.2 in a KVM virtual machine, KSM on at the host. dom0 with qubes-core-dom0 4.3.53, dnf5 version 5.2.17.0 and rpm 4.20.1. The build qube was a fresh app qube from fedora-44-xfce. The guide's Fedora 18 and driver 260.19 build steps weren't run. No result depends on timing or memory, so KSM doesn't affect it.

The scripts omit the lab prefix from `test-build` and replace lab host names and addresses with placeholders.

## How to reproduce

1. Build any unsigned package in a qube, for example from the spec file in this folder with `rpmbuild -bb`.
2. In dom0, pull it with `qvm-run --pass-io <qube> 'cat /home/user/<file>.rpm' > from-qube.rpm`.
3. In dom0, run `rpm -K from-qube.rpm`, then `yum install -y --disablerepo='*' ./from-qube.rpm`.
4. Expect exit 0, one `skipped OpenPGP checks` warning line, and the install scripts of the package run as root.

The plain install command of the guide fails first on the local cached repository of dom0, which has metadata only while `qubes-dom0-update` runs. A reader who follows the guide will probably disable that repository or run the install inside `qubes-dom0-update`, which is why the second run turns the repositories off.

## Check your own system

In dom0, list unsigned installed packages:

```bash
rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SIGPGP:pgpsig}\t%{RSAHEADER:pgpsig}\n' \
| awk -F'\t' '$2=="(none)" && $3=="(none)" {print $1}' | grep -v '^gpg-pubkey'
```

On the stock lab dom0 it printed nothing. Packages built outside the Qubes repositories show up here, for example the kmod and X driver packages from this guide.

If you need the proprietary driver, give the GPU to a qube ([topic 19000](https://forum.qubes-os.org/t/19000) or [topic 9515](https://forum.qubes-os.org/t/9515)) and keep dom0 on the open driver. The guide first suggests `sudo qubes-dom0-update kernel-latest`, which installs a signed Qubes package.

## The GRUB line

The same guide shows the kernel command line as one whole value: `GRUB_CMDLINE_LINUX="quiet rhgb nouveau.modeset=0 rd.driver.blacklist=nouveau video=vesa:off"`. Taken literally on a default 4.3.2 install, the generated kernel line loses the LUKS, LVM and Plymouth options, which affect booting, not isolation. It keeps `rd.qubes.hide_all_usb`, because the installer's Salt state appends that option on its own line of the GRUB defaults file. The replacement would drop that option if added manually to the first line. Only generated configurations were compared. The two generated `grub.cfg` files are in the [checks record](../forum__guides__top10-dom0-xen-policy-checks/README.md).

## Not tested

- USB transfer. The lab virtual machine has no USB controller. Mounting the stick's filesystem in dom0 adds a trust step the guide doesn't mention.
- A real NVIDIA kmod build, and booting dom0 with the proprietary driver or with the whole-value GRUB line.
- Bare metal, and a dom0 with the newest `security-testing` packages.

## Records

| File | What it is |
|---|---|
| `t7b-local-rpm.sh` | First run: the self-check, the package placed in the app qube and pulled into dom0, `rpm -K`, the dnf5 defaults, the plain `yum install` of the guide |
| `t7c-install-rerun.sh` | Second run: `yum install --disablerepo='*'`, the marker file, the self-check before and after removal |
| `u30-marker.spec` | The stand-in package |

The lab was removed on 13 December when the audit ended, and the host that held the copies of its logs was rebuilt on 16 December. The results above come from the report written on 13 December from those logs, which this tracker keeps in its [mirror of the working data of the lab](../../work/README.md). The steps under "How to reproduce" give the expected output on any Qubes OS 4.3.2 system.

Models used: finding and lab reproduction by Claude Opus 5.5, no independent verification, text of this page by Claude Fable 5.1.

Written with AI assistance.
