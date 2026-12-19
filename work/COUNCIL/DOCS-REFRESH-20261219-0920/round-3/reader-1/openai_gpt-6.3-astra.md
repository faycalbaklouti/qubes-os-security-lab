1. This updates the audit tracker after the author of an unreleased kernel patch replied to issue #11422. They intend to drop the patch, but it’s still on the development branch.

2. A qube’s MMIO requests can reach a dom0 RAM page when a PV dom0 running the development kernel serves that qube a VirtIO device. No released Qubes OS kernel contains the affected code. The tracker still lists the report as unanswered.

3. The README records the author’s reply. The upstream status page moves #11422 from “No reaction yet” to “Maintainer reaction, no fix,” updates the counts and records the latest GitHub check. The total remains 104.

4. The author has responded, but their stated intention to remove the patch doesn’t establish that it’s been removed. The new category reflects that distinction.

5. I’d check the original reply, confirm the patch is still on the branch and verify that the README’s `i11422` reference resolves. I’d also check that the summary counts agree with the section counts.

6. I skimmed these sentences:
   - “It was last checked on 18 December 2026 at 05:57 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects.”
   - “The fixed findings follow at the end.”

7. No. There’s no “Testing and verification” section in the supplied text. For this documentation update, I’d go straight to the linked issue and the development branch.
