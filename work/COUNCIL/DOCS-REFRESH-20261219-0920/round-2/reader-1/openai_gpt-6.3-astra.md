1. The audit tracker records a maintainer response to Qubes issue #11422. The author plans to drop the affected kernel patch, but it remains on the development branch.

2. A qube's MMIO requests can reach a dom0 RAM page when a PV dom0 running the unreleased qubes-dev kernel serves it a VirtIO device. No released Qubes OS kernel contains the affected code.

3. The README notes the response. The upstream status page moves #11422 from “No reaction yet” to “Maintainer reaction, no fix,” updates the counts and records the latest GitHub check. The total stays at 104 findings.

4. The author has answered, but the patch hasn't been removed. The new category reflects that distinction without claiming a fix.

5. I'd check the quoted reply against #11422, confirm the patch is still on the branch and verify that the README link resolves. I'd also clarify whether “Its author” in the README means the patch author or the issue author.

6. I skimmed these sentences:
   - “This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them.”
   - “It was last checked on 18 December 2026 at 05:57 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects.”
   - “The fixed findings follow at the end.”

7. No. There's no “Testing and verification” section in the supplied text. For this documentation update, I'd check the linked issue and branch directly.
