# Page 42, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "In dom0, asking for the strict setting of two PCI passthrough options turns on the weaker one instead.". As in rounds 1 and 2: the lead must say what breaks on its own.
1. Rejected: REPLACE "Three hostile reviews found that no finding crosses a boundary of a default installation at the QSB bar.". As in rounds 1 and 2: the cut stacks nouns.
2. Rejected: REPLACE "The review of the dom0 tools and the builders found that every item there needs an administrator action, a trusted backup restore, build ...". As in round 2: the sentence says which review found this.
3. Rejected: DELETE "They are still worth fixing: the PCI bug turns on the weaker setting exactly when the administrator asks for the stricter one.". The brief asks each page to say why it is still worth fixing.
4. Rejected: REPLACE "### PCI options set to False turn the option on". The heading should say what goes wrong: the option turns on.
5. Rejected: REPLACE "When a PCI device was attached in dom0, `-o permissive=False` and `-o no-strict-reset=False` were evaluated as the non-empty string `Fals...". As in rounds 1 and 2: both options stay named.
6. Rejected: REPLACE "These other `qubes-core-admin` changes come from this repository's patch; the title of [qubes-core-admin#1009][pr1009] names only the two...". "this repository's patch" says which patch; "the local patch" doesn't, and the cut adds a semicolon.
7. Accepted: DELETE " on both branches".
8. Rejected: REPLACE "With the fix, `qvm-backup --save-profile` creates files with mode `0600`.". As in rounds 1 and 2: "now" would mean upstream.
9. Accepted: REPLACE "Password login adds no access for the helper, who already has a full dom0 shell by design.".
10. Accepted: REPLACE "The patch folder also has fixes for `qubes-fwupd`.".
11. Rejected: REPLACE "## Fix and how it was tested". Every page of this folder uses "Fix and how it was tested".
12. Accepted: REPLACE "The tests were the `qubes-core-admin` suites".
13. Accepted: REPLACE "The test did not demonstrate device state persisting across restarts.".
14. Rejected: REPLACE "To re-run them from a clone of this repository:". Pages 28, 30 and 34 to 41 use the same sentence before this kind of command.
15. Accepted: REPLACE "On 12 December 2026 the page added the scope of `qubes-remote-support` and the status of the PCI fix. On 18 December 2026 that status was...".
16. Rejected: DELETE "The hostile reviews are ". As in round 2: the cut leaves a list of links without a verb.

## Reader

The reader restated the lead. Answer 5: (a) Persistent DMA: the lead now says that `no-strict-reset` turns on the setting that allows device state and DMA to persist, which describes the setting, and the Fix section says that no such persistence was demonstrated. (b) The `qvm-pci list` output and the package version of the fix: follow-ups in SUMMARY.md. (c) What #1009 shipped: its title names only the two options, as the PCI section says; the diff wasn't read here. (d) The `qubes-fwupd` fix: the old page names the component without describing the fix; a follow-up.

## Other changes after this round

The lead wording on `no-strict-reset` under answer 5. This is the third and last round for this page, and its result was clean.
