# Page 42, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "In dom0, asking for the strict setting of two PCI passthrough options turns on the weaker one instead.". The lead must say what breaks on its own, not lean on the title.
1. Accepted: DELETE "Restoring a Qubes 4.3 backup also corrupts device attachments, and smaller fixes cover the dom0 unpacker, remote support, Salt, Ansible, ...".
2. Rejected: REPLACE "Three hostile reviews found that no finding crosses a boundary of a default installation at the QSB bar:". The cut stacks nouns ("boundary violation meeting the QSB bar").
3. Rejected: DELETE "They are still worth fixing: the PCI bug turns on the weaker setting exactly when the administrator asks for the stricter one.". The brief asks each page to say why it is still worth fixing.
4. Rejected: REPLACE "### PCI options set to False turn the option on". Headings in this folder say what goes wrong, not only which component.
5. Accepted with a change: REPLACE "Passing `-o permissive=False` or `-o no-strict-reset=False` when attaching a PCI device in dom0 was evaluated as a non-empty string, whic...", applied as "When a PCI device was attached in dom0, `-o permissive=False` and `-o no-strict-reset=False` were evaluated as the non-empty string `False`, which counts as true, so the option turned on.". Shorter, as proposed, but both options stay named, since readers may arrive through the section's heading.
6. Accepted with a change: REPLACE "It also hardens `qvm-console`, where `@dispvm:` and `uuid:` targets now work too, and creates `qvm-backup --save-profile` files with mode...", applied as "It also hardens `qvm-console`, where `@dispvm:` and `uuid:` targets now work too. With the fix, `qvm-backup --save-profile` creates files with mode `0600`.". "now" would mean upstream; "With the fix" marks this repository's patch.
7. Accepted: REPLACE "an invalid user name that isn't a number".
8. Accepted: REPLACE "The remote helper already gets a full dom0 shell by design, so a password login gives them nothing more.".
9. Accepted: REPLACE "**Leave the option out** completely when you want strict filtering or reset, which is the safe default.".
10. Accepted: REPLACE "The patches are the `27` files in".
11. Rejected: DELETE "| Shown by | `qvm-pci attach` and `virsh dumpxml` live in dom0 for the PCI bug; test suites, Salt, Ansible and sanitizer builds for the r...". Every page of this folder has a Shown by row, so readers can compare pages at a glance.
12. Accepted: REPLACE "Two separate checks asked whether these bugs could let input from another qube take control of an instruction pointer (`RIP`) or run hidd...".
13. Accepted: REPLACE "What the two checks found, the proof files and the commands to re-run them".
14. Accepted: REPLACE "Class A1 / Class A2: `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, and `0` dynamic-code sinks ac...".
15. Rejected: REPLACE "To re-run them from a clone of this repository:". Pages 28, 30 and 34 to 40 use "To re-run it from a clone of this repository:" before this kind of command.
16. Accepted: REPLACE "They found that no finding crosses a default-install Qubes boundary at the QSB bar, and `10-opus` confirmed the PCI and backup-restore fi...".

## Reader

The reader restated the lead. Answer 5: (a) The `qvm-pci list` check: the records don't show its output, so the page doesn't describe it (follow-up in SUMMARY.md); the Workaround section now tells users who passed `=False` before to detach and attach the device again without the option. (b) Which package carries the PCI fix: #11357's labels show it in R4.3 current-testing; the version isn't in the records (follow-up). (c) The live PCI check showed the generated settings (`virsh dumpxml`), not persisting device state; the Fix section now says so. (d) A missing backend qube no longer aborts the restore; the restore section now says so. (e) The verdict attributed "every item needs an administrator action…" to all three reviews; it comes from the review of the dom0 tools and builders, and the verdict now says so. (f) The tests are listed in the Fix section; per-fix before-and-after results for the backup and unpacker fixes are not on the page.

## Other changes after this round

The four changes under answer 5. Round 2 reviews the result.
