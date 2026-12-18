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
