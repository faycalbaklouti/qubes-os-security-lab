# Duplicate check for the six EXP-U28 documentation items (14 Dec 2026, about 05:40-06:05 UTC)

Read-only GitHub API queries with the audit account. `QubesOS/qubes-doc` `main` was `43dfee9c459220c6460312505deecd9e7cc1e681` (9 Dec 2026) both in a fresh clone and through the API, the same commit the lane's patches are based on.

## Our own earlier posts

- `repo:QubesOS/qubes-doc author:faycalbaklouti` (PRs, any state): 0 results. We have never opened a PR on qubes-doc.
- `ACTIONS.md` (our public action log): the only qubes-doc mention is unman/shaker#37, unrelated.
- Judge queue: no `claimed/`, `done/` or `held/` entry for any `EXP-U28-*` item.
- Tracker checkout at `55fae41`: no file about these pages, #8701 or #8892.

## Open qubes-doc pull requests (50 open, all files listed through the API)

Five open PRs touch one of the six pages. None changes what the six patches change.

| PR | Author | Page | Overlap with our lines |
|---|---|---|---|
| #1780 "Initial customization of sphinx rtd theme" (106 files) | maiska | all five pages | Re-indents code blocks, including the `qubes.FileCopy` example in `rpc-policy.rst` and steps 3-8 of `backup-emergency-restore-v4.rst`. Whitespace only. Whichever lands second needs a rebase of patches 02 and 04. |
| #1761 "Mention the detached signature of ISO digest files" | hippalectryon-0 | `verifying-signatures.rst` | Adds two lines right after line 345, next to the paragraph patch 06 changes (line 344). Textual neighbour, different content. |
| #1783 "backup guide: don't mount USB storage in sys-usb" | hippalectryon-0 | `how-to-back-up-restore-and-migrate.rst` | Lines 42 and 72-80, not the end of the restore steps or the migration section. |
| #1741, #1733 | parulin | `firewall.rst` | One line near line 78 each, not the Settings note (line 43) or the ConnectTCP section (lines 203-327). |

Related but not overlapping: #1747 (parulin) expands "How to edit a policy" with R4.1+ `qubes.Filecopy` examples and says it will be split; it does not touch `rpc-policy.rst`. #1746 (parulin) only replaces the Firewall tab screenshot. #1737 documents `qvm-template-upgrade` (distribution upgrades, not the Qubes repository switch).

The doc team's queue is long: 50 open PRs, 17 of them from one other AI-assisted contributor.

## qubes-issues and closed qubes-doc PRs, per item

| Item | Queries | Result |
|---|---|---|
| 01 ConnectTCP examples | `ConnectTCP`, `"qvm-connect-tcp"` in qubes-issues; `ConnectTCP` in qubes-doc | No report about the `*` argument or the order of example 3. qubes-doc#855 (2019, merged) added the examples for R4.0, where the policy lived in `/etc/qubes-rpc/policy/qubes.ConnectTCP` (all ports, as today) and example 3 in a separate `qubes.ConnectTCP+445` file, which won regardless of order. Commit `86502a39` (2022, "Adapt to new policy format") put both rules into one file, which is what made the order of example 3 matter. |
| 02 emergency restore | `emergency restore scrypt`, `"backup-emergency-restore"`, `emergency backup tamper OR tampered OR integrity` | No report about verification order. qubes-issues#10352 (closed) asked for the mount warning that is now in step 9; #6113 and qubes-doc#1052 are about large qubes; #4727/#4728 about the qubes.xml step. |
| 03 restored templates | `restored templates old repos`; qubes-doc `8701` | qubes-issues#8701 (open, `P: critical`, `C: doc`, `affects-4.3`) is the user report. The upgrade guide got the step (qubes-doc#1345, #1585). No PR adds a note to the backup page. |
| 04 rpc-policy example | `"qubes.FileCopy"`, `"rpc-policy"`, `"/etc/qubes-rpc/policy" documentation label:"C: doc"` | No report about this page. Same class reported by users for other pages: qubes-issues#8902 (open, usb-qubes page) and #9286 (closed, split-gpg page). qubes-doc#1352 (merged) converted `qrexec.md` to the R4.1 format. |
| 05 Firewall tab note | `firewall settings ICMP DNS GUI`; qubes-doc `8892` | qubes-issues#8892 (open, `P: default`, `C: doc`, `good first issue`, `affects-4.3`) is the user report. No qubes-doc PR references it. |
| 06 ISO signature wording | `"not certified with a trusted signature"`, `"Good signature"` | No report about the wording of the ISO section. |

Conclusion: none of the six is a duplicate of an open or closed issue or PR. Items 03 and 05 answer existing user reports; 01, 02, 04 and 06 have no user report.
