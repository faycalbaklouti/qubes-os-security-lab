# Page 42, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "In dom0, asking for the strict setting of two PCI passthrough options turns on the weaker one instead.". The first sentence names no code, and says why it matters: the strict setting turns into the weaker one.
1. Accepted: REPLACE "The fix is merged, and its issue shows it in the R4.3 testing repository.".
2. Rejected: REPLACE "Three hostile reviews found that no finding crosses a boundary of a default installation at the QSB bar.". As in round 1: the cut stacks nouns ("QSB-level boundary breach").
3. Rejected: REPLACE "The review of the dom0 tools and the builders found that every item there needs an administrator action, a trusted backup restore, build ...". The sentence says which review found this, which the round-1 reader asked for.
4. Accepted: REPLACE "The PCI bug, for example, only appears when the dom0 administrator passes one of the two options explicitly.".
5. Rejected: DELETE "They are still worth fixing: the PCI bug turns on the weaker setting exactly when the administrator asks for the stricter one.". The brief asks each page to say why it is still worth fixing.
6. Rejected: REPLACE "### PCI options set to False turn the option on". As in round 1: headings in this folder say what goes wrong.
7. Rejected: REPLACE "When a PCI device was attached in dom0, `-o permissive=False` and `-o no-strict-reset=False` were evaluated as the non-empty string `Fals...". As in round 1: both options stay named, for readers who arrive through the heading.
8. Accepted: REPLACE "The fix keeps the attachments, and a missing backend qube no longer aborts the restore.".
9. Accepted: REPLACE "It also hardens `qvm-console`, where `@dispvm:` and `uuid:` targets now work too.".
10. Rejected: REPLACE "With the fix, `qvm-backup --save-profile` creates files with mode `0600`.". As in round 1: "now" would mean upstream; "With the fix" marks this repository's patch.
11. Accepted: REPLACE "The remote helper already has a full dom0 shell by design, so password login adds no access.".
12. Accepted: REPLACE "The gap matters only if a compromised `sys-whonix` tries to guess the dom0 user's password over `dom0:22` while a session runs.".
13. Rejected: REPLACE "### Salt, Ansible, Anti Evil Maid, TPM, rpm-oxide and the builders". The heading tells the reader which components the table covers; "Other fixes" doesn't.
14. Accepted: REPLACE "Fixes UTF-8 slice panics, and the clobbering of `/dev/null` in the root chroot".
15. Accepted: REPLACE "Never pass `-o permissive=False` or `-o no-strict-reset=False` on an unpatched Qubes 4.3.2. **Omit the option** for strict filtering or r...".
16. Accepted: REPLACE "If you passed one of them before, detach the device and attach it again without the option.".
17. Accepted: REPLACE "The PCI fix was confirmed live in dom0 with `qvm-pci attach` and `virsh dumpxml` before it was sent. That shows the generated device sett...".
18. Rejected: REPLACE "To re-run them from a clone of this repository:". Pages 28, 30 and 34 to 40 use "To re-run it from a clone of this repository:" before this kind of command.
19. Rejected: REPLACE "On 12 December 2026 the page added the scope of `qubes-remote-support` and the status of the PCI fix. On 18 December 2026 that status was...". The cut turns the dated sentences into labels; full sentences read more easily.
20. Accepted: REPLACE "<summary>The hostile reviews (links)</summary>".
21. Rejected: DELETE "The hostile reviews are ". The cut leaves a list of links without a verb.

## Reader

The reader restated the lead. Answer 5: (a) The `qvm-pci list` output: not in the records, a follow-up in SUMMARY.md; the Workaround section tells users who passed `=False` to reattach the device. (b) The package version with the PCI fix: the labels of #11357 show R4.3 current-testing; the version is not in the records (follow-up). (c) Persistent device state: the lead describes what `no-strict-reset` allows, and the Fix section says that the live check showed the generated settings only. (d) The other `qubes-core-admin` changes: they come from this repository's patch, and the title of #1009 names only the two options; the PCI section now says so.

## Other changes after this round

The #1009 scope sentence under answer 5. Round 3 reviews the result and is the last round for this page.
