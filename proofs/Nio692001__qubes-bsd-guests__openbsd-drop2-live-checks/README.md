# OpenBSD template, tester drop 2: the checks that held, with clipboard, audio and USB

In tester drop 2 of the community OpenBSD template, the clipboard worked both ways between an OpenBSD qube and a Fedora qube. Sound from the OpenBSD qube reached dom0, and a recording without an attached microphone gave only silence. A USB storage device was attached, read and detached cleanly. The audit of drop 1 didn't run these three paths.

Drop 2 turns on user calls through `doas` by default in app qubes. Every bad command and target that was tried was refused. dom0 refused the package without the project's key, and the install left the RPM key ring and package repositories of dom0 unchanged. See the [audit notes](../../docs/audits/exp-u66-2026-12-15.md) for the findings.

## Setup

| | |
|---|---|
| Release | [`openbsd-drop2`](https://github.com/Nio692001/qubes-bsd-guests/releases/tag/openbsd-drop2), source commit `7824c4da` |
| Package | `qubes-template-openbsd-8-8.0.2-1`, SHA-256 `c72c80da...fde8`: kernel 8.0.35.11, Qubes agent 0.1.6.20, GUI agent 0.1.0.12 |
| First run | Qubes OS 4.3.2 in a KVM virtual machine: `qubes-core-dom0` 4.3.53-1, `qubes-core-admin-client` 4.3.36-1, `qubes-core-dom0-linux` 4.4.1-1 (a local build on that system), Xen 4.19.6-7, dom0 kernel 6.18.64-1 |
| Second run | another Qubes OS 4.3.2 system in a KVM virtual machine: the same core packages, `qubes-core-dom0-linux` 4.3.26-1, dom0 kernel 6.18.66-2 |
| Other qubes | Fedora 44 qubes from `fedora-44-xfce`. The test's net qube had no uplink, and it was also the Linux end of the clipboard test and the source of the USB device. |

KSM was on at both KVM hosts. No result here depends on timing or memory. Whether dom0 had the newest packages from the `security-testing` repository was not checked.

The first run put the project's repository file and key into dom0 for the install, as the tester guide says, and removed them right after it. The second run installed with `qvm-template --keyring` and placed no file. The cleanup logs of the runs aren't published, because they list other work on the shared systems.

## Results

Logs are in `logs/` unless linked elsewhere. The second run's logs accompany their main findings.

| Area | What was done | Result | Log |
|---|---|---|---|
| Release files | second run: signed checksum list, package hash, package signature with and without the key; first run: repository metadata | good signatures by the project key, `SIGNATURES NOT OK` without it, metadata hashes match | [base errata log](../Nio692001__qubes-bsd-guests__openbsd-base-errata/logs/drop2-static-checks.log), lines 39 to 73; [image-inspection.log](logs/image-inspection.log), lines 2 to 5 |
| Install without the key | both runs: `qvm-template install` with dom0's own key ring | refused, `digests SIGNATURES NOT OK` | [install.log](logs/install.log), lines 93 to 97; [second run](../Nio692001__qubes-bsd-guests__openbsd-drop1-install-timeout/logs/drop2-install.log) |
| dom0 after the install | both runs | RPM key ring and package repositories unchanged; the package is not in dom0's RPM database | [install.log](logs/install.log), lines 210 to 214; [second run](../Nio692001__qubes-bsd-guests__openbsd-drop1-install-timeout/logs/drop2-install.log) |
| Package scripts | second run: `rpm -qp --scripts --triggers` | none | [base errata log](../Nio692001__qubes-bsd-guests__openbsd-base-errata/logs/drop2-static-checks.log), lines 74 and 75 |
| Image against source | first run: every file of the agent package and its overlay; second run: the 8 files behind this audit's findings | 53 of 54 agent files and 9 of 9 overlay files identical. The 54th is an empty file that the extraction tool didn't recover. 8 of 8 identical. | [image-inspection.log](logs/image-inspection.log), lines 433 to 436; [static-source-and-parity.log](logs/static-source-and-parity.log), lines 73 to 81 |
| Updates proxy for the template | first run: a login shell in the template, then `pkg_add -u` and `syspatch -c`, with a recording qube as the updates qube | the proxy variables point to the local forwarder, three requests to `cdn.openbsd.org` reached the recording qube, and the template refused to serve the updates proxy itself | [template.log](logs/template.log), lines 139 to 160 |
| The same in an app qube | first run | both proxy variables empty | [app-qube.log](logs/app-qube.log), lines 225 and 226 |
| User calls through `doas` | first run: the rules file in three kinds of qube | present in the GUI app qube and equal to the shipped rule set, absent in the template and in a net qube | [app-qube.log](logs/app-qube.log), lines 149 to 151; [template.log](logs/template.log), lines 96 and 97; [proxy-in-net-qube.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-updates-proxy/logs/proxy-in-net-qube.log), lines 84 to 89 |
| Calls that must fail | first run, as the user: a root shell, the file-copy wrapper with another service, the open wrapper with three bad targets | refused: `Operation not permitted` twice, `refused: bad qube name` twice, `refused: bad disposable template name` | [app-qube.log](logs/app-qube.log), lines 227 to 237 |
| A fixed call | first run, as the user: `qrexec-client-vm @default qubes.GetDate` through `doas` | ran, exit code 0. The [rule set](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/overlay-0618/usr/local/share/qubes/doas.conf.qubes#L8) allows exactly this command line. | [app-qube.log](logs/app-qube.log), lines 238 and 239 |
| `qvm-copy` as the user | first run, without switching any service on | the file arrived in the Fedora qube | [app-qube-continued.log](logs/app-qube-continued.log), lines 25 to 30 |
| Opening files and URLs from other qubes | first run: `qubes.OpenInVM` and `qubes.OpenURL` called from the Fedora qube | both exit 127, so the services are absent | [app-qube-continued.log](logs/app-qube-continued.log), lines 31 to 35 |
| No terminal at start | first run: the process list of a running app qube | no `xterm`; a placeholder `sleep` holds the session | [app-qube-continued.log](logs/app-qube-continued.log), lines 73 to 77 |
| Disk trim tool | first run: `qubes-fstrim` on the mounted private disk | refused with `mounted read-write`, exit code 1 | [app-qube-continued.log](logs/app-qube-continued.log), lines 89 to 92 |
| The project's fix for its security finding 2 | first run: in an OpenBSD net qube, the network setup script run a second time | packet filter rules have the same SHA-256 before and after, and the script logged that it left them to the net qube script | [proxy-in-net-qube.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-updates-proxy/logs/proxy-in-net-qube.log), lines 93 to 98 |
| The project's fix for its security finding 1 | first run: disassembly of the drop 2 kernel | the stop path of the block device driver calls `xen_bus_dmamap_tryunload`. The rest of the fix was read in its patch only. | [kernel-disassembly-excerpts.txt](logs/kernel-disassembly-excerpts.txt), line 52 |
| Clipboard, OpenBSD to Fedora | first run: a 25-byte text in the OpenBSD qube's clipboard, then `Ctrl+Shift+C` on its window and `Ctrl+Shift+V` on the Fedora window, sent as key events in dom0 | the text arrived, and dom0 emptied its clipboard after the paste | [clipboard.log](logs/clipboard.log), lines 18 to 51 |
| Clipboard, Fedora to OpenBSD | first run: the same the other way, after a short-lived clipboard owner had exited in the OpenBSD qube | the text arrived | [clipboard.log](logs/clipboard.log), lines 56 to 73 |
| Audio playback | first run: a 2.5-second 440 Hz tone played with `aucat -i`, recorded from dom0's dummy output | silence before; during playback a peak of 15999, with magnitude 7782.0 at 440 Hz against 33.5 at 880 Hz and 27.5 at 1000 Hz | [audio-and-usb.log](logs/audio-and-usb.log), lines 58 to 66 |
| Audio capture without a microphone | first run: two seconds of `aucat -o` in the OpenBSD qube | 65,760 frames, all zero | [audio-and-usb.log](logs/audio-and-usb.log), lines 68 and 69 |
| USB attach and detach | first run: a virtual 8 MB storage device from the Fedora qube, attached with `qvm-usb` | the driver node appeared, the disk showed up as `sd3`, and after the detach the import helper had exited and its state file was gone | [audio-and-usb.log](logs/audio-and-usb.log), lines 93 to 168 |
| USB read | first run: the same device attached again, first sector read from the raw disk | the marker text written into that sector came back | [usb-read-and-listener.log](logs/usb-read-and-listener.log), lines 18 to 35 |

The Fedora-to-OpenBSD test covers the case fixed by drop 2's GUI agent patch. A [comment in the patch](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/common/gui-agent-bsd/0001-gui-agent-drivers-build-on-OpenBSD.patch#L115-L122) explains that after an earlier clipboard owner had exited, a paste from dom0 could leave the guest with no owner.

The project's [audio notes](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/common/audio-sndio/README.md) say that a recording without an attached microphone gets no data from the audio qube. The all-zero recording fits that. The test says nothing about a live microphone in dom0.

## Tries that failed, and why

These tries failed because of the test setup and are not used as evidence:

- The clipboard tries in [app-qube-continued.log](logs/app-qube-continued.log), [audio-and-usb.log](logs/audio-and-usb.log) and [usb-read-and-listener.log](logs/usb-read-and-listener.log) left dom0's clipboard empty. The run in [clipboard.log](logs/clipboard.log) first turned off dom0's screen saver, which was active then, and passed. A fourth try with an empty clipboard is not published.
- The first sound try in [app-qube-continued.log](logs/app-qube-continued.log) failed because the tone file was never written.
- The USB read in [audio-and-usb.log](logs/audio-and-usb.log) picked an empty disk name, `sd2`, and read nothing. [usb-read-and-listener.log](logs/usb-read-and-listener.log) read `sd3`.
- In [app-qube.log](logs/app-qube.log) `qvm-copy` was refused, and the Linux app qube had not started. [app-qube-continued.log](logs/app-qube-continued.log) repeated the copy with the Fedora net qube as the target.

## Not covered

- A real microphone, a webcam, and USB devices other than storage.
- Images on the clipboard.
- Whether window icons appear in dom0. The icon sender ran as the user in the app qube.
- The network back-end and Xen device patches of the kernel. The first run read them without saving a log.
- Drop 1. It has the same sound and USB source, by the [source check](logs/static-source-and-parity.log) and the [comparison of the two tags](https://github.com/Nio692001/qubes-bsd-guests/compare/openbsd-drop1...openbsd-drop2), so those results probably hold for it.

## Files

| File | What it holds |
|---|---|
| [logs/install.log](logs/install.log) | first run: the install, the refusal without the key, and dom0 before and after |
| [logs/template.log](logs/template.log) | first run: the template, its update check, the updates proxy and the recording qube |
| [logs/app-qube.log](logs/app-qube.log) | first run: an app qube, its rules, sockets and logs, and the calls that must fail |
| [logs/app-qube-continued.log](logs/app-qube-continued.log) | first run: `qvm-copy`, the absent services, `qvm-open-in-vm` as root and as user, the trim tool, and failed clipboard, sound and USB tries |
| [logs/audio-and-usb.log](logs/audio-and-usb.log) | first run: sound playback and capture, USB attach and detach |
| [logs/usb-read-and-listener.log](logs/usb-read-and-listener.log) | first run: the USB read and a probe of a user listener |
| [logs/clipboard.log](logs/clipboard.log) | first run: both clipboard directions |
| [logs/image-inspection.log](logs/image-inspection.log) | first run: the image read on an analysis host |
| [logs/kernel-disassembly-excerpts.txt](logs/kernel-disassembly-excerpts.txt) | first run: calls in six functions of the drop 2 kernel |
| [logs/static-source-and-parity.log](logs/static-source-and-parity.log) | second run: source changes between the tags, and the files behind the findings compared with the image |
| `scripts/` | the first run's scripts behind these logs |

Despite its heading, the image-inspection log shows a call to `inflate_fast`, not a comparison with a patched zlib. The zlib comparison of the [advisory](../../advisories/04-community-projects/01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md) comes from drop 1, whose image converter has the same hash. The first run's release check isn't published, because its repository metadata lines compared the files with the wrong checksum. The image-inspection log repeats that check correctly in its first section.

The scripts are kept as they ran on throwaway test systems. Don't run them on a system you use: they install a template and create, start and remove qubes with fixed names.

## How the logs were prepared

The logs are as the scripts printed them, with these replacements:

| In the run | Here |
|---|---|
| the qube names of the runs | `obsd-app` for the OpenBSD app qube, `obsd-net` for the OpenBSD net qube, `test-net` for the Fedora net qube, `linux-app` for the Linux app qube, `proxy-observer` for the recording qube, `other-qube` for a qube of other work on the same system |
| internal run names in test markers, window names and file names | `TEST-01` and `TEST-02`, which keep the length of the markers |
| the policy file of the test | `29-test.policy` |
| local paths | `./` and `./work/` |
| host names of the analysis hosts | `analysis-host` |
| boot IDs | `<boot-id removed>` |

Qube names became shorter, so in the clipboard log the 16-byte size of dom0's source file no longer matches the name shown.

Models used: finding and first run by Gemini 4 Neon, second run by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
