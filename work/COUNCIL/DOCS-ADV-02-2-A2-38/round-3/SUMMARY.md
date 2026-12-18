# Council DOCS-ADV-02-2-A2-38, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 39 s |
| reader 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-38/round-3/cut-38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every HVM qube on Qubes OS 4.3.2 has a stubdomain that runs QEMU 9.0.2, which lacks upstream fixes from 9.1 to 11.1 for devices these qubes use." WITH "Every Qubes OS 4.3.2 HVM stubdomain runs QEMU 9.0.2 without upstream fixes from 9.1 to 11.1 for its devices."
- DELETE "Qubes `main` (R4.4) moves the stubdomain to QEMU 11.1.3."
- REPLACE "This audit reported its bugs to the Xen security team, and nothing else on this page went to Xen." WITH "Only the `xen-usb` bugs went to the Xen security team."
- REPLACE "They are still worth fixing, because a compromised stubdomain is the first step toward bugs like [Advisory 00a][a00a], which crossed from a stubdomain into Xen on unpatched R4.3." WITH "A compromised stubdomain can expose Xen bugs like [Advisory 00a][a00a], which crossed that boundary on unpatched R4.3."
- REPLACE "A full QEMU build, `qtest` runs of the real binary, 43 upstream device suites and sanitizer tests. Not booted as a stubdomain in dom0." WITH "Full build, real-binary `qtest` and sanitizer tests. Not booted as a stubdomain in dom0."
- REPLACE "What goes wrong in devices that Qubes HVMs use" WITH "Devices Qubes HVMs use"
- REPLACE "The R4.3 HVM GUI agent leaks grant pages" WITH "The R4.3 HVM GUI agent"
- REPLACE "These fixes harden QEMU 9.0.2 devices that Qubes `libxl` doesn't instantiate." WITH "Qubes `libxl` doesn't instantiate these QEMU 9.0.2 devices."
- REPLACE "No end-to-end exploit chain from a guest through its stubdomain to the host was demonstrated here, so these fixes stay outside the QSB bar." WITH "No guest-to-host exploit chain through the stubdomain was demonstrated."
- REPLACE "The packages and sources tested were" WITH "Tested versions:"
- REPLACE "The patches credit upstream QEMU for 20 commits: the 19 named above and `c257745248`." WITH "The patches credit 20 upstream QEMU commits, including `c257745248`."
- REPLACE "The [record of unsent patches of 12 December 2026][nsa] has the full reasons." WITH "See the [12 December 2026 record of unsent patches][nsa] for details."
- REPLACE "Every HVM qube's QEMU runs inside its own unprivileged stubdomain (`<qube>-dm`). Because of that isolation, a separate check found no path from these bugs to Xen's or dom0's instruction pointer (`PC_CONTROLLED = 0`)." WITH "Given the isolation of each HVM stubdomain (`<qube>-dm`), a separate check found no path from these bugs to Xen's or dom0's instruction pointer (`PC_CONTROLLED = 0`)."
- REPLACE "It did not test each bug against Xen, so this shows that no path was found, not that none exists." WITH "The check did not test each bug against Xen or rule out every path."
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun it from a repository clone:"

### Reader

1. Qubes OS 4.3.2 ships an older QEMU in its HVM stubdomains that lacks several upstream device fixes. The advisory also covers a GUI memory leak and explains why the demonstrated failures affect the guest’s own stubdomain without establishing a host compromise.

2. An HVM guest can make its own device emulator read beyond a buffer or crash. Guests using `-full` stubdomains have additional USB bugs. Changing display modes also leaks framebuffer pages, though the text doesn't establish whether that exhausts resources in practice.

3. The repository provides QEMU backports, a fix that releases framebuffer pages after acknowledgement, and fixes for PCI passthrough and stubdomain helpers. The patches haven't been deployed in a live Qubes stubdomain.

4. Backporting existing upstream fixes addresses the affected R4.3 components. Qubes `main` already uses newer QEMU and has the GUI surface release fix. The advisory explains why the R4.3 patches remain in the tracker.

5. I'd ask which fixes have individual before-and-after results, particularly the GUI leak and PCI changes. I'd also ask how the claim that these bugs cannot corrupt callbacks after patching follows from the limited control-flow checks. The description of an “unprivileged” stubdomain needs reconciling with the later account of its target privileges.

6. I would have skimmed these sentences:

   - “They are upstream commits `59fc7b747d`, `f3a10c1c45`, `a01344d9d7` and `b1e73b2ddb` (CVE-2025-12464), and `4ffa12178c`.”
   - “The upstream commits are `f91b0544fe` (CVE-2026-17588), `cfa70f3a82` (CVE-2026-111819), `59cb510910`, `a86338565c`, `322894eed3`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53` and `45684127cd`.”
   - “No guest-to-host exploit chain through the stubdomain was demonstrated.”
   - “The patches credit 20 upstream QEMU commits, including `c257745248`.”
   - “The Qubes-specific fixes cover `qubes-gui-agent-xen-hvm-stubdom` and `qubes-vmm-xen-stubdom-linux`.”
   - “The upstream table was updated on 18 December 2026 from this repository's submission records.”

7. There is no collapsed “Testing and verification” section. I read the visible “Fix and how it was tested” section. I'd open “Results, proof files and how to repeat the check” to see what the control-flow check actually established.
