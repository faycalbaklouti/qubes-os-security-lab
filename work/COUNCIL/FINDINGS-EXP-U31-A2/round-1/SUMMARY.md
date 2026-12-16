# Council FINDINGS-EXP-U31-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut exp-u31-2026-12-14.md: openai/gpt-6.3-astra | 21 cuts applied, 1 not found | - | - | 47 s |
| reader exp-u31-2026-12-14.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut README.md: openai/gpt-6.3-astra | 31 cuts applied, 4 not found | - | - | 52 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## exp-u31-2026-12-14.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U31-A2/round-1/cut-exp-u31-2026-12-14.md` (21 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The kernel of the development branch, 6.18.62, answered such requests too." WITH "The development kernel, 6.18.62, answered them too."
- REPLACE "has a demonstrated security impact, so all of them stay in this tracker." WITH "has a demonstrated security impact, so all stay in this tracker."
- REPLACE "The receive path of the kernel from the net qube" WITH "The kernel's receive path from the net qube"
- DELETE "The audit ran in two passes."
- REPLACE "The tests used four stubdomain packages. One is the shipped 4.3.4-1. The others are test builds of the R4.3" WITH "The tests used four stubdomain packages: the shipped 4.3.4-1 and three test builds of the R4.3"
- REPLACE "Later source checks settled the versions and commits that neither pass had pinned down." WITH "Later source checks identified the remaining versions and commits."
- REPLACE "Rated `bug:mid` by the first pass and `bug:low` after verification." WITH "Lowered from `bug:mid` to `bug:low` after verification."
- DELETE "A note for a future update."
- DELETE "So they stay in this tracker."
- REPLACE "The 6.6.44 disassembly is of a rebuild from the R4.3 sources." WITH "The disassembly used a 6.6.44 rebuild from R4.3 sources."
- REPLACE "The frames were accepted, and no offset wrap was tested." WITH "The frames were accepted. Offset wrap wasn't tested."
- REPLACE "Every kernel answered the frames with 0, 2 and 8 tags." WITH "Every kernel answered frames with 0, 2 and 8 tags."
- REPLACE "The [proof folder][vlan] has the counts, the logs and the steps to" WITH "The [proof folder][vlan] has counts, logs and steps to"
- DELETE "The verification lowered the rating from `bug:mid` to `bug:low`."
- REPLACE "A stubdomain with the full kernel logs `vhci_hcd` lines in its console log when it starts." WITH "At startup, the full kernel logs `vhci_hcd` lines to the stubdomain console."
- REPLACE "In the test runs, the toolstack passed an empty command line to the stubdomain kernel." WITH "In the tests, the toolstack passed an empty command line to the stubdomain kernel."
- DELETE "The shipped packages are not affected."
- REPLACE "The [earlier audit of this kernel][u24] already lists CVE-2026-99057." WITH "The [earlier kernel audit][u24] lists CVE-2026-99057."
- REPLACE "The notes of the first pass don't cover the 99 reached fixes without a CVE (97 for the standard kernel)." WITH "The first-pass notes omit the 99 reached fixes without a CVE (97 for the standard kernel)."
- REPLACE "The later source check confirmed these R4.3 settings ([source check][cp]):" WITH "The [later source check][cp] confirmed these R4.3 settings:"
- REPLACE "These rest on the reading of the first pass only:" WITH "Only the first pass checked these:"

### Reader

1. This is an audit of the network and USB code in the kernel that runs the device model for Qubes OS 4.3 HVMs. It identifies missing upstream fixes and tests a newer kernel, including a compatibility change needed to start HVMs. None of the findings demonstrated a security impact.

2. An HVM's net qube can send frames with more priority VLAN tags than newer kernels accept. The shipped kernel also lacks a USB/IP reply check and a fix for a memory leak that could stop an individual HVM. The latter two problems were identified in code, not reproduced live. No affected user reports were found.

3. The document records the findings and recommends updating the R4.3 stubdomain kernel with `xen_privcmd.unrestricted` enabled. It reports tests of Linux 6.6.164. It doesn't ship a kernel update.

4. Upstream stable kernels already contain the fixes. Without the additional parameter, the tested kernel booted but QEMU couldn't create its I/O request server, leaving the HVM unresponsive. The development branch already uses that parameter.

5. I'd check whether lifting the privcmd restriction has implications for isolation and whether the update can work with narrower permissions. I'd also want the USB detach and bare-metal service-qube checks completed before merging a kernel update. For the audit document itself, I'd check that the proof links support the distinction between reproduced behavior and source findings.

6. I would have skimmed these sentences:

   - “Both were still the branch heads on 16 December 2026.”
   - “Later source checks identified the remaining versions and commits.”
   - “Their logs are in the proof folder.”
   - “A lookup of that ID on kernel.org returned HTTP 404.”
   - “The full kernel adds sys-usb over USB/IP, and its counts are 805, 222 and 123.”
   - “The first pass reported no further findings among the other CVE fixes.”
   - “The DHCP server has a pool of one address and `/dev/null` as its lease file.”
   - “It is BusyBox `udhcpd` 1.36.1.”
   - “Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.”

7. There is no collapsed “Testing and verification” section in the rendered text. I would open the linked regression checks, particularly to understand the USB detach result and the difference between the two test systems.

## README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U31-A2/round-1/cut-README.md` (31 cuts applied, 4 not found in the text).

### Cuts

- REPLACE "The times in these logs describe single runs. They aren't performance measurements." WITH "These are single-run times, not performance measurements."
- DELETE "It only puts that kernel version into the R4.3 package."
- REPLACE "The runs used names unique to the run." WITH "Each run used unique names."
- REPLACE "HVM that keeps the emulated network card, an rtl8139." WITH "HVM that keeps the emulated rtl8139 network card."
- REPLACE "Bare metal only. An HVM that provides network, in place of a service qube." WITH "Bare metal only. An HVM that provides networking in place of a service qube."
- REPLACE "Nested system only. Its service qubes, both `virt_mode=hvm`." WITH "Nested system only. Both service qubes use `virt_mode=hvm`."
- REPLACE "The scripted 6.18.62 run in `nested-four-arms.log` stopped at that package, because the runner saw no DHCP ACK" WITH "The 6.18.62 run in `nested-four-arms.log` stopped because the runner saw no DHCP ACK"
- REPLACE "The probe then ran on the same running qube." WITH "The probe then ran on that same qube."
- REPLACE "The kernel of the net qube refused to send the 6-byte frame that the script tries first (`errno=22`)." WITH "The net qube's kernel refused to send the script's first 6-byte frame (`errno=22`)."
- REPLACE "When the device went away is unknown." WITH "The exact time is unknown."
- REPLACE "The same HVM ran on the nested system with the 6.6.164 build, first with the parameter and then without it." WITH "The same nested HVM ran 6.6.164 first with the parameter, then without it."
- REPLACE "Without the parameter, QEMU in the stubdomain reports that it failed to create its ioreq server, at lines 4-6 of" WITH "Without the parameter, QEMU in the stubdomain reports an ioreq server creation failure at lines 4-6 of"
- REPLACE "The guest then answered neither ping nor the control shell of the test, at lines 142-144 of" WITH "The guest then answered neither ping nor the test shell, at lines 142-144 of"
- REPLACE "The history of the driver at 6.6.129 has neither commit" WITH "The driver's 6.6.129 history has neither commit"
- REPLACE "The two runs differ in this parameter, so that restriction is the likely reason QEMU fails." WITH "Only the parameter differed, so the restriction likely explains QEMU's failure."
- REPLACE "The device model arguments of the HVM carry the" WITH "The HVM's device model arguments carry the"
- REPLACE "These checks ran with the 6.6.164 build that has the parameter." WITH "These checks used 6.6.164 with the parameter."
- REPLACE "The tone is 2.5 seconds of 440 Hz, set at lines 8-11 of" WITH "The tone lasts 2.5 seconds, set at lines 8-11 of"
- REPLACE "On bare metal, the run stopped after the USB read. The guest printed the test marker at line 219." WITH "On bare metal, the guest printed the USB test marker at line 219."
- REPLACE "The script stops at the first failed command, and its exit handler installed the shipped package again (line 221)." WITH "The script stops on the first failure. Its exit handler restored the shipped package (line 221)."
- REPLACE "The hashes are upstream commits. The version in parentheses is the first 6.6.y release with the fix, from the" WITH "Hashes identify upstream commits. Parentheses give the first fixed 6.6.y release, from the"
- REPLACE "The usbip check also shows in the machine code, in" WITH "The usbip check appears in the disassembly in"
- REPLACE "The 6.6.164 test build sets the count to 0 when it is negative or larger than the count of the URB" WITH "The 6.6.164 test build zeros negative counts and counts above the URB's original count"
- REPLACE "These counts leave out the 427 commits whose bug came after 6.6.44" WITH "These counts exclude 427 commits for bugs introduced after 6.6.44"
- REPLACE "the 6.18.62 check. It keeps lines 8-194 of the recording." WITH "the 6.18.62 check, lines 8-194 of the recording."
- REPLACE "console lines of the stubdomain with the build without the parameter." WITH "stubdomain console output without the privcmd parameter."
- REPLACE "the runner of the VLAN check on the nested system" WITH "the nested VLAN test runner"
- REPLACE "the runner of the regression checks on the nested system" WITH "the nested regression test runner"
- REPLACE "the runner of the bare-metal run" WITH "the bare-metal test runner"
- REPLACE "the searches for earlier reports and more tag checks, by the verification." WITH "the verifier's searches for earlier reports and further tag checks."
- REPLACE "It leaves out lines 29-147 of its log, which quote logs of the first pass that are in this folder." WITH "It omits lines 29-147, which quote first-pass logs in this folder."

### Reader

1. The README compares the shipped Qubes OS 4.3 stubdomain kernel with two newer kernels built into the same package. It shows that Linux 6.6.164 limits how many priority VLAN tags the network stack processes and documents what else worked when running that kernel. The tests demonstrated no security impact.

2. On Qubes OS 4.3, a net qube can send DHCP requests with 9 or 12 priority VLAN tags and receive replies from an HVM's stubdomain while its emulated network card is connected. The shipped kernel also lacks several upstream fixes. No resulting harm to users was demonstrated.

3. The test build replaces Linux 6.6.44 with 6.6.164 and adds `xen_privcmd.unrestricted` to the stubdomain kernel command line. It stops answering the requests with 9 and 12 tags. The README documents the experiment; it doesn't say that the shipped package will change.

4. Linux 6.6.164 includes all four upstream fixes listed in the table. The newer 6.18.62 kernel lacks both network limits. Without the additional command-line parameter, QEMU failed to create its ioreq server and the tested HVM didn't start.

5. I'd ask whether lifting the privcmd restriction is acceptable for the stubdomain and whether the HVM startup failure has been conclusively attributed to that restriction. I'd also want the bare-metal regression run completed, the nested USB detach result resolved, and the full 6.6.164 kernel configuration published alongside the standard one.

6. I would have skimmed these sentences:

   > The [audit notes](../../docs/audits/exp-u31-2026-12-14.md) give the verdicts.

   > These are single-run times, not performance measurements.

   > Each run used unique names.

   > Host names of the lab are replaced too, and so are paths that contain them or the run name.

   > For example, line 123 of [`nested-topology-6.6.164-pv.log`](live/nested-topology-6.6.164-pv.log) gives the template of the PV HVM.

   > Line 80 of [`nested-topology-6.6.164-no-param-emu.log`](live/nested-topology-6.6.164-no-param-emu.log) shows the rtl8139.

   > The tone lasts 2.5 seconds, set at lines 8-11 of [`gen_tone.py`](scripts/gen_tone.py).

   > The boot ID and packages of that host are the last lines of [`verifier-kernel-tag-checks.log`](source/verifier-kernel-tag-checks.log).

   > The `no-param` logs are of the build without the privcmd parameter.

   > Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

7. There is no collapsed “Testing and verification” section in the rendered README. The evidence is already visible. I would go straight to the regression table and the “Not tested” section to decide whether the build is ready for consideration.
