# FINDINGS-EXP-U55 council round 1: responses

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 blocking points.

## Cuts

All 28 cuts were applied as given, by exact string replacement in the six pages (each cut found in the text; the two cuts in both advisories and the three in both source-build READMEs applied in each). Each cut was checked against the raw logs, and none makes a claim wrong.

One fact that a cut removed was restored. Cut 6 deleted ", and no Xen release has a fix yet" from the "Am I affected?" section of advisory 85. Without it the reader sees the package version but not whether it is affected, so the sentence now ends "`xen-hypervisor-4.19.6-7.fc41.x86_64`, an affected version."

## Reader, answer 5 (questions before merging)

1. Prototype release builds passed 2 of 3 and 1 of 3 boot cycles; did an unchanged build show the same? Fixed in the text: both normal-use sections now say "No build without the fix ran this check." The logs show what failed (no guest output, or no ping result, within the 60-second cycle) and the pages say exactly that, without guessing a cause.
2. Can readers reproduce the prototype results without the patches? No text change. The patches are left out on purpose: they were written in an earlier mixed-model lane that included Gemini and Kimi, and the Xen Project takes our reports without patches. The pages say the patch isn't published and describe each fix in words.
3. Are two vCPUs necessary or only sufficient? Fixed: the security grounds of advisory 85 now say "The race uses two vCPUs of the qube, and the default `sys-net` and `sys-usb` have two." The single-vCPU case stays under "What was not tested", and the workaround idea keeps "probably".
4. Basis for "Qubes OS will get the fix with a Xen update"? Fixed: the sentence is now conditional, "When Xen fixes the bug, Qubes OS will get the fix with a Xen update."
5. Does the main proof of advisory 85 distinguish the prototype variants? No change needed: that README (already in the tracker) describes its "08 only" and "all seven" test builds, and advisory 85 names the proof-folder test build and the source-build prototype fix separately, each with its own result.

## Reader, answer 6 (sentences skimmed)

- "See the [proof][proof], the [runs on Xen built from source][src] and the [audit notes][notes]." Kept in both advisories: it is the only link from the advisories to the audit notes page, which holds the corrected and refuted claims and the clean results. The same line is in the other advisories of this folder.
- "The unsent Xen report describes the bug, reproducer and required fix." and "It omits the patch at Xen's request." Deleted in both advisories. The Upstream row of each classification table already says that the report is written, has no patch and isn't sent.

## Other edits after round 1

- Each "Models used:" line now ends with "review of this text by GPT 6.3 Astra".
