# Round 4: responses (series and private report)

Only the Claude Fable 5.2 critique is valid (see SUMMARY-NOTE.md). It has no blocking point. Every non-blocking point
is answered below. The revisions were written by Claude Opus 5.5 (anthropic and ai-gateway-anthropic routes) as
refusal fallback for Claude Fable 5.2. The code did not change: tree 98b668852664061090841570457d85315d3df091 before and
after, `git diff --shortstat` against 41ffdc2844dc: 1 file changed, 34 insertions(+), 16 deletions(-) before and after.
The test scripts in REPORT.txt are byte-identical to the round-4 input.

1. Question 1 asks about policy, not about the hardware fact that decides whether patch 3 is right. Fixed. The first
   question is now "What do the 82576 and I350 do with a frame that matches two receive address entries?", with why
   it matters (after patch 3 a VF gets an entry of its own for an address that another pool uses, as before v4.18)
   and what I saw (the emulated 82576 delivers such a frame to both pools; real hardware not checked). The
   duplicate-rejection question is second, the trust question third.
2. Patch 3, "Which pools then receive a frame is up to the hardware." Fixed: "I don't know which pools a real 82576 or
   I350 delivers such a frame to. The emulated 82576 delivers it to every pool that has an entry for the address."
3. The changelogs don't name the tools. Fixed. Each commit message now says what the tools did ("AI tools found this in
   a code review and wrote the patch, the test script and this message.") and names them on one line before the Fixes
   tag: "Models used: Gemini 4 Neon, GPT 6.3 Astra, Claude Fable 5.2 and Opus 5.5". The per-step split stays in the
   cover letter and the private report: our text checker allows model names only on the model line, and a per-step
   line doesn't fit in the 75 columns that checkpatch allows for commit text. The note below `---` no longer repeats
   the AI sentence.
4. "wrote the patch and its test". Fixed: "the patch, the test script and this message".
5. Cover letter, "with the VF passed through to a KVM guest, not on real hardware" is wider than the evidence. Fixed
   with the proposed wording: "I saw all of this on the emulated 82576, not on real hardware." The test paragraph says
   which run used passthrough.
6. "the 82576 that QEMU (8.2.2) emulates" three times in the cover letter. Fixed: the full name is in the test
   paragraph only, and "the emulated 82576" elsewhere. Each commit message keeps the full name once, because a commit
   message has to stand alone in git.
7. REPORT.txt, "I wrote this report ... with AI assistance." Fixed with the proposed wording, "AI tools wrote this
   report, the scripts and the patches." I also added the full model line and "Written with AI assistance." there, so
   the private mail names the models itself: security@kernel.org gets only that mail, not the cover letter.
8. REPORT.txt greeting. Fixed: "Hi Tony, hi Przemek," and "This mail has ...".
9. `<PROOF_URL>` is still literal. Accepted as proposed: the queue item tells the judge to replace it (commit permalink
   of the published proof README) and to check the final mbox for `<PROOF_URL>` and `<MESSAGE-ID>` right before
   sending. The temporary section of the private report says the same to the reporter.
10. Optional lore.kernel.org link next to the pipermail link for the I350 log. Rejected: lore.kernel.org refuses
    non-browser clients from our hosts, so I can't open or check a lore URL, and an unchecked Message-ID link could be
    wrong. The pipermail page is the list's own archive. The link stays below `---`, not as a Closes: tag, as the
    critic says.

CHOICE and trade-offs: the critic agrees with the series on all of them (B2 reuse rule in
igb_mac_entry_can_be_used(), three patches, clearing on reset as ixgbe does, forward declaration, one helper, the
private reproducer with security@kernel.org only on that mail, no Cc: stable in an unsigned RFC). Nothing changed there.
