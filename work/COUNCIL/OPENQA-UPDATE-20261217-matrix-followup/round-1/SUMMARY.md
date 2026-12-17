# Council OPENQA-UPDATE-20261217-matrix-followup, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-followup-ben.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 41 s |
| reader matrix-followup-ben.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-followup-ben.md

Cut text: `/srv/lanes/council/OPENQA-UPDATE-20261217-matrix-followup/round-1/cut-matrix-followup-ben.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Test result for the cleanup() fix: on a bare-metal 4.3.2 machine, a" WITH "On 4.3.2 (bare metal), a"
- REPLACE "while its net qube was still starting" WITH "while its net qube was starting"
- REPLACE "after qubesd had removed it" WITH "after qubesd removed it"
- REPLACE "With the fix it was killed and removed once its start finished, in both tries, and TC_21, TC_10 and TC_04 showed no new failures." WITH "The cleanup() fix killed and removed it after startup in both runs. TC_21, TC_10 and TC_04 showed no new failures."

### Reader

1. This reports a race when dropping a preloaded disposable while its net qube is starting. The author reproduced it on bare metal and verified that the cleanup fix worked in both runs.

2. Users of preloaded disposables can end up with a qube still running and its volumes still present after qubesd removes it.

3. The fix kills and removes the disposable after startup completes.

4. Not stated.

5. Does the fix also remove the volumes? What happens if startup fails instead of completing? Were there existing failures in the three test groups?

6. “Written with AI assistance (tests and text by Claude Opus 5.5).”

7. Yes, if available. I'd check the before-and-after evidence for volume removal and the results of the three test groups. There's no “Testing and verification” section in this message.
