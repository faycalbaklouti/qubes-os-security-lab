# Round 2 responses, DOCS-PATCHES-2-A2-4 (linux-kernel, xen-qemu, userspace-c, saturation)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 open reader points.

Round 2 read the pages after the round-1 responses. To keep every sentence reviewed, each cut was either taken exactly as the critic wrote it or left out; no new wording was written after this round, apart from removing one leading space that an accepted deletion left in userspace-c.

39 of 66 cuts were taken as written. The other 27 were left out, each for the reason in the table.

| Page | Cut left out | Reason |
|---|---|---|
| linux-kernel | These 14 patches fix bugs in the Xen and USB/IP drivers of the Qubes OS 4.3 kernel. They include use-after-... | restored in round 1 for a stated reason |
| linux-kernel | The two most important, a dom0 `xen-blkback` use-after-free and a `xen-netback` multicast race that panicke... | changes the meaning or drops a detail the page needs |
| linux-kernel | ## Where they were sent | heading kept: same headings and anchors on every page |
| linux-kernel | The hardening went to netdev and xen-devel as an RFC on 11 December 2026. | changes the meaning or drops a detail the page needs |
| linux-kernel | Sent on 12 December 2026 as an RFC, with the Xen security team in Cc. | changes the meaning or drops a detail the page needs |
| linux-kernel | These patches apply to 6.18.65. | deletes a fact or label |
| linux-kernel | Only patch application was checked on 6.18.66; no rebase or build. | adds first person |
| linux-kernel | ## Stacking with the later kernel series | heading kept: same headings and anchors on every page |
| saturation | The most important fixes are a lock leak that stops qube shutdown when domain IDs run out, YubiKey login th... | changes the meaning or reads worse |
| saturation | ## Where they were sent | heading kept: same headings and anchors on every page |
| saturation | Status on 17 December 2026. Each advisory's upstream section has the full table. | changes the meaning or drops a detail the page needs |
| saturation | The `xen-netback` control-ring fix went to netdev and xen-devel on 12 December, with a copy to the Xen secu... | changes the meaning or drops a detail the page needs |
| saturation | for a repository total of **395 verified patch files** across **56 non-QSB advisories** | changes the meaning or drops a detail the page needs |
| saturation | In `qubes-core-admin-s5b-main.patch`, only one 82-character line in commit 3/7 was wrapped for upstream's `... | changes the meaning or reads worse |
| saturation | Container builds, unit tests and sanitizer probes only. No live test. | adds a semicolon (style-check S6) |
| userspace-c | The Qubes OS 4.3 fixes cover a dom0 stack leak in QubesDB headers, the 2-pixel border of override-redirect ... | changes the meaning or drops a detail the page needs |
| userspace-c | Every patch was built with its component's real build system | changes the meaning or drops a detail the page needs |
| userspace-c | ## The patches and where they were sent | heading kept: same headings and anchors on every page |
| userspace-c | The PR contains only the one-line allocation fix; `11330a` also fixes the empty item | changes the meaning or drops a detail the page needs |
| userspace-c | No submission of the `qubes-core-vchan-xen` files is recorded. | changes the meaning or drops a detail the page needs |
| userspace-c | Live verification on Qubes OS 4.3.2 is in | changes the meaning or drops a detail the page needs |
| userspace-c | These are superseded on the `release4.3` head since `v4.3.4` (`ec6e82998c`, 8 December 2026), where they no... | changes the meaning or drops a detail the page needs |
| userspace-c | ## Later patches that stack on this folder | heading kept: same headings and anchors on every page |
| xen-qemu | These 18 patches fix the Xen `4.19.6-6` / `4.19.6-7` hypervisor, the C `xenstored` and QEMU `9.0.2` in the ... | restored in round 1 for a stated reason |
| xen-qemu | No Xen fix or XSA for it exists yet. | deletes a fact or label |
| xen-qemu | State on 18 December 2026, from the advisories and | changes the meaning or drops a detail the page needs |
| xen-qemu | Each deterministic ASan, UBSan and LSan test linked against the real source failed before the fix and passe... | changes the meaning or drops a detail the page needs |

The reasons, in more words: "drops ..." means the new text loses a code name, number or link that the old one has; "restored in round 1" means the round-1 responses already gave the reason for keeping the sentence; "heading kept" keeps the section names that every page shares and that links point to; "deletes a fact or label" means the deleted text holds a fact, a limit of a claim or a label a list needs; "changes the meaning or reads worse" covers cuts that shift what a sentence claims (for example "a rejected notification from dom0" for a notification that dom0 rejects), drop a word that carries a fact (for example "PGP-signed" or "all clean"), or turn a sentence into a fragment.

Reader answers: no blocking point on any page.
