# Council DOCS-ADV-02-2-A2-38, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 40 s |
| reader 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-38/round-1/cut-38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The stubdomain of every HVM qube on Qubes OS 4.3.2 runs QEMU 9.0.2, which lacks fixes that upstream QEMU made in 9.1 to 11.1 for devices that Qubes HVMs use." WITH "Every Qubes OS 4.3.2 HVM stubdomain runs QEMU 9.0.2, which lacks upstream fixes from 9.1 to 11.1 for devices these qubes use."
- DELETE "Qubes `main` (R4.4) moves the stubdomain to QEMU 11.1.3."
- REPLACE "The `xen-usb` bugs are in code that Qubes builds but doesn't use, and this audit reported them to the Xen security team." WITH "Qubes builds `xen-usb` but doesn't use it."
- REPLACE "A full QEMU build, `qtest` runs of the real binary, 43 upstream device suites and sanitizer tests. Not booted as a stubdomain in dom0." WITH "Full QEMU build, real-binary `qtest` and sanitizer tests. Not booted as a stubdomain in dom0."
- REPLACE "What goes wrong in devices that Qubes HVMs use" WITH "Devices Qubes HVMs use"
- REPLACE "These devices, `nec-usb-xhci` and `usb-host` through `host-libusb`, serve `qvm-usb`." WITH "`qvm-usb` uses `nec-usb-xhci` and `usb-host` through `host-libusb`."
- REPLACE "Qubes starts the `-full` stubdomain only for a qube with the `audio-model` or `stubdom-qrexec` feature, as the [hostile review][review] records." WITH "Qubes starts the `-full` stubdomain only for qubes with `audio-model` or `stubdom-qrexec` ([review][review])."
- REPLACE "The R4.3 HVM GUI agent leaks grant pages" WITH "R4.3 HVM GUI agent"
- REPLACE "Qubes `libxl` doesn't instantiate these QEMU 9.0.2 devices, so the fixes are hardening only." WITH "These are hardening fixes for QEMU 9.0.2 devices that Qubes `libxl` doesn't instantiate."
- REPLACE "So a compromised stubdomain can reach bugs from a stubdomain into Xen or dom0 directly:" WITH "A compromised stubdomain can directly reach these bugs in Xen or dom0:"
- REPLACE "The packages and sources tested were" WITH "Tested packages and sources:"
- REPLACE "The fixes taken from upstream are credited to upstream QEMU:" WITH "Upstream QEMU fixes:"
- REPLACE "The others are Qubes-specific fixes for" WITH "The Qubes-specific fixes cover"
- REPLACE "The reasons for each patch are in the [record of unsent patches of 12 December 2026][nsa]." WITH "See the [12 December 2026 record of unsent patches][nsa] for the reasons."
- DELETE "A separate check asked whether these QEMU bugs could give a guest control of Xen's or dom0's instruction pointer, or of callbacks in its own stubdomain."
- REPLACE "What the check found, the proof files and the command to re-run it" WITH "Results, proof files and how to repeat the check"
- DELETE "The proof files its result in two tiers."
- REPLACE "To re-run it from a clone of this repository:" WITH "From a clone of this repository, run:"
- REPLACE "On 18 December 2026 the upstream table was brought up to date from this repository's submission records." WITH "Upstream table updated 18 December 2026 from this repository's submission records."
- REPLACE "The hostile review and the coverage ledger (links)" WITH "Hostile review and coverage ledger"

### Reader

1. This advisory covers missing QEMU device fixes in Qubes OS 4.3.2 and a framebuffer memory leak in its HVM GUI agent. It explains which devices Qubes actually uses and why the demonstrated failures remain confined to the affected qube's stubdomain.

2. An HVM guest can make its own QEMU read beyond a buffer or crash. Guests using the `-full` stubdomain also face USB device bugs. Changing display modes leaks grant pages, although the report doesn't establish how quickly that affects users. No escape into Xen or dom0 was demonstrated.

3. The repository provides patches that backport upstream QEMU fixes, release old framebuffer pages, and correct PCI passthrough and stubdomain helper bugs. It also includes hardening patches for devices Qubes doesn't use. The R4.3 backports haven't been submitted upstream.

4. The backports bring existing upstream fixes to the older QEMU version shipped in R4.3. Stubdomain isolation limits the immediate impact, but fixing these bugs removes potential first steps in a larger attack. Why backport individual fixes rather than upgrade QEMU on R4.3 is not stated.

5. I'd check whether the patched stubdomain boots and handles normal networking, disk access, USB attachment and display changes. I'd want before-and-after grant-page counts for the GUI leak. I'd also ask what supports the categorical claim that the bugs cannot control Xen's or dom0's instruction pointer. The earlier statement that no escape was demonstrated is narrower and better supported. Finally, I'd reconcile the two upstream commit lists, which differ.

6. I would have skimmed these sentences:

   > They are upstream commits `59fc7b747d`, `f3a10c1c45`, `a01344d9d7` and `b1e73b2ddb` (CVE-2025-12464), and `4ffa12178c`.

   > The upstream commits are `f91b0544fe` (CVE-2026-17588), `cfa70f3a82` (CVE-2026-111819), `59cb510910`, `a86338565c`, `322894eed3`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53` and `45684127cd`.

   > No end-to-end exploit chain from a guest through its stubdomain to the host was demonstrated here, so these fixes stay outside the QSB bar.

   > Upstream QEMU fixes: `f91b0544fe`, `cfa70f3a82`, `59fc7b747d`, `f3a10c1c45`, `a01344d9d7`, `b1e73b2ddb`, `6c712a86f6`, `59cb510910`, `a86338565c`, `434b0d52dc`, `4ffa12178c`, `c257745248` and `aeea0c2804`.

   > The Qubes-specific fixes cover `qubes-gui-agent-xen-hvm-stubdom` and `qubes-vmm-xen-stubdom-linux`.

   > See the [12 December 2026 record of unsent patches][nsa] for the reasons.

   > Upstream table updated 18 December 2026 from this repository's submission records.

7. There is no collapsed “Testing and verification” section. I read the visible “Fix and how it was tested” section because the distinction between testing a QEMU binary and booting the patched stubdomain matters here. I'd also open “Results, proof files and how to repeat the check” to see what the control-flow check actually establishes.
