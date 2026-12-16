# SUMMARY: RESUBMIT-V3-vmm-xen-2 (16 Dec 2026)

Lane model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5). The writer gate ran this Fable lane on Opus 5.5 because Fable was unavailable at start (family.note). Transcript: /srv/lanes/RESUBMIT-V3-vmm-xen-2/out.jsonl on aws2.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-vmm-xen#226](https://github.com/QubesOS/qubes-vmm-xen/pull/226) | rewrite, smaller (pr-revision) | 1 (the repository has no unit tests, so no test commit) | 1 file changed, 15 insertions(+), 12 deletions(-) -> 1 file changed, 7 insertions(+), 4 deletions(-) | the 15 Dec builds and boots of tree 4e0ce031, reused (shipped 4.19.6-7 before, release4.3 4.19.6-8 rebuilt as reverted, 4.19.6-8 plus this commit after, qvm-start and qube lifecycle as normal use) in a Qubes OS 4.3.2 dom0 in a VM | proof-for-publish/QubesOS__qubes-vmm-xen__226/ | JUDGE-QUEUE/items/RESUBMIT-V3-vmm-xen-2-PR-226.json |

## What changed and why

The PR's fix is right: patch 1011 returned from do_domctl() on three createdomain errors and so leaked domctl_lock. The revision keeps only `ret = <error>;` plus `break` on those exits and the inner hunk count. It drops the PR's two restyled lines of Marek's and the rewritten diffstat. The commit message was written again and corrected twice in council: an explicit-ID or exhausted refusal uses up no domid, and release4.2 has the same code (EOL), so the message says only "main isn't affected". New commit 61a1cd4a on release4.3 b65c59e, tree 4e0ce031, the tree built and booted on 15 Dec. Title [bug:mid] -> [bug:low] (priority judge, shared with QubesOS/qubes-issues#11354).

## Council

| round | kind | critic | result |
|---|---|---|---|
| PR-226 round 1 | plan | GPT 6.3 Astra | blocking, 5 points answered (C rejected with reasons; pass criteria, folds and a wrong commit-message claim fixed) |
| PR-226 round 2 | patch | Gemini 4 Neon (GPT 6.3 Astra returned empty) | clean, 3 non-blocking points applied to the commit message |
| PR-226 round 3 | shape | GPT 6.3 Astra | ship, tree 4e0ce03140b6cd7158336905a6c688f6b7093753 (TREE.txt) |
| PR-226-body round 1 | prose (cut and reader), body and title | GPT 6.3 Astra | clean; cut text taken, one double space collapsed (RESPONSES.md) |

## Model record

| step | model |
|---|---|
| finding | unknown (attribution.json after DEEP-ATTRIB) |
| verification | Claude Opus 5.5 (L8 and TR2a, 12 Dec, first version); Claude Opus 5.5 (RESUBMIT-CODE-vmm-xen-w2, 15 Dec, runs on tree 4e0ce031, reused) |
| code | Claude Opus 5.5 (this lane: patch 1011 edit and commit message written again; no w2 code taken over) |
| review | Gemini 4 Carbon and Claude Opus 5.5 (first version); GPT 6.3 Astra (plan, shape, prose rounds); Gemini 4 Neon (patch round) |
| text | Claude Opus 5.5 (prose_writer.py and lane edits), cuts by GPT 6.3 Astra, disclosure sentence by Claude Opus 5.5 |
| kind judgement | Claude Opus 5.5 (priority judge PRIORITY-qubes-issues-11354: [bug:low]) |

No refusal fallback answered any step of this lane. In round 2 GPT 6.3 Astra failed (empty answer) and Gemini 4 Neon was the one valid critic.

## Warnings answered

- Commit message: 0 failures, 0 warnings (an S6 warning on the first version was fixed by splitting the sentence).
- PR body and title: 0 failures, 0 warnings; 103 visible words (repository p90 46). The rest is the cause and the main note a reviewer of a patch-file edit needs. Five earlier warnings (S6, T1, two T6, S6 on the disclosure) were fixed before the prose round.
- Branch shape (--kind shape --base b65c59e): 0 failures, 0 warnings.
- Proof README (--kind issue): 0 failures, 0 warnings after the disclosure line was changed to the one-sentence form.

## Deviations and notes for the judge

- Not built or booted: the merge with today's release4.3 (60777e8, 4.19.6-9). It adds only the XSA-552 patches, which don't touch domctl.c, and git merge-tree is clean. No lab was free for a hypervisor swap: aws3 and aws4 timed out on ssh, e2e1 said CAPACITY WAIT, and every shared dom0 was under LOCK at 07:58Z. The body and the proof page say so.
- The w2 lane's transcript can't be read (aws4 unreachable), so this lane wrote the commit again. Its tree matches the tested tree and its 1011 file is byte-identical to the proof's build/ copy (cmp).
- Proof README: added the 4.19.6-9 note, replaced the bare disclosure with the one-sentence form, removed its model line (the pipeline writes the table). check-ignore matched no file (only the `!proofs/**/*.log` allow rule).
- No duplicate: docs/submissions.md lists #226 once; JUDGE-QUEUE had no item for it.
- No VM, qube or lab was started by this lane.


## Proof README rewrite (16 Dec, after the authorship hold)
- proof-for-publish/QubesOS__qubes-vmm-xen__226/README.md written again in this session by Claude Opus 5.5 (transcript /srv/lanes/RESUBMIT-V3-vmm-xen-2/out.jsonl on aws2), from PR-226/FACTS.md, the traces, scripts and build records; no prose of the old README kept. The old README is kept at PR-226/proof-README.prev.md, outside the proof folder.
- Every line in its two trace excerpts matches the trace files byte for byte (checked by script); every cited path exists; git check-ignore reports no ignored file.
- Corrections against the old page: the probe's locked call is a plain createdomain (the getdomaininfo call is only the lock-free contrast); the after7 exhaust run, like after8, shared a boot with its explicit test (32,750th creation). Claims the folder can't show (source RPM signing key, 80 patches byte-identical, system qubes shut down) were dropped; the tested-tree statement now rests on the patch 1011 file in build/ being byte-identical to the branch's (cmp), since the merge8 commit e7c411ff isn't fetchable.
- style-check --kind issue: 0 FAIL, 6 WARN, all W11 identifier density on lines that name trace and script files, which a proof page has to name.
- Queue item: proof_author_lane set to RESUBMIT-V3-vmm-xen-2 and one sentence added to notes. Code, bundle, tree 4e0ce031 and body (sha256 checked) unchanged.
