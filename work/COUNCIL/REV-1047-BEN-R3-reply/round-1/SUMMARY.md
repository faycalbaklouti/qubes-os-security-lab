# Council REV-1047-BEN-R3-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.draft.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader reply.draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.draft.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R3-reply/round-1/cut-reply.draft.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The other commits and the final tree are unchanged." WITH "Other commits and the final tree are unchanged."
- REPLACE "The description has a new table with" WITH "The new table in the description has"
- REPLACE "Only the PCI listing has a cache, and its first run after a restart is 60-130 ms slower than later ones." WITH "Only the PCI listing uses a cache. Its first run after a restart takes 60-130 ms longer."
- REPLACE "The rest is the running qubes: on main `qvm-block ls` goes from 2.0 s at 8 qubes to 7.6 s at 30, on this branch from 0.37 s to 0.89 s." WITH "From 8 to 30 running qubes, `qvm-block ls` goes from 2.0 s to 7.6 s on main and 0.37 s to 0.89 s on this branch."
- REPLACE "listing the USB storage devices of sys-usb" WITH "listing sys-usb's USB storage devices"
- REPLACE "One caveat on #9902: at 30 running qubes," WITH "For #9902, at 30 running qubes,"
- REPLACE "But the longest concurrent `qvm-ls` call during attach and detach was about 3.2 s on both builds" WITH "But during attach and detach, the longest `qvm-ls` call took about 3.2 s on both builds"
- REPLACE "Do you still want #9902 closed by this PR?" WITH "Should this PR still close #9902?"

### Reader

1. The author combined the four PCI commits, added benchmark results at several qube counts, and clarified which device listings use a cache. They ask whether the faster block device attachment is enough to close #9902, given that `qvm-ls` still stalls.

2. Users with many running qubes wait longer to list or attach USB storage devices from sys-usb. During attachment and detachment, `qvm-ls` can also stall for about 3.2 seconds.

3. PCI listings cache devices and their attachments. Block device listings look up attachments once per listing. The first PCI listing after a restart costs an extra 60–130 ms.

4. Looking up attachments once per listing cuts the time spent listing and attaching block devices as the number of running qubes grows. Why PCI needs a persistent cache instead is not stated.

5. I'd check what #9902 actually reports before closing it. If the reported problem is the freeze or involves `qvm-usb attach`, the results here don't establish that it's fixed. I'd also check how the PCI cache stays current when attachments change.

6. I would have skimmed these sentences:

   > Other commits and the final tree are unchanged.

   > Written with AI assistance (squash, commit messages and measurements by Claude Opus 5.5, reply drafted by Claude Fable 5.1, reviewed by GPT 6.3 Astra).

7. Yes, in the PR description. I'd want to compare the first and subsequent PCI listings and see how the `qvm-ls` stalls were measured. There's no “Testing and verification” section in this reply.
