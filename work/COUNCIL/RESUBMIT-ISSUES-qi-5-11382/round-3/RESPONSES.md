# Responses to round 3, RESUBMIT-ISSUES-qi-5-11382 (claude-opus-5-5, 15 Dec 2026)

Round 3 was clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; 0 blocking points). The text changes anyway, because Neon found a factual error (the test VM unlocked the disk with a key file), so round 4 checks the revision. All three critics are already in the review list.

## Gemini 4 Neon
- "In this test, sealing ran after I unlocked the disk without seeing the secret": fixed. The test VM's initramfs holds /etc/luks.key and /etc/crypttab (luksroot.log and scripts/luksroot.sh in the proof folder), so nobody typed a password. The summary now says "with an emulated TPM 2.0 and a key file that unlocks the disk", and the reason reads "Changing the label requires write access to the stick, and sealing runs only after the disk is unlocked, although AEM showed no secret." Sealing writes to /var/lib on the encrypted root (the fold shows "Sealed /var/lib/anti-evil-maid/..."), so it can only run after the unlock.
- Permalink L57-L60: fixed, L57-L61 includes the closing fi.
- Journal and token in one sentence: fixed, two sentences.
- Title proposal: tightened in title.proposed.txt ("AEM mounts its USB stick over /usr/lib when its label is aem/../../../lib [bug:mid]"); context only, not part of this edit.

## GPT 6.3 Astra
- Split after the journal message: fixed.
- Lead "during boot": fixed, "after the disk is unlocked at boot". I didn't write "after you unlock", because in the test a key file unlocked the disk.
- Structure, scope, D4, D6 and the model line: kept as advised.

## Gemini 4 Carbon
- Lead with the label (WARN lead): kept; the label is what triggers the mount, and the lane note answers the warning.
- Step 2: fixed, "Boot once in AEM mode to seal the secrets, and remove the stick when AEM asks."
- Why sealing runs after unsealing failed: fixed. "Before it tries to unseal, it [saves the rest of the label](L117-L120) for the sealing service." Line 120 writes the suffix cache, line 144 starts unsealing, at c085d776.
- Documentation sentence: kept, as Astra and Neon advise, with the anchor #security-considerations (checked on the live page: id="security-considerations").
- PR pointer, fold, title, model line: kept.

## Choice
B narrowed, as all three critics chose.
