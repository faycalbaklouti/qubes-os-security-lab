# Facts for the prose step: QubesOS/qubes-core-admin#1010 (withdrawal)

Written by Claude Fable 5.2 on 14 Dec 2026 from PR-1010/DECISION.md, PR-1010/PLAN.md, the live PR
(PR-1010/gh-recheck-1945/, read at 19:46 UTC) and the published proof page. Two texts are to be written: a
closing comment (qubes-description-quality D5.1) and the PR description, written again (D2, D2.9). Each gets its
own council round and its own `style-check` run (`--kind comment`, and `--kind pr-body` with the title).

The title stays: `ext/admin: skip protected tags in tag-created-vm-with [bug:low]`.

## Text 1: the closing comment

Placement: V = visible in the comment, X = leave out.

| # | Fact | Place |
|---|---|---|
| 1 | Decision: "I'm closing this." | V, first, a main clause, no frame and no thanks |
| 2 | The filter checks who creates the new qube, not who set the feature. So for a creator other than dom0 it also skips protected tags that dom0 puts into that creator's feature. | V, right after the decision |
| 3 | I found this by reading the code, and I know of no user report. | V |
| 4 | "I reproduced the tag inheritance, but I didn't demonstrate any additional access." | V |
| 5 | The inventory of who can write the feature, the two untested configurations, QubesOS/qubes-issues#11358 and its fixes, the interaction with qubes-core-admin#1032, option D, the council. | X |
| 6 | Maintainer statements (qubes-devel, qubes-vmm-xen#230). | X: no quoting maintainers back at them |

The comment has no offer and no condition (D0 T4, T5): no "let me know", no "can reopen". It ends with the
disclosure for a comment, `Written with AI assistance (<steps and models>).` Steps and models this lane can
vouch for: withdrawal decided by Claude Fable 5.2; reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and
Claude Opus 5.5; text by the model of the prose step.

## Text 2: the PR description, written again

Order of D2.1. Placement: V = visible, F = fold, X = dropped from the old text.

| # | Fact | Place |
|---|---|---|
| 1 | Symptom: a new qube can inherit protected tags from its creator's feature. The Admin API refuses those tags for every caller but dom0. | V, first. Sentence 1 names no file, function or feature name. |
| 2 | Scope: "I kept `bug:low` because I didn't demonstrate any additional access." | V |
| 3 | Cause and change: when a qube creates another qube, qubesd copies the tags listed in the creator's `tag-created-vm-with` feature without that check. The commit skips protected tags in the copy, with a warning in the new qube's log, unless dom0 is the creator. | V |
| 4 | Limit: the filter checks the creator, not who set the feature. So for a creator other than dom0 it also skips protected tags that dom0 sets. | V, one sentence |
| 5 | Verification: on Qubes OS 4.3.2 with the dom0 package built as an RPM from the merge base and from the PR head. dom0 had set one ordinary and four protected tags in a management qube's feature. The qube it created got all five before and only the ordinary one after, with one warning per skipped tag. A qube created by dom0 still got one ordinary and one protected tag from dom0's feature in both runs. | V, one paragraph, with the one proof link |
| 6 | Proof link: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/README.md | V |
| 7 | The short console excerpt of the old body (the feature value, the tags before, the tags after, one warning line), with role names. | V, one code block |
| 8 | The two run traces of the old body, with their raw-log links, with role names. | F, two folds |
| 9 | The unit test's result before and after the change. | X: the proof page does not show it. Name it only if the prose step adds a transcript. |
| 10 | Host class, Xen version, head SHA in the prose, lint, coverage and mypy notes. | X (D2.5) |

Dropped from the old text because they are wrong or unsupported:

- Paragraph 1, "A qube allowed to set its own `tag-created-vm-with` feature could still get them onto every
  qube it created", and paragraph 2, "the creator must already be allowed to create qubes and set that feature
  on itself". The creator needn't have written the feature: the copy reads whatever the feature holds.
- "(I closed #11317 as not planned)": a bare number links to the wrong repository. The issue appears only in
  the trailer.
- "This is a consistency fix, not a cross-qube attack": a label, replaced by fact 2.
- "It merges cleanly with every open PR that still applies to main": nothing supports it.
- The release4.3 paragraph. It is out of date: release4.3 (d092db8b) has the same four protected prefixes
  today, and the commit cherry-picks onto it without conflict (PR-1010/context/sources-read-2026-12-14.txt, last
  section). A withdrawn PR needs no backport note, so nothing replaces it.

Names: in the visible text, the excerpt and the folds every lab name becomes a role name, and the description
says so in one clause. That covers the qube names (`e2e-l1-mgmt`, `e2e-l1-child`, `e2e-l1-child2`), the policy file
(`30-e2e-l1.policy`) and the test tags that carry the lab prefix (`e2e-l1-normal`, `guivm-e2e-l1-fake`,
`audiovm-e2e-l1-fake`, `relayvm-e2e-l1-fake`). Package versions, file hashes and the committed proof URLs stay
as captured; the two package release strings contain a build tag, and if `style-check` flags them the judge
writes that they are kept so the trace matches the linked raw logs.

Trailer lines, last, in this order:

```
Related to QubesOS/qubes-issues#11317
Models used: <the models of the lanes that made and verified the PR, from their records>, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by <the model of the prose step>.
Written with AI assistance.
```

This lane has no record of the model that wrote the PR's commit of 10 Dec (it names a tool) or of the lane that
ran the test of 12 Dec. The judge takes both from those lanes' records before the line is written.

## Limits both texts must respect

- "Additional access" was not demonstrated. Do not write that there is none, and do not write that none was
  found. PLAN.md describes a case in which a tag gives an interface qube grants over qubes it doesn't display;
  the same writer can also get there through the `set-created-guivm` feature.
- The two configurations in which the writer and the creator can differ were not tested. They stay out of both
  texts.
- Nothing about #1032 or #11358 in either text. One actionable problem per item.

## For the judge

1. Re-read #1010 (head, state, reviews, comments, the description's edit history) and QubesOS/qubes-issues#11317.
   A comment or review by a person since 14 Dec 19:46 UTC, a head other than
   a25d39c9fa886a070e5593074d79a9a38c4cb2cf, a changed title or state, a description other than the one in
   PR-1010/gh-recheck-1945/, or a changed state, label or comment on #11317 (snapshot in the sources file) stops
   the judge until it is read. No fixed wait applies.
2. Edit the description in place (no notification).
3. Close the PR with the comment in one action, so maintainers get one notification.
4. If the description's council or check stalls, close with the comment anyway. In that case only remove the
   statements listed above and rename the lab names in place, and leave the full rewrite for later.
5. Post nothing on #11317, push nothing, and leave the PR's commit as it is.

## References

- PR: https://github.com/QubesOS/qubes-core-admin/pull/1010.
- Issue: https://github.com/QubesOS/qubes-issues/issues/11317 (closed as not planned on 4 Dec, label `security`).
- Proof page of the test of 12 Dec: fact 6 above. It says "Tested 2026-12-12 09:27 UTC" and that dom0 set the
  management qube's feature.
- The live description and its diff: PR-1010/context/pr-1010-current-body.md, PR-1010/context/current-pr-1010.diff.
