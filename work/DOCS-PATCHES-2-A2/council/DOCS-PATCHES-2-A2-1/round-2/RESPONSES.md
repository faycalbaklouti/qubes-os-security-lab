# Round 2 responses, DOCS-PATCHES-2-A2-1 (e1, e2, e3, e4)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 open reader points.

Round 2 read the pages after the round-1 responses. To keep every sentence reviewed, each cut was either taken exactly as the critic wrote it or left out; no new wording was written after this round, apart from removing one leading space that an accepted deletion left in userspace-c.

21 of 53 cuts were taken as written. The other 32 were left out, each for the reason in the table.

| Page | Cut left out | Reason |
|---|---|---|
| expansion__e1-whonix-priv-browser | None of the seven crosses a qube boundary, so they sit outside the Qubes security bulletin bar, in | changes the meaning or drops a detail the page needs |
| expansion__e1-whonix-priv-browser | The updater hands a root-created stash directory to its sandbox account and unmounts a path that can be a s... | changes the meaning or drops a detail the page needs |
| expansion__e1-whonix-priv-browser | The `tcp-write-torrc` helper writes a torrc that failed validation, and the torrc parser mishandles some ch... | changes the meaning or drops a detail the page needs |
| expansion__e1-whonix-priv-browser | This audit closed both on 16 December 2026, because an earlier pull request by another contributor, `org-ai... | changes the meaning or drops a detail the page needs |
| expansion__e1-whonix-priv-browser | The other six items weren't filed as public issues. | changes the meaning or drops a detail the page needs |
| expansion__e2-whonix-net-system | The main fix closes an AppArmor escape: five PAM helper scripts ran unconfined inside Whonix or Kicksecure ... | restored in round 1 for a stated reason |
| expansion__e2-whonix-net-system | Seven patches fix tools that are mostly optional or unused on Qubes. | changes the meaning or drops a detail the page needs |
| expansion__e2-whonix-net-system | All 15 sit outside the Qubes security bulletin bar, in | restored in round 1 for a stated reason |
| expansion__e2-whonix-net-system | The optional `corridor` gateway can forward IPv6 past its filter if forwarding is turned on later | changes the meaning or drops a detail the page needs |
| expansion__e2-whonix-net-system | All 15 went to the Whonix and Kicksecure lead developer in an OpenPGP-encrypted mail on 10 December 2026. | changes the meaning or drops a detail the page needs |
| expansion__e2-whonix-net-system | Another contributor confirmed the bug on current `master` on 16 December and described a different fix in t... | changes the meaning or drops a detail the page needs |
| expansion__e2-whonix-net-system | Two reviews from different model families passed all 15 in round 3 (`15/15 PASS`). | drops 15 |
| expansion__e2-whonix-net-system | The audit found the other 23 of 38 repositories `CLEAN`. | changes the meaning or drops a detail the page needs |
| expansion__e3-contrib-mirage | A DNS rule with `proto=` allows that protocol everywhere, and client qubes can reach each other through the... | changes the meaning or drops a detail the page needs |
| expansion__e3-contrib-mirage | The last four have no security impact demonstrated. | restored in round 1 for a stated reason |
| expansion__e3-contrib-mirage | Two model families passed all 10 patches in the final review (`10/10 PASS`). | drops 10 |
| expansion__e3-contrib-mirage | Both are recorded in the [coverage ledger](../../../../verification/verified-patches/expansion/coverage-led... | changes the meaning or drops a detail the page needs |
| expansion__e3-contrib-mirage | Passes Fedora 41 `rpmbuild -bb` (`--fuzz=0`). | deletes a fact or label |
| expansion__e3-contrib-mirage | No security impact demonstrated. | deletes a fact or label |
| expansion__e4-qubes-extra | The opt-in Arch Linux template ships its pacman master secret key, and 11 fixes for Qubes build, signing an... | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | The official, Qubes-signed Arch Linux template packages for R4.3 and R4.2 contain the master secret key tru... | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | The other 11 patches fix the Qubes build and signing tools, two unreleased Rust prototypes and several smal... | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | None of the 12 qualify for a Qubes security bulletin. | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | The template build leaves the pacman master secret key in the published image. HIGH for users of the opt-in... | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | Build and signing infrastructure:  | deletes a fact or label |
| expansion__e4-qubes-extra | The seven LOW patches have no security impact demonstrated, and `panic_report` has no DOM XSS. | restored in round 1 for a stated reason |
| expansion__e4-qubes-extra | The Arch Linux template key is filed as | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | with tested re-keying commands in its first comment, and with the PGP-signed pull requests | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | The other patches weren't filed either. | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | Unreleased Rust Virtio-GPU backend under development. | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | Unreleased Rust GUI crates under development. | changes the meaning or drops a detail the page needs |
| expansion__e4-qubes-extra | The static decoder of `qr.qubes-os.org`; no DOM XSS and no security impact demonstrated. | restored in round 1 for a stated reason |

The reasons, in more words: "drops ..." means the new text loses a code name, number or link that the old one has; "restored in round 1" means the round-1 responses already gave the reason for keeping the sentence; "heading kept" keeps the section names that every page shares and that links point to; "deletes a fact or label" means the deleted text holds a fact, a limit of a claim or a label a list needs; "changes the meaning or reads worse" covers cuts that shift what a sentence claims (for example "a rejected notification from dom0" for a notification that dom0 rejects), drop a word that carries a fact (for example "PGP-signed" or "all clean"), or turn a sentence into a fragment.

Reader answers: no blocking point on any page.
