# Council RETITLE-11369-20261217, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut TITLES.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 37 s |
| reader TITLES.md: openai/gpt-6.3-astra | ok | 1 | not stated: 2 | 40 s |
| cut PLAN.md: openai/gpt-6.3-astra | 13 cuts applied, 1 not found | - | - | 46 s |
| reader PLAN.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 48 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## TITLES.md

Cut text: `/srv/lanes/council/RETITLE-11369-20261217/round-2/cut-TITLES.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "(title only; body unchanged, no comment, labels untouched)" WITH "(title only; no comment)"
- REPLACE "Old title (live):" WITH "Current title:"
- REPLACE "New title (to be posted):" WITH "New title:"

### Reader

1. The issue asks whether Xen's default microarchitectural mitigations should be reassessed on modern x86_64 CPUs. The proposed edit lowers the feature request's priority from medium to low.

2. Not stated.

3. It replaces `[feat:mid]` with `[feat:low]` and leaves the rest of the title unchanged.

4. Not stated.

5. Has a maintainer indicated that this should be low priority? What evidence supports the downgrade?

6. None. Both titles were short enough to read in full.

7. No. There is no testing section, and a title-only edit needs a priority rationale rather than test results.

## PLAN.md

Cut text: `/srv/lanes/council/RETITLE-11369-20261217/round-2/cut-PLAN.md` (13 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "The `security` label was added on 11 Dec, before any measurement existed." WITH "The `security` label predates the measurements."
- DELETE "What it reveals is whether the other qube was running vector code, a coarse activity signal."
- DELETE "Title words and body stay byte for byte; labels are untouched."
- REPLACE "Trade-off: the suffix sits below the maintainers' `security` label, which the rules allow only with a stated reason; the reason is above and stays in the queue notes, not in a new comment." WITH "Tagging below the maintainers' `security` label requires a reason. Keep the rationale above in the queue notes without posting a comment."
- REPLACE "Keep `[feat:mid]`. No edit, no noise." WITH "Keep `[feat:mid]` without an edit or comment."
- REPLACE "The passive observation is a real cross-qube signal, but it shows only that another qube on the core was using vector registers." WITH "The passive observer learned only that another qube on the core used vector registers."
- REPLACE "No register contents, keys, other secrets or information about what the other qube computed beyond that activity were recovered, and nothing in the body claims more." WITH "No register contents, keys, other secrets or further details of the computation were recovered or claimed."
- REPLACE "`sec` would also need security grounds in the body, which is a body rewrite for a claim we can't support with what was shown." WITH "`sec` would require rewriting the body to make a security claim the evidence doesn't support."
- REPLACE "Documented practice: ben and marmarek label our items from the suffix (regex `\[(bug|sec|perf|feat):(low|mid|high)\]$`, tracker docs/title-suffix.md), and marmarek asked for fewer, lower-noise items from AI agents." WITH "Ben and marmarek use the suffix to label our items (tracker docs/title-suffix.md). Marmarek asked AI agents to submit fewer items."
- REPLACE "My inference for this issue: the narrower scope (one R4.3-only default), the existing one-option workaround and the absence of any user report support `low`; nothing a maintainer said asks for `mid`, and `P: default` came from the template." WITH "I infer `low` from the single R4.3 default, one-option workaround and lack of user reports. No maintainer requested `mid`."
- REPLACE "Labels are the maintainers' call, so this item doesn't touch them or argue with them." WITH "Maintainers decide the labels."
- REPLACE "Option 1: change only ` [feat:mid]` to ` [feat:low]` at the end of the title." WITH "Option 1: change the title suffix from `[feat:mid]` to `[feat:low]`."
- REPLACE "No comment, no label change, title words, template, body and disclosure unchanged." WITH "No comment or label change."

### Reader

1. This is a proposal to lower the priority of QubesOS/qubes-issues#11369 from `[feat:mid]` to `[feat:low]`. Of the four Xen defaults originally under consideration, only eager FPU switching on R4.3 remains an open question.

2. Maintainers who use title suffixes to assign labels may give the request more priority than the evidence warrants. No user reported a problem. The tests did show that one qube could distinguish certain activity in another qube from idle, without recovering register contents or secrets.

3. Change the title suffix to `[feat:low]`, preserving the issue body and existing labels. No comment or Xen configuration change.

4. The remaining proposal affects a subset of R4.3 systems, has a workaround and needs more performance data. The author considers the observed activity signal insufficient to classify the request as a security vulnerability. Editing the title avoids another notification from a comment.

5. Does the observed disclosure of another qube's activity itself constitute an isolation or confidentiality breach under the Qubes threat model? I'd also check whether sending the body alongside the title can overwrite an edit made between the hash check and the PATCH request.

6. I skimmed or would have skipped these sentences:

   > The `security` label predates the measurements.

   > Upstream treated the same signal as a performance and complexity question: XSA-267 kept lazy FPU on AMD and Atom on purpose, and Xen 4.22 and Linux v4.10 removed lazy FPU without an XSA or CVE.

   > Ben and marmarek use the suffix to label our items (tracker docs/title-suffix.md).

   > Marmarek asked AI agents to submit fewer items.

   > No maintainer requested `mid`.

   > Maintainers decide the labels.

7. There is no “Testing and verification” section in the rendered text. I'd open one to check the evidence behind the security classification, particularly what the passive observer learned and whether the affected hardware was tested with its default settings.
