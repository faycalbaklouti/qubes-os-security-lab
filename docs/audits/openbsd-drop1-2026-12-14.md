# Audit notes: OpenBSD 8.0 template for Qubes OS, tester drop 1 (14 December 2026)

Tester drop 1 of the community OpenBSD 8.0 template ships without any of OpenBSD's patches for its base system. With the default settings, the template does not tell dom0 that updates are pending. Its qubes also accept connections to their SSH port from their net qube. The audit found one security issue, the missing patches, and seven other bugs. No exploit was written or run. Tester drop 2, released a day later, was read from its image and source, and its base system is just as unpatched.

The package and the signed checksum list verify against the release key of the project, and the install left dom0's RPM key ring unchanged. The tested paths for input from other qubes held, and the file-copy receiver refused all three bad paths sent to it. The template is a community test release for people who signed up to try it, and it is not part of Qubes OS.

## What was audited

| | |
|---|---|
| Release | [`openbsd-drop1`](https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop1) of the project `Nio692001/qubes-bsd-guests`, published on 14 December 2026 |
| Source | commit `2394eb61`. Drop 2 followed at commit `7824c4da`, and its [section](#tester-drop-2) is below. |
| Package | `qubes-template-openbsd-8-8.0.1-1`, the only package of the release |
| Inside the image | the OpenBSD 8.0 base system, the Xen kernel package 8.0.35.4, the Qubes agent 0.1.6.14 and the GUI agent 0.1.0.7 |
| Threat model | The Qubes OS one: what another qube, the net qube, the USB qube or the network can do to the OpenBSD qube, and what the package can do to dom0 |

```text
commit   2394eb61fc8ed344264e222c86eb3087f40e5c7c
sha256   5feb8e4c491346dbd261d2f4c8e7fa98def5fc6612b9ffdd3ed6732725e490e2  qubes-template-openbsd-8-8.0.1-1.noarch.rpm
```

## How

The first run checked the release signatures, the package, the image read without booting, and the published source. Then it installed the template on Qubes OS 4.3.2 in a KVM virtual machine and tested it live.

A second run tried to refute the first run's findings on other systems. It used bare-metal Qubes OS 4.3.2, a second Qubes OS 4.3.2 system in a KVM virtual machine, and file comparison with `objdump`.

All three Qubes systems had `qubes-core-dom0-4.3.53`, `qubes-core-admin-client-4.3.36` and Xen 4.19.6-7. KSM was on at the KVM hosts, so timing from the virtualized systems is not representative. That setting was read on the hosts on the same day, and the run logs record it only for bare metal. KSM was off there. Whether dom0 had the newest packages from the `security-testing` repository was not verified in either run. Tester drop 2 was read from its package, image and source on a Linux host, without a Qubes OS system.

Each result below names its kind of evidence. "Image" means files read out of the shipped root image without booting it. "Live" means a running Qubes OS system. "Source" means the published patches and scripts. "Disassembly" means `objdump` output of shipped binaries.

## Findings

| # | Finding | Verdict, tag, and where it went |
|---|---|---|
| 1 | The base system ships without OpenBSD's patches. Nine patches outside the kernel are missing, and OpenBSD labels seven of them security fixes. | Confirmed by both runs. `sec:mid`. Published as an [advisory](../../advisories/04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md). |
| 2 | The update check does not start with dom0's default settings, so dom0 shows no pending updates. | Confirmed by both runs. `bug:mid`. Published here. |
| 3 | Qubes listen for SSH on all addresses, and the packet filter passes inbound connections. | Confirmed by both runs. The accounts are locked and no login was attempted, so no break was shown. `bug:mid`. Published here. |
| 4 | The repository file is enabled by default, and dom0 accepts its key for any template name. | Confirmed for one enabled extra repository. The rest was read in dom0's code. `bug:low`. Published here. |
| 5 | The install returns success when the template's first start times out, and the template is then left without its `qrexec` feature. Copying a file out as the user needs a service that the guide omits. | The first part happened on the slow host of the first run and not on bare metal. The second part was confirmed by both runs. `bug:low`. Published here. |
| 6 | The net qube code is in the template and announced to dom0, and the documents say the role is not in this drop. | Confirmed. In one short test the role enforced a firewall rule. `bug:low`. Published here. |
| 7 | The source suggests that the USB driver could complete a transfer twice when a reply meets the transfer's timeout. | Read in the source and the kernel disassembly, not reproduced. The second run corrected the likely effect. `bug:low`. Published here. |
| 8 | Three scripts differ between the published source and the image, and the image carries build leftovers. | Confirmed by both runs. `bug:low`. Published here. |

Only finding 1 is a security issue, and its advisory says on what grounds. Findings 2 to 8 make no security claim. This audit had reported none of the eight to the project when these notes were written. A tester had already reported the file-copy failure of finding 5, as the drop 2 release notes say. Each section below links the proof folder with the logs, and the [section on drop 2](#tester-drop-2) says what drop 2 still has.

### 1. No OpenBSD patch in the base system

The release notes list OpenBSD as "8.0, errata up to 035". By the build record of the kernel, that is the level of the Xen kernel, and the audit did not check the kernel binary against the record. The rest of the base system has no patch installed. `syspatch -l` prints nothing, and the base files have modification dates of 7 October 2026. The template's update service installed all 35 patches in both runs. Three static GUI helpers stay as built. The advisory has the check, the workaround and the limits.

Evidence: image, live before and after the update, file comparison. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md).

### 2. The update check stays off

The template starts its update check only when a service key in QubesDB is `1`. By default dom0 writes no such key, and a Linux app qube treats a missing key as "on". So with default settings dom0 gets no update notice from an OpenBSD qube. With the service switched on by hand, the check ran and reported pending updates. Treating a missing key as on, as the Linux agent does outside disposables, would close the gap. No change was written or tested.

Evidence: live beside a Linux qube, source. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-update-check/README.md).

### 3. SSH and the packet filter

The net qube in front of the OpenBSD qube got the SSH banner, reached a listener that the user had started, and got ping replies. A Linux qube beside it did not answer the listener probe or the ping. The accounts with a login shell have locked password fields, no key is authorized, and no login was attempted.

Two changes were tried on the running qube: a rule set that blocks inbound traffic, and stopping `sshd`. HTTPS, DNS and a clock sync kept working. Two qubes made from one installed template had the same SSH host key, and the image holds no host key.

Evidence: image, live, changes tried on the running qube. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-inbound-ssh/README.md).

### 4. The repository key is good for every template name

`qvm-template` cannot limit a repository to one template name. With a throwaway repository shaped like the project's, dom0 listed a dummy package as the upgrade of an installed official template and accepted its download. Nothing was installed.

Shipping the file with `enabled=0` would narrow when dom0 asks the repository. A tester can also remove the file and the key again after the install. The first run did that and went on using the installed template.

Evidence: dom0 code, live listing and download of a dummy package. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-repo-key-scope/README.md).

### 5. The install on a slow host

`qvm-template install` starts the new template once. In the first run that start did not finish within the 120 seconds that dom0 waited. dom0 then removed the template's `qrexec` feature, and the install still ended with exit code 0. `qvm-run` failed until the feature was set by hand. On bare metal the same start took about 40 seconds, and the template kept the feature. A check and a short recovery in the tester guide would cover the slow case.

Copying a file out of an OpenBSD qube as the normal user failed in both runs until a Qubes service was switched on for the qube. The guide does not mention that service.

Evidence: live. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-install-timeout/README.md).

### 6. The net qube role

The image holds the net qube scripts and starts them when `provides_network` is set. The template also asks dom0 for the `qubes-firewall` feature, and dom0 grants it. The documents say in four places that the role is not in this drop.

In the first run's test the role enforced one rule, and both test requests failed right after its firewall agent was killed. After the uplink was taken away and given back, both test requests failed 25 seconds later. For a client's IPv6 address the firewall agent applies no rules. The source suggests that such traffic is then blocked. IPv6 was not tested.

Evidence: image, live, source. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-net-qube-role/README.md).

### 7. The USB driver

The write handler of the driver looks a transfer up, lowers the interrupt level, and then completes the transfer. The source suggests that the transfer's timeout can run in between and complete it first. The disassembly of the shipped kernel suggests that the second completion would then write through a poisoned list pointer, so the OpenBSD qube would probably crash. The race needs a USB device attached to the qube, and the USB qube would have to time its replies. The audit did not reproduce it.

Evidence: source, disassembly. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-usb-double-completion/README.md).

### 8. Source against image

All 40 files of the agent package are identical in the source tree and in the image. Three base scripts differ. Two of them call a helper under `/root/qa/bin` in the source and under `/usr/local/bin` in the image. The image also carries two older kernels, an unused binary and a build host name. Its file listing still shows a build-only service file and a helper directory as deleted entries.

Evidence: image, `diff` against the source. [Proof folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-image-hygiene/README.md).

## What the second run changed

No finding was refuted. The second run narrowed or corrected five claims of the first run:

| Claim of the first run | What became of it |
|---|---|
| The install leaves the template without `qrexec`. | Narrowed. On bare metal the start during the install took about 40 seconds, and the template kept the feature. |
| The message in the guide about a failed post-install service comes from the start-up time. | It does not fit the bare-metal run. The start succeeded there, and the message still appeared. |
| A second completion in the USB driver has little effect. | Corrected. The shipped kernel poisons the list links after the first removal, so a second removal would probably fault. |
| The static helpers may or may not be patched. | Settled in part. Two helpers contain the resolver function with the old bound. In the image converter, the compared parts of two zlib functions match the unpatched library. No saved log shows whether the X library code in the helpers is patched. |
| All qubes share one SSH host key. | Made precise. The image holds no host key, and two qubes of one installed template had the same key. |

The second run had three limits. Its bare-metal qubes have no network, so the update ran on its virtualized system only. Its net qube test aimed at the Linux net qube itself, so it cannot show that the role enforces rules. Its repository test had no dummy package, because the Linux qube lacked `rpmbuild`.

## Tester drop 2

The project released tester drop 2 on 15 December 2026, one commit after drop 1. Its package is `qubes-template-openbsd-8-8.0.2-1`, from commit `7824c4da`. The package, the image and the source were read on a Linux host, and drop 2 was not installed or booted. So each row below is image or source evidence only. Two later runs installed drop 2 and ran it live, and the [drop 2 audit notes](exp-u66-2026-12-15.md) have their results. The [drop 2 folder](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md) has the logs and a longer table.

| # | In drop 2 |
|---|---|
| 1 | Unchanged. The image records no patch, and the resolver bound in libc is still `0x402`. Of the 66 regular files in OpenBSD's nine patch archives outside the kernel, 48 differ from the image and 18 are not in it. |
| 2 | Unchanged in the image. Both scripts still start the check only when the service key is `1`. |
| 3 | Changed in part. The configuration in the image still enables `sshd` at boot, and OpenBSD's stock rule set would still pass inbound IPv4, except TCP to ports 6000 to 6010 on interfaces other than loopback. By the source, an app qube that gets no IPv6 address from dom0 would now drop inbound IPv6 on its uplink, apart from some ICMPv6 messages. None of this was run. |
| 4 | Unchanged. The repository file still has `enabled=1`. |
| 5 | Changed in part. By the setup script, user calls through `doas` are now on by default in app qubes and disposables with a GUI, and never in templates or net qubes. Whether the first start fits into dom0's limit was not tested. |
| 6 | Changed in part. The mismatch remains. The header comment of the firewall agent says that it now applies the rules for IPv6 clients. |
| 7 | Unchanged in the source. The new kernel was not disassembled. |
| 8 | Changed in part. The three scripts now match the source. The two older kernels, the unused binary, the build host name and the deleted helper directory remain. The log does not show whether the deleted service file remains. |

The release notes still list OpenBSD as "8.0, errata up to 035". They tell drop 1 testers to run `qvm-template upgrade openbsd-8`. By the code in dom0, that upgrade would replace the root image of the template, together with any patches that the update service installed. The upgrade was not tested, and the advisory has the details.

## Checked and found clean

These checks passed under the conditions shown. They cover what was tested and not the whole template. The full list, with the log behind each row, is in the [folder of checks that held](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md).

| Area | Result |
|---|---|
| Release key, checksum list, repository metadata, package signature | Good signatures by the project's release key. The first run's log shows the results, and [its script](../../proofs/Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/scripts/first-run-verify-release.sh) has the full commands. The fingerprint is below the table. |
| The package | No scriptlet and no trigger. One directory and six files under the template's own directory. |
| dom0 after the install | The package is not in dom0's RPM database, and the RPM key ring is unchanged. Live, both runs. The first run also compared dom0's package repositories and found them unchanged. |
| Image against source | The 40 files of the agent package are identical. Two upstream files have the hashes that the source tree pins. |
| File-copy receiver | It ran as the user inside the incoming directory. It refused a parent-directory name, an absolute name and a write through a received link. Live. |
| Services for opening files and URLs from other qubes | Not present in the template. Live, both runs. |
| Accounts and root | Locked password fields, and no root for the user by default. A root shell was refused even with the user service on. Image and live, both runs. |
| Updates proxy | On loopback, and only in the template. Live. |
| Patch and package signatures | `syspatch` verifies each archive. Live. |
| Time | The clock in the qube matched dom0's to the second in one comparison. A sync run by hand succeeded. Live. |
| `ntpd` | It exited 8 seconds before the network setup script logged the address of the qube, in the one boot that was checked. Live. |
| Traffic an app qube sends by itself | The net qube counted no IPv4 packet from the qube during boot and the 150 seconds after it. Live. |

```text
release key   68A2907FEDF3499F11AC01172B878FCC2AE93423
```

## Not covered

- Clipboard, audio and USB attach were not exercised live.
- The net qube role got one short test with one client, IPv4 and one rule.
- The kernel patch series was read in part.
- No binary was rebuilt from the source.
- The project's tester guide lists one open finding of its own, about block devices from other qubes. The audit did not retest it.

The logs also show things that the audit did not look into. The folder of checks that held has the details:

- On bare metal, `qvm-shutdown --wait` reported a failure for three OpenBSD qubes.
- In the first run, the template's log said that its feature request to dom0 had failed, although dom0 showed the features.
- Both installs on the second run's virtualized system printed a permission error from `qvm-appmenus` and still ended with exit code 0.
- The late-start logs that the runs recorded show a failure of the clock sync at boot.

## Reports to the project

This audit had sent no report to the project when these notes were written on 15 December 2026, and the project had no issue and no pull request then. The project asks for private security reports through GitHub's "Report a vulnerability" form, which was switched off for the repository. This audit publishes findings 3 to 8 here only. Later on 15 December 2026, it reported findings 1 and 2 in public, as [Nio692001/qubes-bsd-guests#1](https://github.com/Nio692001/qubes-bsd-guests/issues/1).

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, pointers to the drop 2 notes and the report by Claude Opus 5.5 with review by GPT 6.3 Astra.

Written with AI assistance.
