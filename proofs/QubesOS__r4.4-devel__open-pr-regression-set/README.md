# Nineteen open pull requests, run again on the R4.4 development packages (14 December 2026)

Seventeen of the nineteen bugs that these pull requests fix still reproduce on the Qubes OS R4.4 development packages. For qubes-core-admin-linux#255 the conditions are present, and qubes-core-agent-linux#712 could not run on this system.

The audit ran the reproducers of the pull requests against the unpatched development packages, which are built from `main`. Each pull request already has a record of its fix tested on 4.3.2, linked in the last column as "fix record". This run is part of the [R4.4 development audit of 14 December 2026](../../docs/audits/exp-u34-2026-12-14.md). All nineteen pull requests were still open on 15 December at 13:08 UTC.

## Results

| Pull request | What the run showed | Links |
|---|---|---|
| [core-admin#999]<br>`sec:mid`<br>reproduced | A firewall rule with a 75 s expiry was still enforced 122 s after it was added, with a qubesd restart in between. Three of three echo requests left the firewall qube. | [log][log-999]<br>[fix record][record-999] |
| [core-admin#1000]<br>`sec:high`<br>reproduced | A named disposable of a disposable template whose only rule is `drop` got no rule file. After a qubesd restart its rule list read `accept`, and three echo requests left the firewall qube. | [log][log-1000]<br>[fix record][record-1000] |
| [core-admin#1022]<br>`bug:mid`<br>reproduced | One features request with 24 values of 3,000 bytes ended two event clients in dom0 with `LimitOverrunError`. | [log][log-1022]<br>[fix record][record-1022] |
| [core-agent-linux#704]<br>`sec:mid`<br>reproduced | A port-range rule and an ICMP rule were added on top of an open TCP connection and a running ping. In the 23 s from 5 s after that change to the reset of the rules, 4,500 bytes and 45 ping replies got through. A new connection was rejected. | [log][log-704]<br>[fix record][record-704] |
| [core-agent-linux#705]<br>`bug:mid`<br>reproduced | The forward chain has policy accept. The test used virtual interfaces inside the net qube to simulate an uplink, a VPN interface, a second network card and a container bridge. Unsolicited pings from the uplink reached the other three, four of four each. | [log][log-705]<br>[fix record][record-705] |
| [core-agent-linux#710]<br>`bug:mid`<br>reproduced | IPv6 was off for a net qube, and the file that blocks IPv6 was not loaded. Its `ip6 qubes` table kept a forward chain with policy accept, next to one with policy drop in `ip6 qubes-firewall`. After three router advertisements from its uplink it took a global address and a default route. | [log][log-710]<br>[fix record][record-710] |
| [core-agent-linux#711]<br>`bug:mid`<br>reproduced | An existing UDP flow kept sending DNS queries to the old server: 25 after the server was changed, and 13 more after DNS was set to drop. An open TCP connection sent all 24 of its messages to the old server. | [log][log-711]<br>[fix record][record-711] |
| [core-agent-linux#712]<br>`sec:high`<br>not run | The system has no Arch Linux template. The two files that the pull request adds are not on `main`. | [source][source-712]<br>[fix record][record-712] |
| [core-agent-linux#715]<br>`sec:mid`<br>reproduced | Opening a desktop entry file in another qube ran its `Exec=` line there, with and without `--view-only`. | [log][log-715]<br>[fix record][record-715] |
| [core-qrexec#262]<br>`bug:mid`<br>reproduced | In the real policy directory, the policy file the service writes got mode 0600. In a sandboxed copy, a call with target `dom0` wrote a rule, and an argument with a plus sign wrote a line that the policy parser rejects. | [log][log-262]<br>[fix record][record-262] |
| [gui-daemon#190]<br>`bug:mid`<br>reproduced | Pasting a 2560x1600 clipboard image of 16,384,000 bytes into a qube ended that qube's GUI daemon. | [log][log-190]<br>[fix record][record-190] |
| [gui-daemon#193]<br>`sec:high`<br>reproduced | A test program in place of the qube's GUI agent kept a window override-redirect while the window manager framed it. In five of five trials the window covered most of its own title band. | [log][log-193]<br>[fix record][record-193] |
| [gui-daemon#198]<br>`sec:high`<br>reproduced | After the microphone was detached, the flag that turns audio input on stayed set for several seconds, with a slow reader and with a stalled one. The test then played a marker pattern into dom0's sound server, after the detach, and the slow reader received audio from it. | [log][log-198]<br>[fix record][record-198] |
| [gui-daemon#200]<br>`bug:mid`<br>reproduced | Cork commands from a test program in the qube, sent after its playback stream had closed, aborted the qube's audio process in dom0. A flood of 500,000 uncork commands made the memory of that process grow. | [guest log][guest-200]<br>[daemon log][daemon-200]<br>[core dump][abort-200]<br>[flood log][flood-200]<br>[fix record][record-200] |
| [core-admin-client#545]<br>`bug:mid`<br>reproduced | Verify-only reported success for a backup without its private volume and for one with a tar error. An oversized XML comment raised an unhandled parser error, and heavy scrypt parameters ran into the 60 s limit of the test. | [log][log-545]<br>[fix record][record-545] |
| [core-admin-client#546]<br>`sec:low`<br>reproduced | The test tried to install two crafted template packages with signature checking off, as in the fix record. The first install exited 1 after it had cut a dom0 user file from 1,984 to 512 bytes. The second exited 0, and the new template's root volume held the first 1 MiB of another dom0 file. | [log][log-546]<br>[fix record][record-546] |
| [usb-proxy#66]<br>`bug:mid`<br>reproduced | A non-hex interfaces value from a USB qube made `qvm-usb list` exit 1. So did `qvm-start` of a qube with a USB assignment, although that qube had booted and was still listed as running ([journal](u66/qubesd-journal-66.log#L55-L108)). | [log][log-66]<br>[fix record][record-66] |
| [core-admin-linux#254]<br>`sec:mid`<br>reproduced | dom0 trusts six package keys, and its one enabled Qubes repository names one of them. Two download-only updates each took a package signed with an R4.3 key from a stand-in UpdateVM, one with the release key and one with the unstable key. | [log][log-254]<br>[fix record][record-254] |
| [core-admin-linux#255]<br>`sec:mid`<br>conditions only | dom0 has an LVM devices file, and neither initramfs image contains it. The run did not repeat the boot from the root filesystem of a second disk. | [log][log-255]<br>[fix record][record-255] |

[core-admin#999]: https://github.com/QubesOS/qubes-core-admin/pull/999
[log-999]: logs/999-r44-stock.log
[record-999]: ../QubesOS__qubes-core-admin__999/README.md
[core-admin#1000]: https://github.com/QubesOS/qubes-core-admin/pull/1000
[log-1000]: logs/1000-r44-stock.log
[record-1000]: ../QubesOS__qubes-core-admin__1000/README.md
[core-admin#1022]: https://github.com/QubesOS/qubes-core-admin/pull/1022
[log-1022]: 1022/live-r44.log
[record-1022]: ../QubesOS__qubes-core-admin__features-request-events/README.md
[core-agent-linux#704]: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
[log-704]: logs/704-r44-stock-verify.log
[record-704]: ../QubesOS__qubes-core-agent-linux__704/README.md
[core-agent-linux#705]: https://github.com/QubesOS/qubes-core-agent-linux/pull/705
[log-705]: logs/705-r44-stock.log
[record-705]: ../QubesOS__qubes-core-agent-linux__705/README.md
[core-agent-linux#710]: https://github.com/QubesOS/qubes-core-agent-linux/pull/710
[log-710]: logs/710-r44-stock.log
[record-710]: ../QubesOS__qubes-core-agent-linux__710/README.md
[core-agent-linux#711]: https://github.com/QubesOS/qubes-core-agent-linux/pull/711
[log-711]: logs/711-r44-stock.log
[record-711]: ../QubesOS__qubes-core-agent-linux__711/README.md
[core-agent-linux#712]: https://github.com/QubesOS/qubes-core-agent-linux/pull/712
[source-712]: source-checks-712.log
[record-712]: ../QubesOS__qubes-core-agent-linux__712/README.md
[core-agent-linux#715]: https://github.com/QubesOS/qubes-core-agent-linux/pull/715
[log-715]: 715/f01-r44-stock.log
[record-715]: ../QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md
[core-qrexec#262]: https://github.com/QubesOS/qubes-core-qrexec/pull/262
[log-262]: log262/run.log
[record-262]: ../QubesOS__qubes-core-qrexec__262/README.md
[gui-daemon#190]: https://github.com/QubesOS/qubes-gui-daemon/pull/190
[log-190]: 190/t190-r44.log
[record-190]: ../QubesOS__qubes-gui-daemon__190/README.md
[gui-daemon#193]: https://github.com/QubesOS/qubes-gui-daemon/pull/193
[log-193]: 193/t193-r44.log
[record-193]: ../QubesOS__qubes-gui-daemon__193/README.md
[gui-daemon#198]: https://github.com/QubesOS/qubes-gui-daemon/pull/198
[log-198]: 198/t198-r44.log
[record-198]: ../QubesOS__qubes-gui-daemon__198/README.md
[gui-daemon#200]: https://github.com/QubesOS/qubes-gui-daemon/pull/200
[guest-200]: 198/logs/200-pd-guest.log#L4-L7
[daemon-200]: 198/logs/pacat-200pd.log#L26-L29
[abort-200]: 198/coredump-200pd.log
[flood-200]: 198/t200-flood-r44.log
[record-200]: ../QubesOS__qubes-gui-daemon__200/README.md
[core-admin-client#545]: https://github.com/QubesOS/qubes-core-admin-client/pull/545
[log-545]: r545-run.log
[record-545]: ../QubesOS__qubes-core-admin-client__545/README.md
[core-admin-client#546]: https://github.com/QubesOS/qubes-core-admin-client/pull/546
[log-546]: 546/f01-r44-before.log
[record-546]: ../QubesOS__qubes-core-admin-client__qvm-template-regular-files/README.md
[usb-proxy#66]: https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/66
[log-66]: u66/f01-r44-stock.log
[record-66]: ../QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md
[core-admin-linux#254]: https://github.com/QubesOS/qubes-core-admin-linux/pull/254
[log-254]: 254/run.log
[record-254]: ../QubesOS__qubes-core-admin-linux__254-keyring/README.md
[core-admin-linux#255]: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
[log-255]: 255/check255-r44.log
[record-255]: ../QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md

Where a normal-use check ran to its end, it passed. Normal-use checks were incomplete for four pull requests, and the notes below name them. In core-admin#1000, a disposable was gone after qubesd restarted, so its check of the bug could not run.

## What was tested, and how it relates to main

| Repository | Package on the system | Source it matches |
|---|---|---|
| qubes-core-admin | `qubes-core-dom0-4.4.1-1.96` | `e4f81ba169bc`: 5 files identical |
| qubes-core-admin-client | `qubes-core-admin-client-4.4.3-1.64` | `9bd168a0688e`: 3 files identical |
| qubes-core-qrexec | `qubes-core-qrexec-dom0-4.4.2-1.23` | `af105736920a`: 1 file, first line rewritten |
| qubes-app-linux-usb-proxy | `qubes-usb-proxy-dom0-4.3.8-1.13` | `4591e95c053a`: 1 file identical |
| qubes-core-admin-linux | `qubes-core-dom0-linux-4.4.1-1.30` | `f2120f69f8fa`: 2 files identical, 1 with its first line rewritten |
| qubes-core-agent-linux | `qubes-core-agent-4.4.2-1.42` in `fedora-44-xfce` | `573c5c057134`: 5 files identical, 3 with their first line rewritten |
| qubes-gui-daemon | `qubes-gui-daemon-4.4.0-1.14` and `qubes-audio-daemon-4.4.0-1.14` | compiled code, so only the package changelog links it to the source |

The packages under test are the unmodified ones from the development testing repository. For the script and Python files under test, the run compared each installed file with `main` at the commit in the table. Sixteen of the 21 files are byte-identical. The other five differ only in their first line, because RPM rewrites the interpreter path when it builds a package. The pin logs show the comparison: [dom0](logs/pin-dom0-vs-main.log), [template](logs/pin-vm-vs-main.log), [GUI packages](logs/pin-gui-binaries.log).

[source-checks.log](source-checks.log) repeats the comparison from the source side. It prints each file's hash at the tested commit, and for the five files also the hash with the first line rewritten. Four of those match the 12-character prefixes in the pin logs. The fifth file is installed under another path, and its hash matches the full hash in the [705 log](logs/705-r44-stock.log#L25). In `source-checks.log`, `origin/main` had not changed any of the 21 files at the last fetch of each clone, between 15:47 and 20:26 UTC on 14 December.

The two GUI packages are compiled. Their changelog ends at two commits, `fba5824` and `b729c6e`. Both are parents of the merge commit at the head of the main branch.

So the result holds for `main` as far as these files go. It says nothing about a fix that might sit in another file or land later.

## Test inputs

Some cases need inputs that the lab made for the test:

- 193, 198 and 200 run a test program inside the qube in place of its GUI or audio agent, standing in for a compromised qube. The sources are in the fix records ([t42_guest_icccm.c](../QubesOS__qubes-gui-daemon__193/t42_guest_icccm.c), [l2pa_guest.c](../QubesOS__qubes-gui-daemon__198/l2pa_guest.c)). The compiled programs are not in this folder. The 193 and 198 logs print the SHA-256 of the program in dom0, taken before the copy attempt. For 198 that copy failed with `Text file busy` ([line 11](198/t198-r44.log#L11)). So the program that ran in that qube, for 198 and for the 200 abort case, was a copy already there. Its hash is not on record. The 200 flood ran in a fresh qube, and its log prints no hash of the program.
- 198 plays a marker pattern into dom0's sound server with [painject.py](198/painject.py).
- 546 uses three template packages that [build546.sh](546/build546.sh) builds: two crafted ones and a normal one for the normal-use check. Their sums are in [rpm-sha256.txt](546/rpms/rpm-sha256.txt).
- 254 serves three published, signed packages from a stand-in download script, [fake-download.sh](254/in/fake-download.sh). Their sums are in [SHA256SUMS](254/in/SHA256SUMS).

## Notes on single rows

- core-agent-linux#704, the one unexplained observation. In an earlier run of the same script a new connection opened 27 s after the rules were tightened ([lines 53 to 54](logs/704-r44-stock.log#L53-L54)). That run did not record the firewall state at that moment, so the cause is unknown. It did not happen again in 11 later probes: 3 in this run ([diagnostic](logs/diag-704-c.log), [final](logs/704-r44-stock-verify.log)) and 8 in the [re-check](recheck/r44v_s6.log). The same AI model ran the two follow-up runs and the re-check, so for this probe the re-check is not independent. The re-check's first try of this probe failed on a shell quoting error and counts nothing ([lines 171 to 194](../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L171-L194)).
- core-agent-linux#704 and #711, the word `[OFFLOAD]` in the connection tracking lines. The net qube moves established flows to a flow table. That is not new in R4.4: the script that sets it up is identical on `release4.3` and `main` ([source](source-checks.log#L122-L125)).
- core-admin-client#545, the restore check. The script looked for the restored qube under the wrong name and printed `restored qube: none`, although the restore itself exited 0 ([lines 48 to 53](r545-run.log#L48-L53)). The published log is from a separate run, between 14:49 and 14:54 UTC. The chain run of this case at 14:45 ([progress](logs/chain2.progress#L9-L10)) left no log of its own here. The re-check restored a backup on a fresh copy of the system. The restored qube had the drop-ICMP rule, and the hash of the marker file matched ([lines 195 to 217](../QubesOS__r4.4-devel__install-from-weekly-iso/recheck/r44v_verify_live.log#L195-L217)).
- core-admin#1000, the normal-use backup and restore. The backup exited 0, and the restore exited 2. The script passed `--yes` to the restore command, which has no such option on the main branch ([source](source-checks.log#L102-L121)).
- core-admin#1000, the disposable started with `qvm-run --dispvm`. Before the qubesd restart it had no rule file either, and no echo request left the firewall qube while it ran ([lines 32 to 35](logs/1000-r44-stock.log#L32-L35)). After the restart it no longer existed, so its check could not run ([lines 41 to 49](logs/1000-r44-stock.log#L41-L49)). While the case waited for the restart, the USB case ran, and its journal shows a failed kill of this disposable with the USB error ([lines 122 to 129](u66/f01-r44-stock.log#L122-L129)). The cause was not investigated.
- gui-daemon#190, the normal-use checks were inconclusive. The GUI daemon of the target qube had not come back after it died, so the small-image and text checks that follow could not show a paste ([lines 28 to 72](190/t190-r44.log#L28-L72)).
- core-admin-linux#254, the normal download check was skipped. The net qube, an HVM, did not boot under the host load at the time ([line 31](254/run.log#L31)), so there was no network. The three stand-in cases need none. Nothing was installed: the run stops after the download.
- core-admin#1022, the two clients did not end at the same check. At the first check after the request the listener had exited and `qvm-start-daemon` was still running. At the next check it had exited too, with the same exception in its log.
- core-admin#1022, the normal-use check did not complete. The shutdown of the test qube timed out, and the start that followed failed because the qube was still running. The normal features request could not reach the qube ([lines 33 to 45](1022/live-r44.log#L33-L45)).
- gui-daemon#193, the normal-use check. A normal terminal window was framed and not override-redirect ([log](193/t193-regress-r44.log)). The first lookup in that log failed because it read only the old title property.
- gui-daemon#200, the flood log. [t200-flood-fresh.sh](198/t200-flood-fresh.sh) wrote it, in a fresh qube. [t200-flood-r44.sh](198/t200-flood-r44.sh) writes to the same file name, and none of its output is kept.
- Logs with `attempt1` in their name are first tries that failed for a reason in the test setup, which the name states. They are kept so the set is complete.

## Setup

The system is the one described in the [install record](../QubesOS__r4.4-devel__install-from-weekly-iso/README.md): Qubes release 4.4.1 (Rdevel), Xen 4.22.0, dom0 kernel `6.18.66-2.qubes.33.fc41`, in a KVM virtual machine. KSM was on at the outer host, so these runs do not establish performance or memory figures. Where a row gives an elapsed time, it describes that run only. Where a bug shows as memory growth, this page states the behaviour, and the figures stay in the logs.

The regression cases ran in one boot of the system, between 13:32 and 16:32 UTC. Two chains of cases ran side by side, and some cases ran next to them, so cases overlapped in time. The re-check used a fresh copy, booted from 17:43 UTC. The host was under heavy load during the regression runs: the settings script names about 60% CPU steal ([overlay-settings.sh](overlay-settings.sh)). For that reason the system ran with longer boot timeouts and without preloaded disposables, and the Whonix and USB qubes were set not to start at boot ([settings](logs/overlay-settings.log)).

The scripts record how each case ran. Some need the test inputs above, and the helper files in [admin/](admin/) and [agent/](agent/), which the firewall and network cases share. [run-net-r44.sh](run-net-r44.sh) and [run-chain2-r44.sh](run-chain2-r44.sh) show the order used.

## Which pull requests were in the set

The candidate list covered eight repositories: the seven above and qubes-core-qubesdb. It held 44 pull requests as of about 09:55 UTC on 14 December. A candidate went into the set if it was ours, open, and carried a security tag or `bug:mid`. That gave 19. One of them, qubes-core-agent-linux#712, could only be checked in the source.

<details>
<summary>The 25 candidates that were left out, by reason</summary>

- `bug:low` (12): qubes-core-admin#1011 and #1023, qubes-core-agent-linux#714, qubes-core-qrexec#256, #257 and #261, qubes-core-qubesdb#88 and #89, qubes-gui-daemon#191, #195, #196 and #199.
- Performance (4): qubes-core-agent-linux#707 and #709, qubes-core-qrexec#259, qubes-gui-daemon#197.
- Features (2): qubes-core-admin#997, qubes-core-agent-linux#703.
- Closed (3): qubes-core-agent-linux#706, qubes-core-qrexec#258 and #260.
- By other contributors (4): qubes-core-agent-linux#708 and #713, qubes-gui-daemon#192 and #194.

</details>

Thirteen more of our pull requests in these repositories were not on the candidate list. They were opened between 10 and 14 December, and five of them carry a security tag.

<details>
<summary>The 13 pull requests that were not on the candidate list</summary>

- qubes-core-admin: #1024, #1025, #1026, #1029, #1030, #1032, #1033 (closed since, not merged) and #1036.
- qubes-core-agent-linux: #716.
- qubes-core-qrexec: #263.
- qubes-gui-daemon: #201.
- qubes-core-admin-linux: #251 and #253.

</details>

[The list of submissions](../../docs/submissions.md) has their titles and tags.

## What was not tested

- Any fix. This run shows the unpatched behaviour only.
- A comparison with 4.3.2. The run checked whether each bug is present, not whether it is larger or smaller there.
- Bare metal, performance comparisons and precise memory accounting.
- The wrong-disk boot of qubes-core-admin-linux#255 and the Arch Linux case of qubes-core-agent-linux#712.
- Complete normal-use checks for four pull requests, named in the notes.
- The core-admin#1000 check of a disposable that no longer existed after qubesd restarted.

## Names and substitutions in the logs

The logs keep the command output except for these substitutions, and their line counts are unchanged. Lab host names read `lab host`. Test qubes are called `test-` plus their role, so the firewall qube under test is `test-fws`. The audit's run directory reads `r44-audit`, and run names of earlier audits lost their prefix. The test system's own name reads `r44`, also inside the names of test services such as `test.R44Reg`. One script was renamed, to `254/run254-r44.sh`, together with its one mention in another script.

Models used: testing by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.
