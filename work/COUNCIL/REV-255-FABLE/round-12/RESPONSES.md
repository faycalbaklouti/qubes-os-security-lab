# Responses to council round 12 (reply), REV-255-FABLE

Author of the judged reply and of these responses: anthropic/claude-fable-5-2. Critics with a valid critique: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5.

Judged in this round: the reply of 20:59 UTC on 14 Dec (`inputs/reply.md`, sha256 8725e9c4). Result: blocking, three points, all from Gemini 4 Neon; the other two critics raise the same three places as non-blocking. This is the second run of the round (the first was stopped before any critique arrived, `council-logs/round-11-12.restart-NOTE.md` in the lane folder). The reply written from this round is judged in round 15. No code changed: tree f35a6e23, `2 files changed, 32 insertions(+)`.

The new reply, in full:

> I added a cmdline hook for no-hostonly images that writes the LVM devices file at boot when the kernel command line names LUKS devices. The hook takes the list of devices from the LUKS options already there (`rd.luks.uuid=` on a default install), not from a new option, so the installer and GRUB need no change.
>
> LVM in the initramfs then uses only the listed LUKS devices. So dom0 will no longer boot if its root LV needs another PV, for example an unencrypted PV in the root VG. Without a LUKS option the hook writes no file and LVM scans as before. Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit list of devices from the kernel command line?
>
> Written with AI assistance (patch and reply by Claude Fable 5.2, tests by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).

`style-check --kind reply --repo QubesOS/qubes-core-admin-linux`: 0 failures, 0 warnings. With `--all-linguistics` it prints one low prompt, S2 on the question; its subject is "the LUKS devices", three words, and the detector counts the predicate with it.

## ai-gateway/gemini/gemini-4-neon

BLOCKING 1, the first sentence opens with a frame and leaves the push implicit: fixed. The main clause comes first and says what the revision adds: "I added a cmdline hook for no-hostonly images that writes the LVM devices file at boot when the kernel command line names LUKS devices." "For no-hostonly images" now follows the verb.

BLOCKING 2, "The description has the layout I tested." breaks the link to the question and speaks of one layout where the description has several: fixed by removing the sentence. Nothing stands between the limit and the question any more, apart from the sentence you ask for in point 3. The question has its own subject, the LUKS devices, so no pronoun has to reach back.

BLOCKING 3, the reply doesn't say what happens without LUKS and puts both cases into one long question: fixed. "Without a LUKS option the hook writes no file and LVM scans as before." stands before the question. The question is 24 words and no longer repeats the mixed volume group: "Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit list of devices from the kernel command line?" Not added: "just unprotected". No boot showed the takeover on an install without LUKS (GPT 6.3 Astra, round 7), and "LVM scans as before" says exactly what stays the same.

NON-BLOCKING:
- "them" in sentence 2, and the wordy relative clause: fixed. "The hook takes the list of devices from the LUKS options already there ...".
- "that file" and "those devices" reach back over a paragraph break, and the comma chain: fixed. "LVM in the initramfs then uses only the listed LUKS devices." The consequence is its own sentence.
- "LVM uses only those devices" without "in the initramfs": taken, see the sentence above. The second pool that dom0 activates later is not affected (dom0 run R2).

## anthropic/claude-opus-5-5

BLOCKING: none.

NON-BLOCKING:
- The opening frame: fixed, see Neon's first point. I use "I added" where you propose "A cmdline hook now writes", because Neon asks that the sentence name the change of the revision directly, and the revision replies that maintainers approved start from the author's action (D5.2: "Updated comments to explain ...").
- The reply doesn't say that the list still comes from the command line, but from options that exist: taken. "The hook takes the list of devices from the LUKS options already there (`rd.luks.uuid=` on a default install), not from a new option, so the installer and GRUB need no change." "List of devices" are marmarek's words.
- "With that file, LVM uses only those devices": fixed, see Neon.
- "The description has the layout I tested.": removed. GPT 6.3 Astra and Gemini 4 Neon both ask for that, and the description is on the same page as the reply.
- The question, its antecedent and its length: taken, with "list of devices". It stays one question: Neon asked in round 7 for both sides of the decision in the question, and at 24 words it needs no split.
- What happens without a LUKS option: taken, with the commit message's words ("writes no file").
- Placeholder and title of the PR text: both are steps of the judge (`push.md`, steps 1 and 3). The queue item names the body, title and reply files, and the tool that applies the item refuses a body that still has a placeholder.
- The two console notices in the PR text: rejected. The sentence was in the visible text until round 13. Gemini 4 Carbon (round 9: "benign log output in visible prose"), you (round 10: "Move it to the proof README") and GPT 6.3 Astra (round 13: the notices don't affect the merge decision; round 14: "Leave the console notices ... in the proof") asked to move it out, and round 14, the fourth and last round on that text, judged it clean without it. The notices are in the folds, in `test-results.md` section 4 and in the proof README ("Side effects and limits").
- Disclosure, Opus under "text": fixed. Every word of this reply is Fable's; the Opus draft of attempt 2 was set aside (`superseded/opus-attempt2/`). The line now says "patch and reply by Claude Fable 5.2, tests by Claude Fable 5.2 and Claude Opus 5.5". Opus stays under tests for the read-only check that became evidence (`logs/31-dom0-devices-dir-mode.txt`) and for `test-results.md`, which it wrote and Fable checked against the logs.

## openai/gpt-6.3-astra

BLOCKING: none.

NON-BLOCKING:
- The setting before the answer in sentence 1: fixed, see Neon's first point.
- "them", and why the installer and GRUB need no change: fixed. The sentence names the LUKS options and keeps `rd.luks.uuid=` as the default install's case.
- The conditional consequence with its example: kept as you ask. "So dom0 will no longer boot if its root LV needs another PV, for example an unencrypted PV in the root VG." It isn't widened to every mixed volume group, and the next sentence says that a command line without LUKS options changes nothing (R8, R8b).
- The standalone pointer to the description: deleted. The question starts from the LUKS devices, as in your wording; "list of devices" replaces "PV list" (marmarek's words, Opus's point).
- "Without a LUKS option, LVM still scans as before." before the shorter question: taken.
- Hostonly details, attack recap, history, hash, test matrix, proof link and folds stay out; no claim about a signed boot: kept that way.
- Keep the disclosure intact: changed in one place, on the lane record (see Opus's last point). The reviewers it names are the same four models. The mechanical reply check still gives 0 failures and 0 warnings.
