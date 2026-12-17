# POSTJUDGE-20261217-1426-1

Judge: anthropic/claude-opus-5-5 (my transcript: 29 of 29 assistant messages, no fallback). Final live read 2026-12-17T14:34Z.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| KERNEL-GNTTAB-DEFERRED-20261217-pr (new-pr, QubesOS/qubes-linux-kernel, "Fix race in Xen deferred grant accounting [bug:mid]") | post | The race is real in mainline and the one-line fix is correct. It was built as shipped and tested end to end on bare-metal Qubes OS 4.3.2. The council ends clean on a cross-family shape review of the exact tree, and every claim is on the published proof page. The 14 Dec non-security stop is outweighed for this item (see below). | pr-body: 0 failures, 2 warnings; commit-msg: 0/0; shape: 0/0 on tree 0e92e566 |

Verdict: `JUDGE-QUEUE/verdicts/KERNEL-GNTTAB-DEFERRED-20261217-pr.json`. It approves body sha256 d12d9363f631ec7059915a28c4f6afd156ef76ddffa53841f5fd76e6397123df, head 27cbddaa3367bb87f1c9aa1d57fa8139867243e0 and tree 0e92e566aeca01124adc18e71870204ef4c67a1f.

The sibling item KERNEL-GNTTAB-DEFERRED-20261217-xen-devel-report is a mail. It belongs to the mail judge and already has a verdict there, so I wrote none.

## Rule tension

The lane boilerplate stops non-security submissions (14 Dec). I let this PR through for three reasons:

- The user asked on 17 Dec to "try fixing" this crash, which users reported on the forum (topic 42310) and in the Qubes room. The lane brief turns that into an explicit request for this PR.
- The newer user rule in AGENTS.md (15 Dec, "One open per repo") paces non-security PRs instead of stopping them. We have no open PR in this repository.
- C0.2 and marmarek's steer (msg06016) put user-reported problems first.

The mail judge decided the same tension the same way for the xen-devel report. I found the user's words only as quoted in the lane brief, not in any record on the lab host.

## Style-check warnings

- T6 (line 5, "The patch description explains how the crash dumps match this race."): it tells the maintainer where the dump analysis is. The council reader asked about exactly that.
- S6 (the disclosure sentence): the rule requires it to be one sentence.

## What I checked myself

- Race and fix: I compared with mainline `drivers/xen/grant-table.c`. The increment at line 582 comes after `spin_unlock_irqrestore()`. The handler does `list_del()` and decrements at lines 522-525, then runs `WARN_ON(deferred_count)` on an empty list at lines 545-546. With the increment moved under `gnttab_list_lock`, every entry the handler can take is already counted.
- Bundle: I applied it to a fresh clone of upstream main. It has one commit by the noreply author, no Co-authored-by, and is unsigned (the executor signs). It adds the patch file and a Patch41 line, nothing else.
- Duplicates: none. qubes-issues#10845 is a different crash (kfree / netfront). #7410 is a 2022 talk about the counter's design.
- Possibly related, unconfirmed: qubes-issues#10035 ("domains shutting down seemingly randomly"), which ben-grande linked in forum post #2. It shows no grant-table trace, so the PR rightly makes no claim about it. A follow-up comment there could make sense once the PR is open, if its reporter's logs show this warning.

## Steps and models

| Step | Model | Source |
|---|---|---|
| Finding, reproduction, patch, commit, proof README | claude-opus-5-5 | writer lane transcript on aws2: 861 of 861 assistant messages |
| PR text | claude-opus-5-5 via prose_writer.py | /srv/prose-writer/KERNEL-GNTTAB-DEFERRED-20261217-PR/MODEL.txt |
| Plan, patch and shape reviews; cut pass and reader test | openai/gpt-6.3-astra | COUNCIL records ("actual: gpt-6.3-astra") |
| This judgement | claude-opus-5-5 | this session's transcript |

The writer lane ran on aws2, so the lanes4 gap doesn't apply to it.
