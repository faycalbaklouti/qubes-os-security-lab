# Clarity judgement: QubesOS/qubes-antievilmaid#49 (head bb057f93)

Read: live body (14.0 KB, 2 folds), no comments, reviews or inline comments, diff (one commit).

What a maintainer needs first: the label check is only a prefix check and labels can contain `/`, so paths leave the AEM dirs; install renames using the old label unchecked. The opening paragraph says exactly that. The table of stock vs PR steps is visible and is the decisive evidence. Both good, left as is.

Fixes: the Tested paragraph had no link to the published logs; added. The untested list missed "booting from the AEM stick itself" (stated in the proof README) and its second sentence started with an unclear "There"; fixed wording, meaning unchanged. A whole-screen VGA capture of the PR's normal boot (secret shown, "Never type in your disk password..." prompt) is embedded under the table: it is what a user actually sees and it backs the "normal boot: same" row. Checked by eye: 1280x800 full framebuffer, not blank, only a throwaway test secret and swtpm identity on screen.

Folds: two (stock, PR), one per run, which is right. One confusing excerpt: the stock fold showed boot2 ending in "Failed to seal secrets ... Terminated", which reads like stock sealing is broken, but in that boot the test simply never removed the stick. Swapped for the stock normal boot4 excerpt (verbatim console lines plus the journal's "Finished anti-evil-maid-seal.service"), with a one-line note on boot2.

Kept: all caveats (no DRTM/TXT, no Xen boot, no hardware TPM, PCRs 0+13 stand-in), shellcheck line, Fixes line, disclosure last.
