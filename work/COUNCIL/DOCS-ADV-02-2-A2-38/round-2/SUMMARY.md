# Council DOCS-ADV-02-2-A2-38, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 41 s |
| reader 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-38/round-2/cut-38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Every HVM qube on Qubes OS 4.3.2 has a stubdomain that runs QEMU 9.0.2, which lacks upstream fixes from 9.1 to 11.1 for devices these qubes use." WITH "Every Qubes OS 4.3.2 HVM stubdomain runs QEMU 9.0.2 without the device fixes from QEMU 9.1 to 11.1."
- REPLACE "There is no workaround on this page, because the effects stay inside the qube's own stubdomain." WITH "No workaround is listed because the effects stay inside the qube's own stubdomain."
- DELETE "Qubes `main` (R4.4) moves the stubdomain to QEMU 11.1.3."
- REPLACE "The `xen-usb` bugs are in code that Qubes builds but doesn't use, and this audit reported them to the Xen security team." WITH "Qubes builds but doesn't use the affected `xen-usb` code. We reported the bugs to the Xen security team."
- REPLACE "The backport of upstream commit `6c712a86f6` rejects `nsector == 0` and `nsector > 255`." WITH "Backport `6c712a86f6` rejects `nsector == 0` and `nsector > 255`."
- REPLACE "They also fix two use-after-frees in `host-libusb`: after a failed submit, and in `bh_nodev` on `qvm-usb detach`." WITH "They fix two `host-libusb` use-after-frees: after a failed submit and in `bh_nodev` on `qvm-usb detach`."
- REPLACE "These are hardening fixes for QEMU 9.0.2 devices that Qubes `libxl` doesn't instantiate." WITH "These fixes harden QEMU 9.0.2 devices that Qubes `libxl` doesn't instantiate."
- DELETE "No end-to-end exploit chain from a guest through its stubdomain to the host was demonstrated here, so these fixes stay outside the QSB bar."
- REPLACE "The USB items concern the `-full` package." WITH "The USB fixes apply to `-full`."
- REPLACE "The packages and sources tested were" WITH "Tested:"
- REPLACE "The fixes taken from upstream are credited to upstream QEMU. The patches name these 20 upstream commits: `f91b0544fe`, `cfa70f3a82`, `59fc7b747d`, `f3a10c1c45`, `a01344d9d7`, `b1e73b2ddb`, `6c712a86f6`, `59cb510910`, `a86338565c`, `434b0d52dc`, `4ffa12178c`, `c257745248`, `aeea0c2804`, `322894eed3`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53`, `45684127cd`, `811ec415a6` and `8e4649cac9`." WITH "The patches credit upstream QEMU for 20 commits: the 19 listed above and `c257745248`."
- REPLACE "A R4.3 backport would need a live run that shows the stubdomain running out of grant pages or memory after repeated resolution changes." WITH "An R4.3 backport needs a live test showing that repeated resolution changes exhaust the stubdomain's grant pages or memory."
- REPLACE "Every HVM qube's QEMU runs inside its own unprivileged stubdomain (`<qube>-dm`). A separate check rates control of Xen's or dom0's instruction pointer from these bugs as absent because of that isolation, not because each bug was tested against Xen (`PC_CONTROLLED = 0`)." WITH "The check rules out control of Xen's or dom0's instruction pointer (`PC_CONTROLLED = 0`) based on stubdomain isolation, not individual tests against Xen."
- REPLACE "The mechanism matrix `M1`–`M12` is explained in" WITH "The `M1`–`M12` matrix is explained in"
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun it from a clone:"
- REPLACE "On 18 December 2026 the upstream table was brought up to date from this repository's submission records." WITH "The upstream table was updated on 18 December 2026 from this repository's submission records."

### Reader

1. Qubes OS 4.3.2 ships an older QEMU that lacks several upstream device fixes. The advisory documents those bugs, a separate framebuffer memory leak, and the available patches. None of the tests demonstrated an escape from the affected qube's stubdomain.

2. A guest can make its own device model read beyond a buffer or crash. HVMs using `-full` stubdomains also face USB memory corruption bugs. Changing display modes leaks framebuffer pages in the R4.3 HVM GUI agent.

3. The patches backport upstream QEMU fixes, release framebuffer pages after the GUI acknowledges them, and fix PCI passthrough and stubdomain helper errors. They also harden some devices Qubes builds but doesn't use. The patches are available in this repository, not shipped as an R4.3 update.

4. The upstream fixes already exist, and Qubes has fixed the framebuffer release on `main`. Backporting them addresses the older R4.3 implementation. Stubdomain isolation limits the demonstrated impact, but a compromised device model could be the first step in a separate attack.

5. I'd ask for a live test of the patched stubdomain, including repeated display-mode changes, before calling the GUI fix verified. I'd also narrow the control-flow conclusion: isolation explains why no escape was demonstrated, but doesn't establish that one is impossible. Finally, which bugs went to Xen? The opening suggests several, while the status table names only `xen-usb`.

6. I'd have skimmed these sentences:

   > They are upstream commits `59fc7b747d`, `f3a10c1c45`, `a01344d9d7` and `b1e73b2ddb` (CVE-2025-12464), and `4ffa12178c`.

   > The upstream commits are `f91b0544fe` (CVE-2026-17588), `cfa70f3a82` (CVE-2026-111819), `59cb510910`, `a86338565c`, `322894eed3`, `4daeaa2fe0`, `5257259428`, `12d8ee9d53` and `45684127cd`.

   > They backport `434b0d52dc` and `811ec415a6` (`net_checksum_calculate`), `aeea0c2804` (CVE-2026-48914, `virtio-blk`) and `8e4649cac9` (`e1000e`), and add bounds checks to the unused `xen-usb` and `xen-block`.

   > The patches credit upstream QEMU for 20 commits: the 19 listed above and `c257745248`.

   > The upstream table was updated on 18 December 2026 from this repository's submission records.

7. There is no collapsed “Testing and verification” section. The visible “Fix and how it was tested” section already tells me which tests passed and what's missing. I'd open “Results, proof files and how to repeat the check” to see what supports the control-flow conclusion.
