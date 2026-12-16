# FINDINGS-EXP-U48-A2 council round 2: responses (author Claude Opus 5.5)

Result was clean (every reader restated the lead). Each cut and each reader point is answered below.

## docs.patch (17 cuts)
- Adopted: 15, including the shorter lead comparison, "Releases 2.1.1 to 2.1.10 have the jcat check but not the download bug", the Case B sentence, the run-4 caption, the shared dialog code sentence, the merged rating sentence, the one-sentence scratch-folder correction and the shorter `_check_updatevm()` and stale-dialog paragraphs.
- Rejected: deleting "Heads still checks the signature before boot" (the owner must re-sign with the card). That boundary is why the finding is `sec:low` and not higher; it stays.
- Rejected: "before it finishes" for `_check_updatevm()`; kept "before the command finishes" so "it" can't be read as the function.
- Reader 5 (ROM directory claim): the "checked and found clean" bullet overclaimed. It now says what was shown (a version with `../` or a leading slash fails the comparison; `99/../..` passes it but can't be created while no folder 99 exists) and that a path through an existing folder wasn't tested.
- Reader 5 (release range): the pages already say the range comes from the tagged source and that no 2.1.x package was tested; no change.
- Reader 5 (warning vs. bypass): advisory 09 keeps "Heads still checks the signature before boot" for this reason.
- Reader 6: kept "The test stopped once the file was written" and "The release range comes from the tagged source" (the reviewer's own question 5 asks for both), the proof and audit link sentences (navigation to the evidence), the reclassification sentence (the brief requires the verifier's corrections on the page) and the qubes-doc#1774 sentence (why nothing was submitted there).

## proof-heads-README.md (20 cuts)
- Adopted: 18 (shorter lead, "identical to", shorter KSM wording, table cell trims, counter-file sentence, hashes sentence, ISO sentence, recovery shell, hwids, script descriptions).
- Adjusted: "Heads lists `grub.cfg` as changed but shows no diff" -> "shows no content differences" (plain words); "This wasn't tested." -> "This wasn't tested on such a board." (keeps the scope).
- Rejected: dropping why the USB builder isn't in the folder (the brief asks for the scripts verbatim, so an omission is disclosed).
- Reader 5: the Xen change was made on purpose, which the kernel-update paragraph now says; the owner setup and re-signing were driven through hq.py, which step 3 now says.
- Reader 6: kept the KSM sentences (brief) and the placeholder note (needed to run the scripts); the hwids sentence stays as one line because the fwupd proof relies on it.

## proof-fwupd-README.md (16 cuts)
- Adopted: 14 (two-bugs lead, KVM wording, four-ways sentence dropped, SeaBIOS reason, second upstream run, G's signature, F1 download line, arms results, audit numbers, `3b632568a` sentence, address wording, certificates sentence, "tagged source").
- Rejected: "the UpdateVM as stopped" (the error message says "not running"); "The UpdateVM served" without "a throwaway qube" (the setup table names the template, not that it was throwaway).
- Reader 5: answered in round 1 (wait patch alone opens the unsigned path; no Qubes OS package has the 2.1 code; Heads master has no `/boot/updates` reader); no change.
- Reader 6: kept the KSM sentences (brief), the audit-number map and the version-comparison note (it backs a "checked and found clean" item).

## proof-aem-README.md (7 cuts)
- Adopted: 6. Rejected: deleting "At boot the journal records the seal failure without a reason" from the lead (it is one of the three findings this folder supports).
- Reader 5: added to the step table that `tpm2_pcrread` read the PCRs where the README's `cat /sys/class/tpm/tpm0/pcrs` fails (aem-02-setup.txt lines 3-17); end-to-end unsealing is already under "Not tested".
- Reader 6: kept the KSM sentences (brief).

Checks after the changes: style-check --kind issue 0 failures, 0 warnings on all six pages; render_md.py --check 0 errors, 0 warnings; check_index.py passes. No round 3: two clean rounds, the round-2 edits are cuts plus facts the readers asked for.
