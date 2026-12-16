# FINDINGS-EXP-U48-A2 council round 1: responses (author Claude Opus 5.5)

Result was clean (every reader restated the lead). Each cut and each reader point is answered below.

## docs.patch (24 cuts)
- Adopted as written: 21 cuts.
- Adjusted: "Testing found no way to run commands through it" -> "In the code, the file's values end up only in the dialog text. The verification found no way to run commands through them." The check was source reading, not a test; the evidence tier must stay right.
- Rejected: deleting "Two low-rated security issues have advisories." The deletion left "A third issue" without an antecedent and removed which findings are security issues.
- Adjusted: kept "pull request" before QubesOS/qubes-doc#1774 so a reader knows what the link is.
- The script applied "See the [audit notes] for other findings" to the first advisory only; applied to both, then merged with the proof-folder sentence (reader 6).
- Reader 6 (skimmed): deleted "No duplicate report was filed.", "The owner must dismiss the dialog again." and "Nothing new went upstream." (merged into the next sentence as "so this audit sent nothing new"). Kept "The release range comes from the tagged source." and "The test stopped once the file was written." (the cases a reviewer would assume were tested; the reader's own question 5 asks about both), "Verification reclassified ..." (the brief requires the page to say where the verifier corrected the finder) and "This is confusing but safe." (why it isn't a security issue).
- Reader 5: lead now says Heads stopped the boot "when an older signed /boot was played back" (was ambiguous); "Six findings have no security impact" -> "no demonstrated security impact"; the fwupd range already separates the tested build from the tagged source; the ROM destination sentence describes the code path and the next sentence states the test's stand-in folder; links checked with render_md.py --check (0 errors).
- Own fix found in the claim audit: "changed its disk offline in nine ways" -> "tried ten offline tamper cases" (cases 1-9 plus 5b).
- New facts after reader 3's questions (all checked on 16 Dec): no Qubes OS package carries the 2.1 code (qubes-fwupd at 2.0.16-4); Heads master 159aefd6 has no code reading /boot/updates (shallow clone, grep of initrd/); fixing the wait alone would open the unsigned path on main.

## proof-heads-README.md (16 cuts)
- Adopted: 14. Adjusted the lead cut to keep the main clause first (T1): "Heads booted an installed Qubes OS 4.3.2 on its QEMU board with a TPM 2.0 and unlocked the disk with a TPM-sealed key."
- Rejected: dropping why the USB-disk builder isn't in the folder. The brief asks for the scripts verbatim, so the omission must be disclosed.
- Reader 5: "A kernel update alone changes the same files" had no update-only run behind it; replaced with what the screenshots show (Heads names grub.cfg as changed but shows no content differences). Added how cases 8 (extra disk through hvm.sh) and 9 (tamper.sh save-state) are run.
- Reader 6: deleted the audit-notes sentence and the two hwids sentences. Kept the KSM sentences (the brief requires the KSM state in proof READMEs), the note on the two unpublished screenshots (omitted evidence is disclosed) and the placeholder note (needed to run the scripts).

## proof-fwupd-README.md (19 cuts)
- Adopted: 17. Adjusted "run_case.py makes four changes to a real update": the HTTPS stand-in comes from the UpdateVM scripts, not run_case.py, so the paragraph now says which part each sets. Kept "not running" instead of "stopped" (it matches the error message).
- Reader 5: added that the wait patch alone would open the unsigned path on main. The packages question is answered in advisory 08 (no Qubes OS package carries the 2.1 code). Heads master checked for /boot/updates readers (none).
- Reader 6: deleted "The log repeats the three qvm-run tests." Kept the KSM sentences (brief), the numbering map (needed to read the verification logs) and the version-comparison note (it backs a "checked and found clean" item).

## proof-aem-README.md (11 cuts)
- Adopted: 10. Adjusted "The README's kernel support check" -> "The kernel support check in the README" (W12, no possessive on a file).
- Reader 5: added that qubes-doc#1774 doesn't change the package README; end-to-end unsealing is already under "Not tested".
- Reader 6: deleted the audit link sentence. Kept the KSM sentences (brief).

Checks after the changes: style-check --kind issue 0 failures, 0 warnings on all six pages; render_md.py --check 0 errors, 0 warnings; check_index.py passes in the final state and in the proofs-first state.
