# EXP-U32-11407, round 5 (arbiter, prose): responses by the author (anthropic/claude-opus-5-5)

Critics: ai-gateway/gemini/gemini-4-neon (1 blocking, "blocks submission"), openai/gpt-6.3-astra (0 blocking, "ready"). anthropic/claude-fable-5-2 returned only an intent line and ai-gateway/gemini/gemini-4-carbon an empty file; both count as not done. Text after this round: body.md v6. Checker on v6: 0 FAIL, 1 WARN (S6 on the fixed-format `Models used:` line).

The arbiter split on point (1). The skill says to follow the arbiter, and where critics disagree the evidence of the maintainers' preference decides. Gemini 4 Neon's evidence (QSB-111, D4.2) and its finding that the clause reasoned backwards decide it. Astra's own reason ("context for the Anti Evil Maid correction") also places the sentence next to Anti Evil Maid, as Astra suggested in round 4. Both critics sided with the author on (2) and (3).

## ai-gateway/gemini/gemini-4-neon

BLOCKING
1. Physical-access sentence in Brief summary, with "which matters on systems without Anti Evil Maid". Accepted. The reasoning was wrong: where the boot files aren't checked, physical access can change the unencrypted `/boot` anyway, so the card adds something only where the boot files are checked, and it changes none of them. Brief summary now carries only the compromised-qube grounds. Additional information has the corrected case right before the Anti Evil Maid paragraph: "Someone with brief physical access could insert such a card too. The card changes no boot file, so neither the signature check of the signed UKI nor the measurement by Anti Evil Maid would notice it." The Anti Evil Maid paragraph then says its source shows it should still stop this boot. Sources: QSB-111 and security-writing.md section 5 (physical access is outside the Qubes security model), D4.2; the proof README ("The AEM secret should still show before the passphrase prompt, because no measured file changes"); the verifier's notes (the signed UKI under Secure Boot and Heads have no dm-crypt check). The lane brief listed both attackers for Brief summary. This text departs from it on the arbiter's evidence and the user's rule of 14 Dec that the first lines say on what grounds the item is a security issue. SUMMARY.md records the departure.

NON-BLOCKING
1. `<PROOF_URL>`: kept (both arbiters agreed). The queue item makes publishing the proof folder and replacing the placeholder the judge's first step, and the only allowed change.
2. W7 pronoun shift and the `u32-` script name in the fold intro. Accepted: "A script from the records ran in dom0 with the card inserted. It listed the SD controller, the card and the loaded MMC modules. Then it hashed the initramfs and listed its MMC and SD drivers, before and after `kernel-install` rebuilt the initramfs." The script name is gone from the prose; the proof README lists it.
3. T3 identical openers and the stiff verb in the Anti Evil Maid paragraph. Accepted: "I didn't test Anti Evil Maid, but its source shows that it should still stop this boot. Its `anti-evil-maid-check-mount-devs` service runs after the LUKS unlock and before the root file system is mounted. It stops the boot when the root volume isn't on dm-crypt."
4. T3 noun repetition. Accepted: "To work around the bug, include the devices file in the initramfs that dom0 builds:" and "In a separate run, a qube wrote to an attached card, but I didn't boot a card written that way."
5. W7 loose pronoun in Actual behavior. Accepted: "The test init from the card runs as PID 1 under Xen and can read the unlocked LUKS volume:"
6. Step 1 prerequisites. Accepted, checked against `mkcard-c09.sh` (it runs `gcc -static` on `init-boot.c` from its own folder): "In a throwaway Linux VM with gcc, a static C library and the LVM tools, run `scripts/mkcard-c09.sh` ... The script compiles `init-boot.c` from the same folder into a static test program. Then it writes a raw card image ..."
7. S6 on the `Models used:` line and the S3 note on "been inserted": kept, as the critic advised.

CHOICE: A, with the arbiter's decisions. Followed.

## openai/gpt-6.3-astra

NON-BLOCKING
1. Keep the physical-access sentence in Brief summary. Not followed, for the reasons under Neon's blocking point: the clause's reasoning was wrong, and the critic's own reason (context for the Anti Evil Maid correction) puts it next to Anti Evil Maid, where it now is.
2. Proof permalink: kept as a judge step (agreed).
3. `U32-` prefixes in the verbatim serial lines: kept (agreed).
4. Title, priority, template, release line: kept.
5. Optional "I reproduced the boot under KVM". Kept "this": the same paragraph says the card image was written outside dom0, that physical hardware and the signed UKI weren't tested, and that a card written by a qube wasn't booted.
6. Reproduction, Expected, Actual: kept.
7. Cause, mitigation, fix status: kept; the fix sentence still claims only the tested hostonly result and nothing about the unpublished revision.
8. Scope and omissions: kept.
9. Linguistic checks: kept; the S6 warning is the model line.

CHOICE: A, edit in place once the proof permalink is available. Followed.

## Found by the checker after the revision

Removing "A separate run showed a qube writing ..." exposed that "what they control" was only matched by that incidental "writing" (`style_check.py` security-grounds FAIL on the first v6 draft). The grounds now say it directly, in the QSB form with the user's action: "The qube controls the contents of an SD card or a second internal disk that the user attached to it with `qvm-block`." The checker then gave 0 FAIL.

## Not changed

Everything else in body.md v5, the title and the proof README (byte-identical to the round-5 input, sha256 9c6b9a87...).
