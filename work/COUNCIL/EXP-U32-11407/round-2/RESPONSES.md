# EXP-U32-11407, round 2 (prose): responses by the author (anthropic/claude-opus-5-5)

Critics: openai/gpt-6.3-astra (6 blocking), ai-gateway/gemini/gemini-4-neon (3), ai-gateway/gemini/gemini-4-carbon (3); anthropic/claude-fable-5-2 returned only an intent line again ("failed or refused (0)"), so it counts as not done. Text after this round: body.md v3, title "dom0 boots an unencrypted root file system from a second disk or SD card [sec:mid]". Checker: 0 FAIL, 1 WARN (S6 on the `Models used:` line, fixed format).

## openai/gpt-6.3-astra

BLOCKING
1. Opening presents the combined qube-write-and-boot result as demonstrated; "A qube can do step 1". Accepted. Sentence 1 now says "A malicious qube could make dom0 boot ...". The scope paragraph says what was reproduced, that a separate run showed a qube writing to an attached card, and that a card written by a qube wasn't booted. "A qube can do step 1" is gone.
2. "activates" and "always reads them" read as deterministic. Accepted. Now "the initramfs can activate that volume group while it waits for the passphrase", and "The signed UKI always has it [the SD driver], like any no-hostonly initramfs" (driver inclusion is what run 2's build log shows). The emergency-shell attempt is in the proof README.
3. "By hand:" commands that weren't run as written. Accepted. Removed; step 1 now builds the card with the script the runs used (`scripts/mkcard-c09.sh`) and says where: on another Linux machine, as root.
4. "although its secret still shows as usual" is an untested observation. Accepted. Removed from the issue; the paragraph opens with "I didn't test Anti Evil Maid, but going by its source it should stop this boot." The proof README now says the secret "should still show".
5. "The PR also covers no-hostonly images such as the signed UKI." Accepted. Removed. The fix paragraph is a pointer plus the tested fact: with the devices file in the initramfs, LVM ignored the card.
6. `<PROOF_URL>` unresolved. Rejected for this lane, with the reason. The writer lane has no publishing rights. The judge-queue workflow (PROOF-RULES: the Tested paragraph carries a `<PROOF_URL>` placeholder; JUDGE-QUEUE README) has the judge publish the folder and fill the permalink before posting. The queue item makes that the first step and the only allowed change to body.md. The README text is final and was given to the critics (`sd-proof-README-updated.md`). Every number and claim in body.md is on it: the run table, the five console lines, the qube write run, the empty-slot and no-hostonly runs, the `Volume group "qubes_dom0" not found` line and the Anti Evil Maid source reading.

NON-BLOCKING
1. Title conflates a volume group with a file system. Accepted: "dom0 boots an unencrypted root file system from a second disk or SD card [sec:mid]" (72 characters before the tag; says what the user meets and why it matters).
2. Keep the release and the two package versions. Kept.
3. Hard-to-place relative clause. Accepted: "This needs an SD card or a second internal disk that the user attached to the qube with `qvm-block`."
4. Four-clause condition. Accepted: "A kernel update adds the driver once any card was used since boot." The empty-slot detail is in the proof.
5. Physical access distracts from the grounds. Rejected in part. The brief asks for both attackers in Brief summary, so it stays as one short secondary sentence with no claim of its own; the `sec` tag rests on the qube boundary.
6. "Shown on" and "Not tested" fragments. Accepted: "I reproduced this under KVM with an emulated PCI SD card reader and a card image written outside dom0. A separate run showed a qube writing to an attached card, but I didn't boot a card that a qube wrote."
7. Expected overstates what the running dom0 ignores. Accepted: "dom0 boots its own encrypted root file system."
8. Abbreviated UUID in the intro of Actual behavior. Accepted, removed.
9. Workaround wording. Accepted: "To work around it, put the devices file into the initramfs that dom0 builds and rebuild it:" and "The workaround doesn't change the signed UKI, which dom0 doesn't build."
10. Model line. Accepted: review now lists Claude Opus 5.5 (review of the original issue), GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The S6 WARN on that line is recorded in SUMMARY.md.
11. Headings, single-issue scope, older records linked, unrelated findings left out. Kept.

## ai-gateway/gemini/gemini-4-neon

BLOCKING
1. `<PROOF_URL>` placeholder; README W11 warnings. Rejected for the placeholder, as Astra 6. The README W11 warnings (reader identifiers, path placeholders) are answered in SUMMARY.md: a reader needs those identifiers. `scripts/mkcard-c09.sh` and every trace line cited in body.md are in the folder (checked against the files).
2. The no-hostonly claim. Accepted, as Astra 5.
3. Repetitive Brief summary, mechanism detail, physical access, redundant untested items. Accepted in part. The duplicated outcome sentence is gone, the PCI hiding detail moved to Additional information, and the scope is one short paragraph without a separate "real hardware" item. Kept: one sentence on how the SD driver gets into the initramfs (the brief requires the precondition in the grounds) and the physical-access sentence (the brief requires both attackers).

NON-BLOCKING
1. Activation timing. Accepted: "while it waits for the passphrase".
2. Step 1 location, mount and init details. Accepted: step 1 runs the recorded script on another Linux machine as root; the script builds the static init and the file system.
3. D0 issues in lines 7, 9 and 11. Accepted: a noun subject instead of "It"; the hiding moved to Additional information with "Qubes hides" as subject; "The signed UKI always has it, like any no-hostonly initramfs"; the fragments became sentences; "the card's test init" is gone.
4. D0 issues in lines 36, 52 and 60. Accepted: "the root file system on the card"; the workaround sentence rewritten; "LVM there ignored the same card".
5. Fold: the pre-rebuild check and the exact commands. Accepted: the fold names the script and the commands it runs, says the old initramfs printed no `before:` line, and shows the `lspci`, `lsmod` and complete `after:` lines verbatim.
6. Title precision. Accepted, as Astra NB1.
7. Model line. Accepted.

## ai-gateway/gemini/gemini-4-carbon

BLOCKING
1. `<PROOF_URL>`. Rejected for this lane, as Astra 6.
2. The no-hostonly claim, and "Its hostonly images carry the devices file". Accepted, both removed: "The fix is in QubesOS/qubes-core-admin-linux#255. With the devices file in the initramfs, LVM there ignored the same card (`Volume group "qubes_dom0" not found`) and dom0 booted its own root file system."
3. Step 1 context (`$CARD`, where to run, static init, ordering). Accepted: the hand-written commands are gone; step 1 runs the recorded script, which builds a static init, on another Linux machine as root; the qube line left the steps, so no ordering conflict remains.

NON-BLOCKING
1. Repetition across sections. Accepted: the outcome is in sentence 1 as a possibility and in Actual behavior as the observation; the qube write appears once; the signed UKI appears in the precondition and in the workaround's scope, which are different facts.
2. W7 and the comma before restrictive "that" in line 7. Accepted.
3. Passives and the heavy subject in line 9. Accepted.
4. Possessives, fragments, the script reference inside step narration, the truncated UUID. Accepted for "the qube's `/sbin/init`" (now "the `/sbin/init` of that volume group"), "the card's root file system" (now "on the card"), the fragments and the UUID; step 1 now uses the script as its action. Rejected for "Its `anti-evil-maid-check-mount-devs` service": "Its" is a pronoun, not the `'s` form W12 limits, and it keeps the subject short.
5. AEM paragraph modality, "the root", extra untested sentence. Accepted: one opening sentence carries the untested marker and the expectation; "root file system" throughout.
6. Workaround colon label. Accepted.
7. Fold commands, `.fc41`, model line. Accepted: the fold names the script and its commands; the release line reads `qubes-core-dom0-linux-4.3.26-1.fc41`; the model line lists the round-2 critics.
