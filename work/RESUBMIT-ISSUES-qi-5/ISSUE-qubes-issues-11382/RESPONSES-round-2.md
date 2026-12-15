# Responses to round 2, RESUBMIT-ISSUES-qi-5-11382 (claude-opus-5-5, 15 Dec 2026)

Round 2 was clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon as fallback for the Claude Fable 5.2 slot, which returned only its routing sentence). The text changes anyway, because the review list was missing Gemini 4 Carbon, so I applied the non-blocking points too and run round 3.

## Gemini 4 Carbon
- Sentence 1 (lead, W12, duration): fixed in part, "Anti Evil Maid temporarily mounts its USB stick over /usr/lib during boot when the stick has the label aem/../../../lib." No possessive, duration stated. The path and the label stay, as Neon advises: they are what the user meets (lane note answers WARN lead).
- Actual coordination, the unlock step and the mount: fixed. Actual: unseal accepts the label and reports the error, and AEM shows no secret; after the disk is unlocked, the sealing service mounts the stick at the traversed path, which resolves to /usr/lib, and syncs to it; then the journal line and the token path. Steps 4 to 6 now include unlocking the disk although AEM shows no secret.
- Step 4, Expected and the PR pointer: fixed. Expected adds "and the sealing service doesn't run"; the outcome sentence after "Fix:" is removed.
- "Unseal" and the cause permalink: fixed. "The unseal script passes the rest of the label on to the sealing service. That service builds its mount and file paths from this suffix." The permalink points at the prefix check, anti-evil-maid-unseal L57-L60 at c085d776 (version 4.2.1), whose message is the one Expected quotes. The suffix cache under /run is left to the PR; the fold shows its effect (/var/lib/tpm/aem/../../../lib/key.pcrs).
- Non-security reason: fixed. "I'm treating this as a bug, not a security issue. Changing the label takes write access to the AEM stick, and the sealing service runs only after the user unlocks the disk although AEM showed no secret." The documentation sentence stays. The tag stays [bug:mid]: the cross-family kind review (SEC-KIND-XFAM) found the security claim needs more evidence.
- Models line: fixed, Gemini 4 Carbon added.

## Gemini 4 Neon
- Line after the fold: fixed, the record link is the first line inside the fold.
- it/its in the cause: fixed (two sentences, "this suffix").
- Actual sentence 1 (S7, S6): fixed.
- "Unseal" as a noun: fixed, "The unseal script".
- Fold summary: fixed, "console excerpts, file listing and journal".
- WARN lead: kept the mount target and the label in sentence 1, as you advise; the reason is in the lane note.
- Unlock step: fixed (step 5).
- Title proposal (context only): title.proposed.txt now names the specific label. It is not part of this edit.

## GPT 6.3 Astra
- "temporarily ... during boot": fixed.
- Step 1, separate install and first boot: fixed (steps 1 and 2). Step 7 (ls -l and journalctl) gives the same observation as the harness lines "# after boot:" and "# journal of that boot:" in the fold; it was not run verbatim, and the fold labels keep that visible. A new AEM boot needs the emulated-TPM VM lab, so I didn't re-run it for this text.
- Split of the Actual sentence: fixed; the unlock comes before the sealing service.
- Repetition of the mechanism: fixed, it is explained once in Additional information.
- Scope of the non-security judgement: fixed with the wording above; the documentation link stays.
- Fold label and the record link: fixed; the link is inside the fold, so only the trailer follows it.
- Decisions to keep, title warning, S6: no change; warnings answered in the lane note.

## Choice
B narrowed, as all three valid critics chose.
