# REV-1041-BEN: answer to ben-grande's review of QubesOS/qubes-core-admin#1041

Outcome: reply only, no revision of #1041. The fix ben favours (a running qube's tags wait for its next start, nothing written in `pre-set`) belongs in the Whonix and Kicksecure extensions, not in core-admin, and the Whonix to non-Whonix case waits for the Whonix developers he asked. So the reply proposes that design and asks whether to close the PR. Nothing was built or pushed, and there is no new proof folder. The tag of #1041 and #11418 changes from `[sec:low]` to `[bug:low]` after a cross-family kind judgement.

## What was queued (JUDGE-QUEUE/items/)

| Item | Kind | Target | What |
|---|---|---|---|
| REV-1041-BEN-comment | comment | QubesOS/qubes-core-admin#1041 | Top-level answer to review 6355605085: agrees it's mostly usability, proposes that the extensions defer their tag update, leaves Whonix to non-Whonix to the Whonix developers, asks whether to close the PR |
| REV-1041-BEN-reply | reply, in_reply_to 4933002020 | QubesOS/qubes-core-admin#1041 | In the `pre-set` thread: agreed, with the reason (another `pre-set` handler could refuse after the write), and the tag update would be deferred in the extensions |
| REV-1041-BEN-issue-11418 | issue-edit | QubesOS/qubes-issues#11418 | New title "Whonix and Kicksecure tags change before a new template takes effect [bug:low]" and a two-sentence body edit (the "compromised qube" sentence becomes the policy effect; the Tor/IP/code-execution line becomes a plain "isn't a security issue" with the reason), so the issue makes no security claim |
| REV-1041-BEN-retitle-1041 | retitle | QubesOS/qubes-core-admin#1041 | `[sec:low]` to `[bug:low]`, title only, only while the head is still 452403495fdd |

Posting order: the comment, then the inline reply (both or neither), then the retag pair (both or neither; the issue edit alone if #1041 was closed first). The retag doesn't depend on the texts. All four hold if anyone else posted on #1041 or #11418 after ben's review (2026-12-15T17:02:44Z): the lane saw the GitHub snapshot of 20:39:32Z, and the anonymous API was rate-limited at 21:39Z.

## Council record (aws: COUNCIL/REV-1041-BEN-reply, COUNCIL/REV-1041-BEN-kind; PLAN.md and KIND-JUDGEMENT.md in this lane dir)

| Item | Round | Kind | Result | Critics (actual models) |
|---|---|---|---|---|
| REV-1041-BEN-reply | 1 | plan | incomplete | GPT 6.3 Astra valid (3 blocking, chose A); Gemini 4 Neon empty after 479 s; Gemini 4 Carbon timed out at 900 s |
| REV-1041-BEN-reply | 2 | reply | clean | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (0 blocking; converging wording points applied) |
| REV-1041-BEN-reply | 3 | reply | clean | same three (0 blocking; two one-line points applied) |
| REV-1041-BEN-reply | 4 | reply | clean | same three, all "ready", no points to apply: the queued comment.md and reply-inline.md |
| REV-1041-BEN-kind | 1 | plan (kind judgement) | blocking | same three; all chose `[bug:low]`; blocking points were wording and scope of the judgement note |
| REV-1041-BEN-kind | 2 | prose | blocking | same three (two sentences of the issue edit; fixed) |
| REV-1041-BEN-kind | 3 | prose | clean | same three (precision points applied) |
| REV-1041-BEN-kind | 4 | prose | clean | same three, all "ready", no points: the queued issue body and both titles |

Every round has SUMMARY.md and RESPONSES.md (every point answered) on aws. The five queued files are byte-identical to the round-4 inputs (sha256 in each manifest's `planned_sha256`; check-identity.sh in this lane dir). No critic was Claude, so both final rounds are judged by two other families (OpenAI, Google).

## Why not a revision

- Handler order on main fb2b66d8: post events run base classes first, and extension handlers sit on `LocalVM`, so on `property-set:template` the extensions run before the AppVM and DispVM handlers that record `active_template`. Pre events run AppVM's handler first. So a refusing `pre-set` in the Whonix extension, which ben suggests, would leave #1041's `pre-set` write behind on a refused change. His inline point holds.
- No core-admin variant avoids a `pre-set` write: the property setter runs even before `pre-set`; a temporary attribute set in `pre-set` is still a write there (ben, #870 r4247641187); recovering the template in use from storage is what marmarek called messy (#870 r4243553793). marmarek's "ensure `active_template` is set before `template`" (#870 r4243553793) was about crash safety, and he accepted the `property-set` placement two comments later (r4247854531).
- The extensions already recompute tags on `property-reset:active_template` (ben's d37c4d1 and a889f19), which core-admin fires when the deferred change applies at shutdown or load, or when the template in use comes back (`del vm.active_template`, qubes/__init__.py `__delete__`). One early return on `property-set:template` while the qube isn't halted is enough. A scratch unit check with the real extension handlers on core-admin's `TC_90_AppVM` fixtures showed the tags staying during the run and following the new template at shutdown in all four running cases, with halted changes still immediate (evidence/scratch/; unit level, not live).

## Kind and priority

`[bug:low]`, judged in COUNCIL/REV-1041-BEN-kind round 1 by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, all three `[bug:low]`; reasons in KIND-JUDGEMENT.md. In short: only the administrator triggers the change, the qube gets the same policy decisions at its next start, and no further loss of isolation was shown, which is ben's "mostly usability". No maintainer label is undercut: the PR has no labels, and #11418's `P: default` came from the Bug report template at filing; there is no security label. Relabelling to `P: minor` is the maintainers' call. The #1041 body keeps its "Security grounds:" paragraph, because ben quoted it (D3.8); the comment states the revised assessment.

## For the orchestrator

- If ben agrees, the extension change is non-security work a maintainer asked for, in qubes-core-admin-addon-whonix and qubes-core-admin-addon-kicksecure. Whether to send it under the 14 Dec stop on non-security submissions is your and the user's call; the reply promises no PRs ("leave the fix to the extensions"). Prototype diffs and the scratch check are in evidence/scratch/. Before any submission, the GPT critic asks for tests in the existing fixtures that assert the tags during the run and after shutdown, for disposables, a change back, halted changes and load, failing on stock code first. Any new PR body would carry no security claim and put testing in the bold spoiler.
- If #1041 stays open and gets a revision later, its title comes from the new commit subject and its body is regenerated then.
- Tracker, not upstream (TRACKER-NOTE.md): a Whonix-Workstation qube moved to a Kicksecure template keeps `anon-vm` (unit level), and qubes based on a disposable template whose own template changes keep their tags until qubesd restarts (code reading, unverified).
- No proof folder: the texts link nothing new and claim nothing beyond the code and the existing proof.

## Style checks (style_check.py with spaCy, venv of STYLE-PROSE-LINGUISTICS)

| File | Kind | Result | WARN answered |
|---|---|---|---|
| planned/comment.md | reply | 0 failures, 0 warnings | - |
| planned/reply-inline.md | reply | 0 failures, 0 warnings | - |
| planned/issue-11418-body.md with the new title | issue | 0 failures, 1 warning | S6 long_sentence on the `Models used:` line: the one-line trailer is the required disclosure form from the original filing and stays |
| #1041 body (unchanged) with the new title | pr-body | 0 failures, 2 warnings | testing-visible and S6 on `Models used:`: the body isn't edited because ben quoted it; the same two WARNs appear with the old title |

Otherwise only INFO lines (S3 passives, word counts against the repository's medians, title 68 characters before the tag).

## Model record (from /srv/lanes/REV-1041-BEN/out.jsonl at the end: 106 assistant messages on anthropic/claude-opus-5-5, 1 failed request(s) on anthropic/claude-opus-5-5; no refusal fallback answered)

| Step | Model |
|---|---|
| State check, code reading, maintainer-view analysis, design decision | Claude Opus 5.5 |
| Scratch unit check (harness, prototype diffs, runs) | Claude Opus 5.5 |
| Kind and priority judgement | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (COUNCIL/REV-1041-BEN-kind round 1); proposal by Claude Opus 5.5 |
| Texts (comment, inline reply, issue edit, titles) | Claude Opus 5.5 (writer gate: Fable 5.2 unavailable at the lane start) |
| Critique of plan and texts | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (valid rounds listed in the council table) |

The texts' disclosure reads "reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon". The issue body's existing `Models used:` line already lists Claude Opus 5.5 for text and the same three plus Opus for review, which covers this edit.

## Files (aws: R/REV-1041-BEN/)

PLAN.md, KIND-JUDGEMENT.md, CONTEXT.md (council context), NOTES.md (lane note: skills, guides, owner note, state check), TRACKER-NOTE.md, planned/ (the posted texts and titles), issue-11418-body.old.md and issue-11418-body.diff, hashes.json, evidence/scratch/, queue-draft/ (copies of the queued manifests).
