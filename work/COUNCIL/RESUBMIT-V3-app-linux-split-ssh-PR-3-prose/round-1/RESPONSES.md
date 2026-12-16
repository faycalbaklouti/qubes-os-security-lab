# Prose round 1 (cut-only): responses by Claude Opus 5.5

Body draft by Claude Fable 5.1 (prose_writer.py, clean context, from FACTS.md, final.diff and three merged maintainer PR bodies). Before the round I added what the writer had left out: the four security grounds as FACTS.md states them (the draft lacked what the attacker controls, the opt-in precondition and the "showed" clause), the disclosure sentence, the title moved to title.txt, and the testing fold cut to five sentences. Cut critic and reader: GPT 6.3 Astra. Result: clean, 12 cuts applied to body.md, 0 to title.txt, 0 open reader points.

Final files: `/srv/lanes/RESUBMIT-V3-app-linux-split-ssh/out/PR-3/body.md` and `title.txt` (copied to `PR-3/` in the lane dir on the lab host). Title unchanged by the round.

## Cuts

All 12 taken.

## Restored after the cut

- "The SELinux labelling of the helper scripts is unchanged." The cut merged it into "I asked separately about changing the helpers' SELinux labelling because ...". That merge dropped the limitation behind `Related to` and gave the wrong reason for asking. The sentence now reads "The SELinux labelling of the helper scripts is unchanged. I asked about it separately, because moving them or adding a file context affects paths the Ansible collection's tests check."
- "the repository's test_080 showed": the cut removed what showed the effect, which is one of the four security grounds. style-check failed on it ("missing: what was shown"). The sentence now reads "... in a Fedora 44 vault, the repository's test_080 showed a service-loaded `-c` key signing without confirmation."

## Words changed after the cut

- "without the key's confirmation, host or lifetime limits" became "without the confirmation, host or lifetime limits set for each key" (style-check W12: two possessives in the first sentence).

## Reader

- Answer 6 quoted three sentences. The labelling sentence holds a required fact and stays, restored as above. The disclosure sentence always stays. The three-tests sentence held no required fact (the tests are in their own commit and in the testing fold), so I deleted it.
- Answer 5 and 7 (ordinary keys without an option file, add's read failure, destination and lifetime limits after service start): the testing fold already says the plain key signs and the `-h` key is refused. The proof page shows the `-t 60` key expiring and the error steps. No change.
- Title reader: the title is the fix commit's subject plus the confirmed tag, as the repository's commit style and D2.1 ask. The body carries the conditions. No change.

style-check `--kind pr-body`: 0 failures, 1 warning (S6 long sentence: the disclosure, which must be one sentence).
