# Nvidia driver guide: the RPM Fusion route installs packages built in an app qube into dom0, with no warning

> **tracker-only: forum guide, the user decides whether to post.** Guide: "Nvidia proprietary driver installation" (forum topic 18987, 18,367 views on 13 Dec 2026; a migrated Qubes-Community page whose footer says it applies to 4.0 and 4.1), section "RpmFusion packages". Kind: hardening (a trust path into dom0 that the section does not mention). Proposed severity: MEDIUM. The consequence is control of dom0, but it needs a compromised build qube and the reader has to choose this route.

**What a normal user should know:** The RPM Fusion section has you download and build the driver packages in an app qube ("You can use Qubes AppVM for it"), copy them to dom0 ("e.g. using a USB stick") and install them with `yum install /path/to/file`. dom0 installs a local RPM file without requiring a signature (dnf5 prints one "skipped OpenPGP checks" warning line), and the package's install scripts run as root. Whoever controls that app qube while you build therefore controls dom0. The guide warns about untrusted files in dom0 only further down, in the "Manual installation" section.

## What happens (lab, Qubes OS 4.3.2)

A benign stand-in package (`u30-marker`, built outside dom0, no signature, its `%post` only writes a marker file) was put in an app qube and pulled into dom0 the way the Qubes docs describe copying to dom0 (`qvm-run --pass-io`), then installed as the guide says:

| Step | Command (dom0) | Result |
|---|---|---|
| Pull from the app qube | `qvm-run --pass-io e2e-u30-build 'cat /home/user/u30-marker-1.0-1.noarch.rpm' > from-qube.rpm` | same sha256 as built (`a74a5065...`) |
| Signature on the file | `rpm -K from-qube.rpm` | `digests OK` (no signature) |
| dom0 defaults | `dnf5 --dump-main-config`, `rpm -E %_pkgverify_level` | `localpkg_gpgcheck = 0`, `pkg_gpgcheck = 0`, `digest` |
| The guide's command | `yum install -y ./from-qube.rpm` (`yum` is dnf5) | exit 1 while loading the local `qubes-dom0-cached` repository, which has no metadata outside `qubes-dom0-update`. It failed before any signature question. |
| Same, repositories off | `yum install -y --disablerepo='*' ./from-qube.rpm` | exit 0: one line `Warning: skipped OpenPGP checks for 1 package from repository: @commandline`, then `Complete!` |
| Install script | `cat /var/tmp/u30-marker-scriptlet-ran` | `scriptlet ran as uid 0 at 2026-12-13T16:32:57Z` |
| Self-check (below) | while installed / after `yum remove` | `[u30-marker-1.0-1 ]` / `[]` |

## Am I affected?

In dom0, list installed packages that carry no signature at all:

```bash
rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SIGPGP:pgpsig}\t%{RSAHEADER:pgpsig}\n' \
  | awk -F'\t' '$2=="(none)" && $3=="(none)" {print $1}' | grep -v '^gpg-pubkey'
```

On the stock lab dom0 this prints nothing. Packages you built yourself (for example `kmod-nvidia` or `xorg-x11-drv-nvidia` from this guide) show up here. If they were built in a qube that may have been compromised, dom0 should be treated as no more trustworthy than that qube was.

## Workaround

Don't install packages built in a qube into dom0. If you need the proprietary NVIDIA driver, give the GPU to a qube (forum guides 19000 and 9515) and keep dom0 on the open driver. The guide itself suggests trying `sudo qubes-dom0-update kernel-latest` first, which comes signed from the Qubes repository. If you must transfer files, use `qvm-run --pass-io` from a fresh disposable rather than a USB stick, which makes dom0 mount a filesystem from a USB device. Inspect what you copy before installing it.

## Verify

The self-check above prints no package names, except packages you deliberately accepted.

## Scope and evidence

- Lab: private nested Qubes OS 4.3.2 on aws3 (qubes-core-dom0 4.3.53, dnf5 <public-ip>), KSM on at L0, dom0 boot_id `d4945ae8-e0a9-4030-8d30-4fa6e14f970c`. Raw logs: `poc/t7b.log` (transfer and first install attempt), `poc/t7c.log` (install with repositories off), `poc/t1-grub-t5-t7.log` (dnf5 defaults); package spec `poc/u30-marker.spec` (sha256 of the RPM `a74a50658a0c40c107f83666b006b9f953cbcfbbf555e7008fbcc3fe739f2f2b`).
- Not tested: the USB-stick transfer (the nested lab has no USB controller) and a real NVIDIA kmod build. The guide's build steps target Fedora 18 and driver 260.19, and don't match the Fedora 41 dom0 of 4.3.2.
- dom0's dnf5 main configuration has `localpkg_gpgcheck = 0` and `pkg_gpgcheck = 0`. Repository packages are still checked, because each Qubes and Fedora `.repo` file sets `gpgcheck=1`. Only local files skip the check.
- Same section, separate point: the guide shows `GRUB_CMDLINE_LINUX` as one whole value. Taken literally on 4.3.2, it drops `rd.luks.uuid` and `rd.lvm.lv` but keeps `rd.qubes.hide_all_usb`, which the installer appends on its own line (`poc/t1-grub-t5-t7.log`). That is not a protection loss on a default install. Appending the options, as the manual section says, avoids it.
