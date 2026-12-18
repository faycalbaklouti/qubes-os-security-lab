1. This is the record of the December 11–14, 2026 Qubes OS security audit, covering findings, evidence, patches and upstream submissions. It distinguishes confirmed problems from downgraded or refuted claims and records why some patches stayed in the tracker. No new finding met the Qubes security bulletin threshold.

2. The audit found problems affecting different groups of users. For example, a Devuan 6 firewall qube can keep forwarding traffic when its firewall daemon stops, and Heads users booting external media face risks from untrusted boot configurations. The page doesn't identify a single problem affecting all Qubes users.

3. The document collects the audit verdicts, identifies how they were verified, links patches and upstream reports, and accounts for submissions that were withheld. It directs readers to a separate page for current issue and PR status.

4. The evidence tiers let readers distinguish live Qubes results from harness tests and source review. The submission records explain why some fixes went upstream while others were withheld because of insufficient evidence, limited impact, existing fixes or project requirements.

5. I would check these points before merging:
   - The Devuan verdict says 5 of 5 leaked before and 0 of 5 after. The December 12 correction says the runs used different stop methods and the patch fixes only one case. Which comparison supports the headline verdict?
   - The “Not sent upstream” section describes 106 targets without public contact, but the table has 139 rows, including 18 marked “Already contacted.” What exactly does 106 count?
   - The introduction says the record ends December 14, but the shared-memory-ring entry includes a December 18 update. What is the cutoff?
   - The OpenBSD result says “0 of 5 blocked.” Did zero prohibited packets get through, or did the firewall block none of them?
   - Does the `Whonix/onion-grater#15` summary render correctly? The unescaped `|` appears to split its table cell.

6. I skimmed these sentences, particularly where the same explanation appeared across many rows. Each repeated sentence is quoted once.

   > Counts corrected on 12 December 2026.

   > The table listed 14 threads and 23 emails; the heading said 13 and 22.

   > Four rows were added: the GRUB Multiboot RFC, the usbip v2 series, our reply to the netdev bot in the `kit-08` thread, and the `libxenvchan` RFC from the performance session.

   > Intra-qube hardening; no cross-qube impact shown.

   > Reported by OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026.

   > Only items with user impact got public issues and PRs (advisories 51, 52, 62).

   > Intra-qube hardening with no cross-qube impact shown.

   > Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62).

   > Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on `qubes-vmm-xen#230`).

   > Submissions follow, newest last.

   > Corrected 12 Dec: the last 13 rows cover previously omitted submissions.

   I also skimmed the individual email addresses, Message-IDs and long lists of patch numbers.

7. There is no “Testing and verification” fold on the rendered page. I would open Trace 64 and the Devuan audit first because the later correction calls the headline before-and-after comparison into question.
