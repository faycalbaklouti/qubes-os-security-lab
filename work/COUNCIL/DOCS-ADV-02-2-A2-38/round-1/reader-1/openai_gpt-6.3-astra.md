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
