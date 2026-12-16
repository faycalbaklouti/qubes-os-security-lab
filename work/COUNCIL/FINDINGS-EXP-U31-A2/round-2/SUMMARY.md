# Council FINDINGS-EXP-U31-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut exp-u31-2026-12-14.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 59 s |
| reader exp-u31-2026-12-14.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut README.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 49 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## exp-u31-2026-12-14.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U31-A2/round-2/cut-exp-u31-2026-12-14.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The kernel of the development branch, 6.18.62, answered them too." WITH "The kernel on `main`, 6.18.62, answered them too."
- REPLACE "The stubdomain repository, `QubesOS/qubes-vmm-xen-stubdom-linux`, on two branches." WITH "Two branches of `QubesOS/qubes-vmm-xen-stubdom-linux`."
- REPLACE "Verdict, kind and where it went" WITH "Verdict and status"
- REPLACE "The source has no limit. With 6.6.44, both systems answered frames with 9 and 12 tags, and the nested system did with 6.18.62 too." WITH "The source confirms no limit. Both systems answered 9- and 12-tag frames on 6.6.44, as did the nested system on 6.18.62."
- REPLACE "kernel update of the stubdomain package would bring those fixes in." WITH "stubdomain kernel update would include them."
- REPLACE "Not shown. The longest test frame had 12 tags and 334 bytes. The frames were accepted. Offset wrap wasn't tested." WITH "The frames were accepted, up to 12 tags and 334 bytes. Offset wrap wasn't tested."
- REPLACE "A lookup of that ID on kernel.org returned HTTP 404." WITH "kernel.org returned HTTP 404 for that ID."
- REPLACE "When an HVM has a net qube, its stubdomain connects to that net qube with xen-netfront." WITH "An HVM's stubdomain connects to its net qube via xen-netfront."
- REPLACE "link with the network card that QEMU emulates, and it runs a DHCP server for the guest." WITH "link to the card QEMU emulates and serves DHCP to the guest."
- REPLACE "than eight tags, which is the case the fix removes." WITH "than eight tags."
- REPLACE "The stubdomain then imports the device over USB/IP, and its kernel parses the replies from sys-usb." WITH "The stubdomain imports it over USB/IP. Its kernel parses replies from sys-usb."
- REPLACE "6.6.164 build, a USB disk was attached to an HVM through its stubdomain on both systems, and the guest read it." WITH "6.6.164 build, the HVM read a USB disk attached through its stubdomain on both systems."
- DELETE "Nobody checked that fix further."
- REPLACE "syntax error in the command string of the test ended the run after the USB read." WITH "syntax error in the test command ended the run after the USB read."
- REPLACE "Since 6.6.130 is the first 6.6 release with the restriction, an update of" WITH "An update of"

### Reader

1. This is an audit of the network and USB code in the Linux kernel that runs QEMU for Qubes OS 4.3 HVMs. It identifies three missing upstream fixes and a boot parameter needed to update the kernel. None of the findings has a demonstrated security impact.

2. The shipped kernel accepts more nested priority VLAN tags than newer kernels allow. It also lacks a USB/IP reply check and can leak memory when handling an overlong receive chain. These affect HVMs using emulated networking or USB passthrough through the stubdomain. Only the VLAN behavior was reproduced live. The boot failure affects the proposed kernel update, not the shipped package.

3. The change documents the findings, corrects earlier assessments and recommends updating the R4.3 stubdomain kernel with `xen_privcmd.unrestricted` enabled. It doesn't change the shipped kernel.

4. Upstream already has the three fixes. The 6.6.164 test build included them, but QEMU couldn't start the HVM without the parameter. With it, networking, audio and USB attachment worked on both systems. The findings stay in the tracker because no security impact was demonstrated and no user reports were found.

5. I'd check whether lifting the privcmd restriction is necessary for the stubdomain and what permissions that restores. I'd also ask whether the USB detach problem occurs with the shipped kernel, and whether the bare-metal detach and service-qube checks can be completed. I'd want the opening paragraph to distinguish testing the kernel version from `main` from testing the actual `main` package.

6. I would have skimmed or skipped these sentences:

   - “Later source checks identified the remaining versions and commits.”
   - “The test did show that the net qube can make the stubdomain strip more than eight tags.”
   - “The fix table of the first pass also lists CVE-2024-43883 ("usb: vhci-hcd: Do not drop references before new references are gained", 6.6.46) for the full kernel.”
   - “The parameter came with the update to Linux 6.18.62, commit `75aa467`.”
   - “The stubdomains in these runs had 128 or 144 MiB ([bare-metal log][bm], lines 29 and 167).”
   - “Later source checks confirmed some of the items, as noted.”
   - “The full kernel adds sys-usb over USB/IP, and its counts are 805, 222 and 123.”
   - “The first-pass notes omit the 99 reached fixes without a CVE (97 for the standard kernel).”
   - “Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.”

7. There is no collapsed “Testing and verification” section in the rendered text. I would open the linked proof for finding 3 because the boot parameter is the part of the recommendation that changes a security restriction, and the regression checks are incomplete.

## README.md

Cut text: `/srv/lanes/council/FINDINGS-EXP-U31-A2/round-2/cut-README.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Built with Linux 6.18.62, the kernel of the development branch `main`, the R4.3 package answered them too." WITH "The R4.3 package also answered them with Linux 6.18.62, the kernel of `main`."
- REPLACE "Built with Linux 6.6.164, it stopped after eight tags." WITH "With Linux 6.6.164, it stopped after eight tags."
- REPLACE "on the kernel command line of the stubdomain" WITH "on the stubdomain kernel command line"
- REPLACE "The USB detach was inconclusive on the nested system" WITH "USB detach was inconclusive on the nested system"
- REPLACE "Test build of the R4.3 package with the kernel version of `main`" WITH "R4.3 test build with the kernel of `main`"
- REPLACE "the last run on each system installs the shipped package again." WITH "the last run on each system restores the shipped package."
- REPLACE "the role names below replace the names unique to each run" WITH "the role names below replace each run's unique names"
- REPLACE "Bare metal only. An HVM that provides networking in place of a service qube." WITH "Bare metal only. HVM providing networking in place of a service qube."
- REPLACE "nested runs used test qubes that existed before them, and the topology logs list their settings. For example," WITH "nested runs used existing test qubes. The topology logs list their settings:"
- REPLACE "Every kernel answered the frames with 0, 2 and 8 tags and the last frame without tags." WITH "Every kernel answered the 0-, 2- and 8-tag frames and the final untagged frame."
- DELETE "Notes on these runs:"
- REPLACE "The net qube's kernel refused to send the first frame of the script, a 6-byte one (`errno=22`)." WITH "The net qube's kernel refused to send the first frame (6 bytes, `errno=22`)."
- REPLACE "Without the parameter, QEMU in the stubdomain reports an ioreq server creation failure at lines 4-6 of" WITH "Without the parameter, QEMU in the stubdomain fails to create an ioreq server (lines 4-6 of"
- REPLACE "[`nested-6.6.164-no-param-dm-console.log`](live/nested-6.6.164-no-param-dm-console.log):" WITH "[`nested-6.6.164-no-param-dm-console.log`](live/nested-6.6.164-no-param-dm-console.log)):"
- REPLACE "The driver's 6.6.129 history has neither commit" WITH "Neither commit appears in 6.6.129"
- REPLACE "The 6.6.44 listing is of a rebuild from the R4.3 sources, whose file the log names at line 3." WITH "The 6.6.44 listing comes from an R4.3 source rebuild (file named at line 3)."
- REPLACE "the VLAN check after the shipped package was installed again." WITH "the VLAN check after restoring the shipped package."
- REPLACE "the regression checks on the nested system." WITH "the nested regression checks."
- REPLACE "the repository checks by the verification, lines 1-57 of its log." WITH "the verifier's repository checks, log lines 1-57."
- REPLACE "A Windows HVM. The emulated-card case used the small Linux guest." WITH "A Windows HVM."

### Reader

1. This documents network and USB checks on the Qubes OS 4.3 stubdomain kernel and evaluates Linux 6.6.164 as a replacement. The test build limits VLAN nesting but needs an additional kernel parameter for HVMs to start. The tests demonstrated no security impact.

2. On the shipped kernel, the stubdomain answers DHCP requests from the net qube even with nine or twelve nested priority VLAN tags. This affects HVMs that retain their emulated network card and Linux HVMs during early boot. No harm to users was demonstrated.

3. The test build replaces Linux 6.6.44 with 6.6.164 and adds `xen_privcmd.unrestricted` to the stubdomain kernel command line. It includes four upstream fixes examined in the report. The README documents the experiment; it doesn't say that the shipped package will change.

4. Linux 6.6.164 includes all four fixes while staying on the existing kernel series. The newer 6.18.62 kernel still lacks two of them. Without the additional parameter, QEMU failed to create its ioreq server in the nested test.

5. I'd ask whether the broader privcmd permissions are acceptable for stubdomains, whether USB detach also fails on the shipped package, and whether the missing bare-metal checks can be completed. I'd also want to understand the unexplained 41-minute DHCP delay before drawing conclusions about 6.18.62.

6. I would have skimmed these sentences:

   > The audit notes give the verdicts.

   > Host names of the lab are replaced too, and so are paths that contain them or the run name.

   > Apart from these replacements, the files are as recorded.

   > The exact time is unknown.

   > The other bare-metal results come from before the error.

   > Hashes identify upstream commits.

   > Models used: builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

   > Written with AI assistance.

7. There is no collapsed “Testing and verification” section in the rendered README. The regression table and “Not tested” section are already visible. I'd read both before considering the kernel update.
