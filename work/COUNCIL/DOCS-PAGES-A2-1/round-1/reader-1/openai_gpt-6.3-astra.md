1. This is a record of the 11–14 December 2026 Qubes OS security audit, covering which findings survived review, what evidence supports them and where fixes went upstream. The audit found no additional issues that met the Qubes security bulletin threshold.

2. The audit identifies separate problems affecting users of Qubes OS and related projects. What goes wrong today for readers of the existing manifest is not stated.

3. It records the findings, distinguishes live tests from other evidence, links patches to upstream submissions and accounts for work that wasn't submitted. The scope of the changes to the previous version is not stated.

4. The generated submissions page already tracks current issue and PR status. This manifest preserves the historical findings and records work that page doesn't cover, including mailing-list submissions, review replies and test results.

5. I'd check the following before merging:
   - The Devuan firewall verdict reports five leaks before and none after, but a later correction says the tests used different stop methods. Which comparison supports the verdict?
   - The “Not sent upstream” section claims 106 targets without public contact, yet many rows say “Already contacted” or “Sent.” Is 106 the original backlog or the remaining count?
   - Does the record end on 14 December or include subsequent updates? One entry reports closures by 18 December.
   - The Mirage DNS firewall finding says “source only” but lists a shim harness as evidence. Which claim did the harness verify?
   - Does the `Whonix/onion-grater#15` summary render correctly? The unescaped `|` appears to split the table cell.

6. I skimmed the following sentences, quoting repeated wording once:

   - “Refuted claims are marked as such.”
   - “Counts corrected on 12 December 2026.”
   - “The table listed 14 threads and 23 emails; the heading said 13 and 22.”
   - “Four rows were added: the GRUB Multiboot RFC, the usbip v2 series, our reply to the netdev bot in the `kit-08` thread, and the `libxenvchan` RFC from the performance session.”
   - “Intra-qube hardening with no cross-qube impact shown.”
   - “Covered by the OpenPGP mail to the Whonix/Kicksecure lead developer on 10 Dec 2026; public issues and PRs were opened only for the items with user impact (advisories 51, 52, 62).”
   - “Not sent: no user or security impact shown, so a `QubesOS/*` PR would waste review time (marmarek asked for no minor PRs on `qubes-vmm-xen#230`).”
   - “All submissions follow, newest last.”
   - “Corrected 12 Dec: a completeness check added the last 13 rows for actions already sent but missing here.”

7. No “Testing and verification” section is visible. I'd open the linked Devuan trace and its audit first, because the later correction calls the headline result into question.
