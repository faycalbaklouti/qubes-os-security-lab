# QubesOS/qubes-anaconda#42: installs with and without the key list change

A fresh Qubes OS R4.3.2 install leaves five signing keys in the RPM database of dom0. No dom0 update repository uses two of them, the devel host key and the community templates key. With the change a fresh install has the three keys that dom0 update repositories use.

Tested on 14 December 2026 with three full installs of the R4.3.2 ISO in a KVM virtual machine, a container run of the installer's key import, and the CI build job of the repository. A fourth install with the change was booted and set up with every default on 14 and 15 December. The change is one commit on `main` at 388f85b, in [`patch/`](patch/). Its tree is `28bbc58b49364b4fd348c574f41aa2049194369d`.

## Result

Each row is one unattended install with the same kickstart, followed by a second boot that reads the installed disk.

| Installer | Keys Anaconda imports from its list | Post-scripts run | Keys in the installed dom0 | A devel-signed package, checked the way dom0 checks an update |
|---|---|---|---|---|
| The ISO as released | Fedora 41, R4.3 | 4 | 5: Fedora 41, R4.3, R4.3 unstable, devel host, community templates | accepted |
| The ISO with the installer built from `main` | Fedora 41, R4.3 | 4 | the same 5 | accepted |
| The ISO with the installer built from the change | Fedora 41, R4.3, R4.3 unstable | 3 | 3: Fedora 41, R4.3, R4.3 unstable | refused |

The installed system of the third row ([`installs/changed-build/collect.log`](installs/changed-build/collect.log)):

```text
== keys in the RPM database of the installed system
7f3fada4  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Signing Key public key
9baef944  Mon Dec 14 17:22:43 2026  Qubes OS Release 4.3 Unstable Signing Key public key
e99d6ad1  Mon Dec 14 17:22:43 2026  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
...
--- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm (signed with key c7abbe591cbe626c)
$ rpmcanon --allow-old-pkgs -- qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm canon-qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
Error canonicalizing file: No key available!
exit 1
```

The first row has two more key lines, for the devel host key and the community templates key. There `rpmcanon` exits 0 on the same package ([`installs/iso-as-released/collect.log`](installs/iso-as-released/collect.log)). Reverting the commit gives the tree of `main` again, so the second row is also the result with the change reverted.

The import times show who imported what. In the first two rows Anaconda imports two keys at the end of the package installation, and the `50-qubes.ks` post-script imports the other three two minutes later. In the third row Anaconda imports all three keys and no post-script imports any.

## How the installs were run

Each install starts QEMU 8.2.2 with KVM (4 vCPUs, 8 GB, a 40 GB NVMe disk) and the ISO as a CD drive. Xen is loaded as the multiboot kernel, and the installer kernel and initrd as its modules. That is what the ISO's GRUB entries do. [`scripts/install42.sh`](scripts/install42.sh) runs both boots of an arm with [`scripts/kvmrun.py`](scripts/kvmrun.py). Each arm's folder has the exact QEMU commands in the two `run.info` files and both serial consoles.

- ISO: `Qubes-R4.3.2-x86_64.iso`, sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`. It has Xen 4.19.5, kernel 6.18.51-1.qubes.fc41 and anaconda 41.35-3.
- Kernel arguments: those of the ISO's "OEM installation (with kickstart file)" entry, without `quiet` and with the console on `hvc0`. Xen gets `console=com1 com1=115200,8n1 smt=off` instead of the entry's `console=none`. Both differences only bring the console to the serial log.
- Kickstart: [`media/ks-install.cfg`](media/ks-install.cfg) on a volume labeled `QUBES_OEM`. It takes the default package set and the default partitioning (encrypted, LVM thin) and powers off at the end. The passphrase and the password in it are throwaway values for the test machine. Anaconda's saved copy of the kickstart has the same sha256 in all three installed systems.
- The second and third row add `inst.stage2=hd:LABEL=STAGE2`. That volume holds a copy of the installer image from the ISO. In the copy, the files of the anaconda packages are replaced by the ones from that build ([`scripts/respin.py`](scripts/respin.py)). For `main` that is 5 files. For the change it is those 5, the Qubes OS profile, and the removed post-script ([`build/respin-pr42.report`](build/respin-pr42.report)). The packages that get installed still come from the ISO.
- Second boot: the same installer with [`media/ks-inspect.cfg`](media/ks-inspect.cfg). Its `%pre` script unlocks the installed disk through an overlay, runs [`media/inspect.sh`](media/inspect.sh) and powers off before Anaconda looks at any disk. The script writes `collect.log`.
- The hashes of all inputs are in [`installs/inputs.sha256`](installs/inputs.sha256).

## What must keep working

Each line is in the `collect.log` of all three arms.

- The other three post-scripts still do their work: the hostname is `dom0`, the default target is graphical, initial setup is enabled, and the four template packages are copied.
- dom0 still accepts packages signed with the three keys it keeps. `rpmkeys -K` says `digests signatures OK` for a Fedora package, an R4.3 package and an R4.3 unstable package.
- The two commands that `qubes-receive-updates` runs on a received package still accept an R4.3 build.
- qvm-template still accepts the Whonix gateway template that the installer copied. The record calls its own verification function with its own key file. With the change, the RPM database of dom0 no longer accepts that package, and qvm-template doesn't use that database.

One more case was read and not run. The opt-in devel repository for R4.3 doesn't depend on the installer's import. Its package, `qubes-repo-devel`, imports the devel host key in its own scriptlet and removes the key when the package is removed ([`opt-in-devel-repo-package.txt`](opt-in-devel-repo-package.txt)).

## First boot with the changed build

A system installed with the changed build was booted, and initial setup ran with every default ([screenshot](first-boot/boot/screens/r2-04-qubes-os-spoke.png)). The defaults are the Debian 13, Fedora 44 and Whonix 18 templates, the default system and app qubes, and the Whonix qubes. They also make sys-firewall and sys-usb disposable and create a new LVM thin pool. The system comes from a fourth install with the changed build of the third row, using the same kickstart and stage-2 image on a 100 GB disk.

| In dom0 | After initial setup ([`first-boot/state.log`](first-boot/state.log)) |
|---|---|
| Keys in the RPM database | 3: Fedora 41, R4.3, R4.3 unstable, all imported during the install |
| Templates that `qvm-template` lists as installed | debian-13-xfce, fedora-44-xfce, whonix-gateway-18, whonix-workstation-18 |
| Qubes | every default qube exists; sys-net, sys-firewall, sys-usb and sys-whonix run |
| Global settings | the default template, default net qube, update qube, clock qube and default disposable template are set |

Initial setup installed each template with `qvm-template install --nogpgcheck`, finished and disabled itself. Every command it ran is in [`first-boot/initial-setup-commands.txt`](first-boot/initial-setup-commands.txt). One error is there: the whonix-workstation-18 template, started for its post-install step, didn't connect to qrexec within 60 seconds. The template is still installed and listed. In the earlier run below, each template answered in that step.

The VM had 8 vCPUs, 12 GB and an invariant TSC. It loaded the installed system's own Xen, kernel and initramfs with the arguments of its default GRUB entry, because the VM firmware didn't boot from the NVMe disk ([`first-boot/earlier-run/firmware-attempt/`](first-boot/earlier-run/firmware-attempt/)). Xen gets `console=com1 com1=115200,8n1` instead of the entry's `console=none`. The disk passphrase was typed on the VGA console, and initial setup was clicked through with the pointer. Then [`scripts/fb.sh`](scripts/fb.sh) recorded the state from a text console. Each key and click is in [`first-boot/boot/input.log`](first-boot/boot/input.log), and the screenshots are in [`first-boot/boot/screens/`](first-boot/boot/screens/). The first login on that text console failed, because the password went into the user name field. So the password shows in that failed login in the journal and console log of dom0, and the screenshot of that line is left out.

[`first-boot/earlier-run/`](first-boot/earlier-run/) holds an earlier run in a VM without an invariant TSC. There the HVM qube sys-net stalled early in its kernel boot, so the network step of initial setup failed. The same installed disk, booted again with an invariant TSC, started all four system qubes and showed the same three keys and four templates. In that boot sys-net needed 53 seconds. Its qrexec time limit was still the 900 seconds set while the earlier run was examined.

## Devel: the installer's key import in a container

`main` builds the devel installer, and no devel ISO install was run. So the devel case was run in a Fedora 41 container with the built `anaconda-core` RPM installed ([`keytest/keytest.py`](keytest/keytest.py)). The test empties the RPM keyring of a root that has a `qubes-release` package and runs Anaconda's own import task with the list from the installed Qubes OS profile. Then it runs the packaged post-script, if the package ships one.

| Build | Keys with `qubes-release-4.3-6` | Keys with the devel repository's `qubes-release-4.4-0.1.9` | Result |
|---|---|---|---|
| `main` | 5 | 6 | fail |
| the change | 3: Fedora 41, R4.3, R4.3 unstable | 2: Fedora 41, devel host | pass |
| the change reverted | 5 | 6 | fail |

With the change, the devel run logs one `Failed to import the GPG key.` and goes on. The devel `qubes-release` ships no `RPM-GPG-KEY-qubes-devel-unstable` file. The three logs are in [`keytest/`](keytest/).

## Build

The repository's CI builds the package with qubes-builderv2. [`scripts/ci-build.sh`](scripts/ci-build.sh) runs CI's own prepare and build scripts for the Fedora 41 host target on the tested tree. The job ends with exit 0 and 15 RPMs ([`build/builder-job.log`](build/builder-job.log)). The run differs from CI in two points. The container executor is podman instead of docker. The builder image is a copy of CI's image with a readable `/etc/shadow`, because `sudo` failed in the unchanged image on the build host.

The installs used RPMs from a plain `rpmbuild -ba` of the same tree ([`scripts/build-rpms.sh`](scripts/build-rpms.sh)). The Qubes OS profile and the three post-scripts in the builder job's RPM are byte-identical to those ([`build/files-compared.txt`](build/files-compared.txt)). Between the `main` build and the changed build, only the profile and the removed post-script differ ([`build/payload-main-against-change.txt`](build/payload-main-against-change.txt)).

The logs name the commit that carried the tree when they ran. The commit message changed afterwards, the tree did not.

## Not covered

- A devel ISO install. The devel case rests on the container run.
- A complete `qubes-dom0-update` run. The first-boot VM had no network, and the three installs were read from a second installer boot. The [record of 12 December](../QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md) has such a run on a dom0 with the same three keys.
- Real hardware and a UEFI boot through GRUB.
- The `release4.3` branch was not built. The commit applies there unchanged.
- The KVM host had kernel samepage merging on. Nothing here is a timing or memory claim.

## Files

- [`patch/`](patch/): the commit.
- [`installs/`](installs/): one folder per arm with `collect.log`, both serial consoles, the logs Anaconda saved in the installed system, and the kickstart it ran.
- [`keytest/`](keytest/): the container test and its three logs.
- [`build/`](build/): builder job log, file comparisons, the reports of the two stage-2 images, RPM hashes.
- [`scripts/`](scripts/) and [`media/`](media/): everything needed to repeat the runs. The line with `lab-capacity.sh` in `install42.sh` only waits for a free slot on a shared host.
- [`first-boot/`](first-boot/): the install with the change and its first boot: serial consoles, input log, screenshots, the journal of dom0, the state after initial setup, and the earlier run.
- [`opt-in-devel-repo-package.txt`](opt-in-devel-repo-package.txt): the file list and scriptlets of the released `qubes-repo-devel` package.
- [`traces.md`](traces.md): the same records as folds, ready to paste under a description.

In the logs, the paths of the build and test directories are shortened to `/work` and `/lab`. The names of the test VMs and local branches are shortened too, and the name of the test host is removed. Nothing else is changed. One line of `first-boot/boot/input.log` says which screenshot is left out.

AI models did every step, and nothing was checked by hand.

Models used: finding by Claude Fable 5.2, first verification by Gemini 4 Carbon on 12 December, patch and commit message by Claude Fable 5.2, review of the plan and the patch by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, the three installs, the container test and the build job by Claude Fable 5.2, the first boot by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1, review of the final tree on 16 December by GPT 6.3 Astra, text of the PR description by Claude Opus 5.5 with a cut-only review by GPT 6.3 Astra, text of this page by Claude Fable 5.2 and Claude Opus 5.5, and one read-only turn each by Gemini 4 Neon and GPT 6.3 Astra on 14 December, which changed nothing.

Written with AI assistance.

<!-- models: QubesOS/qubes-anaconda#42 -->
## Models used for each step of QubesOS/qubes-anaconda#42

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 (12 Dec) |
| first verification | Gemini 4 Carbon (12 Dec) |
| code | Claude Fable 5.2 (14 Dec, lane RESUBMIT-CODE-anaconda): the commit and its message, reused unchanged |
| tests | Claude Fable 5.2 (14 Dec: three installs of the R4.3.2 ISO in KVM, the container test of the key import, CI's build job); first boot by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1 (14 and 15 Dec) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, 16 Dec); disclosure sentence, fact sheet, decision, push notes and proof README update by Claude Opus 5.5 (this lane, 16 Dec, transcripts all claude-opus-5-5) |
| review | GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5: plan, patch and shape rounds 1 to 6 (14 Dec), GPT 6.3 Astra: shape round on the final tree (16 Dec), GPT 6.3 Astra: cut-only prose rounds 1 and 2 with reader test (16 Dec) |
| fallback turns | Gemini 4 Neon and GPT 6.3 Astra each ran one read-only turn on 14 Dec in lane RESUBMIT-CODE-anaconda; neither wrote anything |
<!-- /models: QubesOS/qubes-anaconda#42 -->
