# Round 2 responses, DOCS-PATCHES-2-A2-3 (final-completion, full-tcb, frontiers)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 open reader points.

Round 2 read the pages after the round-1 responses. To keep every sentence reviewed, each cut was either taken exactly as the critic wrote it or left out; no new wording was written after this round, apart from removing one leading space that an accepted deletion left in userspace-c.

35 of 51 cuts were taken as written. The other 16 were left out, each for the reason in the table.

| Page | Cut left out | Reason |
|---|---|---|
| final-completion-20261212 | The most important is a supply-chain gap in the Qubes ISO builder (`01`, MEDIUM), which upstream has fixed ... | changes the meaning or reads worse |
| final-completion-20261212 | Tracker only, not sent | restored in round 1 for a stated reason |
| final-completion-20261212 | open, with no pull request because TrenchBoot expects a real-name sign-off. | changes the meaning or reads worse |
| final-completion-20261212 | For GNU GRUB, an RFC went to the GRUB development list (see below). | changes the meaning or reads worse |
| final-completion-20261212 | A live Windows 11 test didn't confirm this: the installer didn't run `C:\Tools\VBoxManage.exe` planted by a... | changes the meaning or reads worse |
| final-completion-20261212 | A first copy of the Multiboot ELF RFC went to that old list on 12 December 2026. | changes the meaning or reads worse |
| frontiers | These 20 patch series fix bugs in 12 Qubes OS 4.3 and Whonix/Kicksecure repositories audited for the first ... | restored in round 1 for a stated reason |
| frontiers | The most visible bugs: the Heads updater skipped Tor for its download, | changes the meaning or reads worse |
| frontiers | On 18 December 2026 several other issues and pull requests were still open, and some patches were not sent | changes the meaning or reads worse |
| frontiers | A notification that dom0 rejects crashes the qube's notification agent, plus other proxy fixes | changes the meaning or reads worse |
| frontiers | No submission is recorded for the other notification fixes. | changes the meaning or reads worse |
| frontiers | Every series failed its regression tests before the patch and passed after it, built with `-Werror` or test... | changes the meaning or reads worse |
| full-tcb-20261210 | The first six fixes went upstream as PGP-signed pull requests, among them a split-gpg2 signing-prompt bypass. | restored in round 1 for a stated reason |
| full-tcb-20261210 | The rest are reference diffs, among them a Mirage firewall fix, two kernel backports and three `release4.3`... | changes the meaning or reads worse |
| full-tcb-20261210 | Prevents two qubes sharing a net qube from running with the same manually set IP, as can happen after cloning. | changes the meaning or reads worse |
| full-tcb-20261210 | with the PGP-signed pull request [qubes-core-admin#1011] | changes the meaning or reads worse |

The reasons, in more words: "drops ..." means the new text loses a code name, number or link that the old one has; "restored in round 1" means the round-1 responses already gave the reason for keeping the sentence; "heading kept" keeps the section names that every page shares and that links point to; "deletes a fact or label" means the deleted text holds a fact, a limit of a claim or a label a list needs; "changes the meaning or reads worse" covers cuts that shift what a sentence claims (for example "a rejected notification from dom0" for a notification that dom0 rejects), drop a word that carries a fact (for example "PGP-signed" or "all clean"), or turn a sentence into a fragment.

Reader answers: no blocking point on any page.
