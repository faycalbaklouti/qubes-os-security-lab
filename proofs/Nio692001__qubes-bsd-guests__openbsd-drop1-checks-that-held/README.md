# OpenBSD template, tester drop 1: the checks that held, and the shared logs and scripts

The package and the signed checksum list verify against the project's release key. The install left dom0's RPM key ring unchanged, and the ported file-copy receiver refused the three bad paths that were sent to it. The tables below list the checks that passed under the conditions shown, each with its log. The logs and scripts that several findings share are here too.

The findings themselves are in the [audit notes](../../docs/audits/openbsd-drop1-2026-12-14.md).

## Setup

| | |
|---|---|
| Release | [`openbsd-drop1`](https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop1), source commit `2394eb61` |
| Package | `qubes-template-openbsd-8-8.0.1-1`, full hash below |
| Static checks | An Ubuntu host with GnuPG 2.4.4 and RPM 4.18.2. The image was read with The Sleuth Kit and never mounted. |
| First run | Qubes OS 4.3.2 in a KVM virtual machine. dom0 has `qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36`, Xen 4.19.6-7 and kernel 6.18.64-1. |
| Second run | Bare-metal Qubes OS 4.3.2 with the same Qubes packages, kernel 6.18.66-2, 6 CPUs and 32 GB of memory. Qubes there have no network. |

```text
commit   2394eb61fc8ed344264e222c86eb3087f40e5c7c
sha256   5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2  qubes-template-openbsd-8-8.0.1-1.noarch.rpm
```

KSM was on at the KVM host of the first run, so its timing is not representative. That setting was read on the host on the same day, and the first run's logs don't record it. An OpenBSD qube needed 166 to 263 seconds to start there. KSM was off on bare metal (`ksm_run=0` in the log), where a later boot of the template took 25 seconds.

"Image" below means files read out of the shipped root image without booting it. "Live" means a running Qubes OS system. The bare-metal log is [second-run-04-bare-metal-complete.log](logs/second-run-04-bare-metal-complete.log).

## How to reproduce

Three scripts need no Qubes OS system. Run them on a Linux host from the `scripts/` folder, and give every argument as an absolute path, because both shell scripts change directory before they read some of their inputs:

```sh
bash first-run-verify-release.sh DIR
bash first-run-inspect-image.sh ROOT_IMG EXTRACT_DIR FLS_BODY SOURCE_TREE
python3 first-run-errata2txt.py ERRATA_PAGE
```

[first-run-verify-release.sh](scripts/first-run-verify-release.sh) checks the release. `DIR` holds the four release assets of drop 1: the package, the release key, the checksum list and its signature. The script fetches the key, the repository file and the repository metadata from the project site as it is on the day of the run. The metadata changed with drop 2: the signed checksum lists give its hash as `1e9c0539...` for drop 1 and `5a8045fe...` for drop 2 ([drop 2 log](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/logs/drop2-01-fetch-and-extract.log)). So when the script runs against the site after drop 2, its check of the metadata hash will fail.

[first-run-inspect-image.sh](scripts/first-run-inspect-image.sh) reads the root image of the package with The Sleuth Kit, without mounting it. It needs the image, a directory made by `tsk_recover -a`, a file listing made by `fls -r -m /`, and a clone of the source at the drop 1 tag. The [first drop 2 script](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/scripts/drop2-01-fetch-and-extract.sh) shows those steps for the drop 2 package.

[first-run-errata2txt.py](scripts/first-run-errata2txt.py) turns a saved copy of OpenBSD's [errata page for 8.0](https://www.openbsd.org/errata80.html) into the entries of the [errata list](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/openbsd-errata80.txt) in the base patches folder.

The first run's dom0 scripts ran from the directory `/root/audit`, and they read their helper files there under the original names. Two of them read the in-qube command list as `guest-check.sh`: `first-run-template.sh` here and the [app qube script](../Nio692001__qubes-bsd-guests__openbsd-drop1-inbound-ssh/scripts/first-run-app-qube.sh) of the SSH finding. Its published copy is `first-run-guest-check.sh`. The file-copy script reads the sender as `craft.py`, and its published copy is `first-run-filecopy-sender.py`. The second-run scripts keep their files in `/tmp/openbsd-check` in dom0.

## Release and dom0

The log for this table is [first-run-01-release-verify.log](logs/first-run-01-release-verify.log), unless a row names another one.

| Check | Result |
|---|---|
| Release key | The release asset and the project site hold the same key file. Its fingerprints are below the table. The second run's [signature log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/second-run-01-release-signatures.log) also reports that the key matches the file in the source tree. That log prints its results without the commands behind them. |
| Checksum list | Good signature by the signing subkey. The signed text equals the checksum file, and the package matches its line. |
| Repository metadata | Good signature. The metadata file matches its line in the signed checksum list. |
| Package signature | The signature is `OK` against a database that holds only the release key. Without the key the result is `NOKEY` and exit code 1. |
| Package content | No scriptlet, no trigger, no dependency beyond rpmlib features. One directory and six plain files under the template's own directory, owned by root, with no link and no capability. |
| Template configuration | Four keys, for HVM mode, no kernel, qrexec and the GUI. dom0's import code accepts each of them. |
| Package site | Eleven files: an empty marker file, the repository file, the key, an index page, the checksum list and its signature, the metadata index and its signature, and three metadata archives. The hashes listed for five of them equal the hashes in the release log. Log: [site file list](logs/first-run-05-package-site-files.txt). |
| dom0 after the install | The package is not in dom0's RPM database, and the RPM key ring is unchanged, in both runs. The first run also found the package repositories of dom0 unchanged. It then searched dom0 for files newer than a marker set before the install, leaving out the audit's own files and the qube database. The search found two libvirt XML files: one for the template, and one for `disp-download`, the app qube that fetched the repository file and the key. A later listing in the same log adds menu entries for both qubes, desktop files for the template, session files, a GnuPG configuration file and the shared-memory file of the RPM database. Logs: [install log](../Nio692001__qubes-bsd-guests__openbsd-drop1-install-timeout/logs/first-run-10-install.log), and the bare-metal log, test 1. |

```text
primary key      68A2907FEDF3499F11AC01172B878FCC2AE93423
signing subkey   983BF3F363E1F669CF4A3BB3194A4118655619FB
```

Tester drop 2 was checked from its package, image and source, in [its own folder](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md). Its release key has the primary fingerprint above, its checksum list and package signature verified against that key, and its package has no scriptlet. No live check was repeated on drop 2.

GnuPG warns in both logs that the key is not certified by a trusted signature. So "the project's release key" means the key that the project publishes in those three places, and nothing more.

## Image against the published source

The log for this table is the [image inspection log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/first-run-02-image-inspection.log).

| Check | Result |
|---|---|
| Agent package scripts | 40 of 40 files are byte-identical. |
| Pinned upstream files | Two upstream Qubes files in the image have the SHA-256 that the source tree pins. The log prints the image hashes, and the pins are linked below the table. |
| Kernel | The Xen kernel and its copy in the kernel package have the hash in the build record of the package. |
| Build leftovers | No SSH host key, empty `authorized_keys` files, and no password hash for any account. Every file name in `/etc/signify` starts with `openbsd-`. The keys were not compared with OpenBSD's own copies. |

The two pins are in the source tree: [the pin of `firewall.py`](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/pins/qubes-core-agent-linux.pin#L1) and [the checksum of `vmexec.py`](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/svc/SHA256SUMS#L1).

Three base scripts do differ. They are in the [image hygiene folder](../Nio692001__qubes-bsd-guests__openbsd-drop1-image-hygiene/README.md).

## Input from other qubes

The log for this table is [first-run-14-filecopy.log](logs/first-run-14-filecopy.log), unless a row names another one.

| Check | Result |
|---|---|
| File-copy receiver, process state | During a paused transfer the receiving process runs as `user`, and its root directory is the incoming directory. The waiting parent keeps root. |
| File-copy receiver, refusals | A parent-directory name and an absolute name are refused with receiver status 84. A write through a received link is refused with receiver status 67, and the sender then exits with code 96. Nothing appears outside the incoming directory. |
| Received setuid bit | The bit is kept on the file, and `/rw` is mounted `nodev, nosuid`. |
| Second copy of the same name | Refused with "File exists" and exit code 17, in both runs. |
| Call from a qube without a policy line | The sender timed out after 20 seconds. The default policy asks, and the test gave no answer. |
| Services for opening files and URLs | `qubes.OpenInVM` and `qubes.OpenURL` are not in the template. The caller gets exit code 127 in both runs. |
| Image conversion service | A 2 by 2 pixel PNG sent to the service came back as 2 by 2 RGBA data. Log: the bare-metal log, test 2. |
| Qube to qube through the net qube | A Linux qube behind the same net qube could not connect to port 22 of the OpenBSD qube, in both runs. Logs: the [app qube log](../Nio692001__qubes-bsd-guests__openbsd-drop1-inbound-ssh/logs/first-run-13-app-qube.log) and the bare-metal log. |

## Inside the qube

The log for this table is [first-run-12-template.log](logs/first-run-12-template.log), unless a row names another one. "App qube log" is the log linked in the last row above.

| Check | Result |
|---|---|
| Accounts | The image has no password hash. Its three accounts with a login shell have a locked password field. The live check covered `root` and `user`. |
| Root for the user | None by default, because `/etc/doas.conf` is absent. With the user service on, a root shell through `doas` is still refused. Logs: this one, the [services log](../Nio692001__qubes-bsd-guests__openbsd-drop1-update-check/logs/first-run-18-services-on.log) and the bare-metal log. |
| Xen device nodes | All four are readable and writable by root only. Image and live. |
| Updates proxy | It listens on the loopback address in the template only. A connection from the net qube to that port of an app qube is refused. Logs: this one and the app qube log. |
| Update path | The template has no net qube. A direct fetch fails, and the signed patch list arrives through the proxy. |
| Patch and package signatures | `syspatch` prints `Get/Verify` for each patch archive. The template's own Qubes package repository is off. Logs: the [update logs](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md). |
| Time | The clock in the qube matched dom0's to the second in one comparison. A sync run by hand as root succeeded. Logs: the app qube log and the [probe log](../Nio692001__qubes-bsd-guests__openbsd-drop1-inbound-ssh/logs/first-run-15-inbound-probes.log). |
| `ntpd` | It ran for 23 seconds, and its DNS probe failed. It exited 8 seconds before the network setup script logged the address of the qube. The net qube counted no IPv4 packet from the qube then or in the next minute. One boot was checked. Log: [first-run-21-ntpd-check.log](logs/first-run-21-ntpd-check.log). |
| Traffic an app qube sends by itself | The net qube counted no IPv4 packet from the qube during boot and the 150 seconds after it. After 11 minutes the counters held only DNS, the targets of the test commands and replies to the probes. Logs: the app qube log and the probe log. |

The traffic counters match IPv4 packets that carry the qube's own source address. They do not see IPv6 or packets with another source address.

The `ntpd` result is a margin and not a guarantee. The shipped configuration leaves OpenBSD's `ntpd` on, and the agent stops it at every boot outside the clock qube. Nothing enforces that this happens before the network is up. `ntpd_flags=NO` in the image would remove the question.

One line of that log needs care. Its `pgrep` output matches the command that disables the daemon and not the daemon itself. The log lines of the daemon itself show its exit.

## Read in the source, without a log

These judgements come from reading the published patches. No log backs them, and the audit rebuilt no binary from the source.

| Subject | What the reading found |
|---|---|
| qrexec agent, patches 0001 to 0008 | Portability changes. Before a service runs, the agent switches to the target user with `setusercontext()`, and an unknown user ends the call. First run. |
| GUI agent, patches 0001 to 0003 | Include and path changes. The image converter refuses an image wider or higher than 8192 pixels and checks the row size before it allocates. First run, and the size checks were read again for this page. |
| USB attach, bridge and driver | Lengths from the USB qube are capped at 64 KiB in the bridge and again in the driver. A reply is copied with the smaller of its length and the transfer's length. First run, and the length checks were read again for this page. One bug was found in the same code, the [possible double completion](../Nio692001__qubes-bsd-guests__openbsd-drop1-usb-double-completion/README.md). |
| Network frontend close handshake, patch 0029 | The rings are freed only after the backend was seen closed. The review identified a possible crash of the OpenBSD qube: OpenBSD panics when it removes a grant that the backend, here the net qube, still maps. First run. |
| Audio agent | Bounds on the vchan reads and writes were found in place. Second run. |
| Package pre-adoption script | It fetches a package and reads its packing list before `pkg_add` checks the signature. The code is inactive in drop 1, because the template's own package repository has no URL. It should be hardened before that repository is switched on. Second run. |

The sources of these rows, at the audited commit:

- [qrexec agent patches](https://github.com/Nio692001/qubes-bsd-guests/tree/2394eb61fc8ed344264e222c86eb3087f40e5c7c/common/qrexec-bsd/series/qubes-core-qrexec)
- [GUI agent patches](https://github.com/Nio692001/qubes-bsd-guests/tree/2394eb61fc8ed344264e222c86eb3087f40e5c7c/common/gui-agent-bsd)
- [USB bridge](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/src/usb/qvhci-import.c) and [USB driver](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/kernel/qvhci/qvhci.c)
- [kernel patch 0029](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/kernel-patches/0029-xnf-close-down-with-the-backend-and-free-rings-only-after-it-closed.patch)
- [audio agent](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/common/audio-sndio/libsndio/sio_qubes.c)
- [package pre-adoption script](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/files/usr/local/libexec/qubes/qubes-preadopt)

## Not covered

- Clipboard, audio and USB attach were not exercised live.
- The net qube role got one short test. It is in the [net qube folder](../Nio692001__qubes-bsd-guests__openbsd-drop1-net-qube-role/README.md).
- The kernel patch series was read in part. Not read line by line: the netback driver, the Xen device nodes, the console, the balloon driver and the PVH boot patches.
- The block-device finding that the project's own tester guide lists as open was not retested.
- Whether dom0 had the newest packages from the `security-testing` repository was not verified in either run.

## What the logs show and the audit did not look into

- On bare metal, `qvm-shutdown --wait --timeout 120` printed `Failed to shut down` for three OpenBSD qubes. Every `qvm-shutdown` in the first run's logs returned 0.
- Both installs on the second run's virtualized system printed a permission error from `qvm-appmenus` and still ended with exit code 0. Both used `--skip-start`. The bare-metal install and the first run's install show no such error.
- The late-start logs that the runs recorded show `qubes.GetDate failed` for the clock sync at boot. The clock matched dom0's all the same.
- The template's log said in the first run that its feature request to dom0 had failed. The lines are in the [image hygiene folder](../Nio692001__qubes-bsd-guests__openbsd-drop1-image-hygiene/README.md).
- After the first run's cleanup, a `qrexec-daemon` of the removed Linux net qube was still running 13 minutes later and was stopped by hand. It belonged to a Linux qube and not to the template.

The first run has its own [cleanup log](logs/first-run-19-cleanup.log), which lists the qubes and files that were removed. The three complete live-test logs of the second run end with cleanup sections.

## How the logs were prepared

- Qube names are role names such as `obsd-test`, in the logs and in the scripts, also where a file name holds an encoded form of a qube name. Host names read `dom0` for dom0. The machines that read the image and the source are `analysis-host` and `lab-host`.
- In the second run, the work directory in dom0 reads `/tmp/openbsd-check`, and the test policy file reads `29-test.policy`. Where its scripts look for the test qubes with `grep`, the patterns use the role names too.
- Boot IDs and qube UUIDs read `<redacted>`.
- Lines about other users' qubes on the shared first-run system were removed from the dom0 listings.
- In the logs of the second run, section headings lost internal reference numbers. In the complete bare-metal log, one heading was reworded to "update check comparison".
- Some logs are parts of longer ones. The README beside each says which part it is, and says so when its heading was reworded.
- In the logs of the first run, a line that starts with `$` shows a command or says what the script did next. Some of these lines keep the shell quoting and some don't, so take the exact commands from the scripts.

Every other line is as the tools printed it.

## Files

The scripts are kept as they ran on throwaway test systems. Don't run them on a system you use: they install, start and remove qubes with fixed names, `openbsd-8` among them.

| File | What it holds |
|---|---|
| [first-run-01-release-verify.log](logs/first-run-01-release-verify.log) | key fingerprint, checksum list, repository metadata and package signatures, package header, scriptlets and file list |
| [first-run-05-package-site-files.txt](logs/first-run-05-package-site-files.txt) | every file that the project's package site serves, with hashes |
| [first-run-12-template.log](logs/first-run-12-template.log) | checks inside the template: services, sockets, rules, accounts, the updates proxy, and the features dom0 granted |
| [first-run-14-filecopy.log](logs/first-run-14-filecopy.log) | file copy from a Linux qube: receiver process state, refusals, a normal copy |
| [first-run-19-cleanup.log](logs/first-run-19-cleanup.log) | removal of the qubes and files that the first run added |
| [first-run-21-ntpd-check.log](logs/first-run-21-ntpd-check.log) | an app qube booted from the shipped rc configuration |
| [second-run-04-bare-metal-complete.log](logs/second-run-04-bare-metal-complete.log) | the complete bare-metal run: install, template boot, app qubes beside a Linux qube, the net qube role, and a repository test that could not run |
| `scripts/first-run-*` | the first run's scripts for these checks and for the shared logs. The scripts of a single finding are in its own folder, except `first-run-errata2txt.py`, which made the errata list in the base patches folder. Two need a word: `first-run-guest-check.sh` is the command list run inside the OpenBSD qubes, and `first-run-filecopy-sender.py` sends the three refused paths and the paused transfer. |
| `scripts/second-run-*` | the three live scripts of the second run, recovered from its session record |

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
