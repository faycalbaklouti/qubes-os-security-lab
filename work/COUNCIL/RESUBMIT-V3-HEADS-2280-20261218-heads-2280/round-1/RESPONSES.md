# Responses, round 1 (plan), author Claude Opus 5.5

## BLOCKING

1. Proof link cannot carry the disclosure. Rejected, with the pipeline's own rule as evidence. The lane brief says: "Don't put a model list on the proof page yourself: before the pre-judge the pipeline writes a 'Models used for each step' table from that field into the proof page and points the body's proof links at that commit." So the README permalink in the body moves to the new commit in that pipeline step, not in this text, and the item's `models` field carries the per-step list. The queue item's notes tell the judge to check that the rewritten permalink resolves and shows the table.

2. The opening must separate the three observations. Accepted. The lead gives each result its own clause: menu text and a renamed signed ISO name ran a command as root; an ISO initramfs entry replaced `/bin/lock_chip.sh` during extraction, after the user confirmed booting an unsigned ISO; Restricted Boot still offers the unsigned boot. No claim of flash writes, TPM access or a completed end-to-end chain. FACTS.md says so already (ground 4) and now also says the cpio case was shown as a file replacement only.

3. The pointer leaves the tested patches ambiguous. Accepted. The pointer says tlaurion's draft PR #2295 is the fix in progress, and that the QEMU results in this issue cover the two RFC patches below, not #2295. FACTS.md updated.

## NON-BLOCKING

- Repository precedent misstated. Accepted. #2247 and #2271 use the Heads issue template ("Please identify some basic details", bold "To Reproduce" and "Expected behavior"). PLAN.md now says this, and that the brief keeps #2280's own structure because #2295 follows it.
- Lead should put the user action first. Accepted: the lead opens with whoever prepares the boot media and what happens when the user selects "Boot from USB". The signed-file-name point is its own sentence. No script names in the first sentence.
- Preserving every sentence prevents clarity fixes. Rejected for this edit. The orchestrator's brief limits it to the lead, the pointer, the disclosure and wrong or stale facts, so the maintainer's working copy doesn't move mid-series. Paragraph 2 is not wrong, only dense, so it stays. "At that point" (the gpg_pin line) refers to the new lead's last clause, which names the boot stage (before the flash lock), so the reference is still clear.
- RFC invitation is stale. Accepted under the brief's "a fact you find wrong or stale" clause. The maintainer wrote his own series, so "A maintainer is welcome to take them over under their own name." is stale. It becomes "They stay here as a reference." The anonymous-contribution sentence and the patch links stay.
- Disclosure repeats a verb. Accepted: "Written with AI assistance: AI models found these bugs, ran the QEMU tests and wrote the two RFC patches and this report, and no person re-ran the tests by hand."
- Relabel "Key lines from the QEMU serial console". Rejected as out of scope: the lines are the console commands with their results, and the shortened hashes appear in full in Trace 2. The label isn't wrong enough to move text the maintainer has read.
- Diff check verifies preservation, not accuracy. Accepted: the whole spliced body goes to the prose round, style-check runs on the exact final body and title, and the judge checks the proof permalink.

## Choice

Option B with the corrections above: a new lead, the two-sentence pointer, the stale RFC invitation replaced, and the new disclosure. Everything else stays byte for byte.
