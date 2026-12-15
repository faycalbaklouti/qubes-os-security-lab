# TIGHTEN-POSTS-20261214: tightened in-place edits of our posts from the last 24 hours

I drafted 29 in-place edits: 28 live posts plus the planned body of the pending REYNIR-20-rebase item. The visible text now meets the qubes-description-quality budgets, and every fold is byte-identical except two lab host-name redactions. Nothing was posted, edited or pushed; the judge applies the edits from `JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r01..r29-*.json`.

## What was checked

| | Count |
|---|---|
| Posts by faycalbaklouti from 2026-12-13T11:00Z to 2026-12-14T11:35Z (PR bodies, issue bodies, comments, one review and its inline comment; the three PR bodies replaced in the window included) | 40 |
| Excluded: by the brief (qubes-issues#11352 c7695607994), or quoted or answered by a human (qubes-issues#11414, #11352 c7688371138 and c7687829732, #11050 c7675106112) | 5 |
| Assessed against D6 | 35 |
| Pass as they are | 5 |
| Fail, all on row 1 (over the word budget) | 30 |
| Edits queued (28 live posts + the planned #20 rebase body) | 29 |
| Not queued: #20's live body (the rebase replaces it tomorrow) and #20 c7674977406 (its question was answered on #19) | 2 |

Sources: the public events API (page 1 already reaches back to 13 Dec 04:13Z), search (`author:` and `commenter:`), cross-checked against the tracker's `ops/completion-2026-12-12/ACTIONS.md`; the three agree. Repositories owned by boykopovar, dfmbrollins and flightlessmango were left out.

## Top five edits

Ranked by words over the limit times maintainer attention (see TABLE.md):

| Rank | Post | Visible words |
|---|---|---|
| 1 | [QubesOS/qubes-issues#11369 c7690500383](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383), the Xen mitigation measurements | 1097 -> 80 |
| 2 | [mirage/qubes-mirage-firewall#244 c7676366459](https://github.com/mirage/qubes-mirage-firewall/pull/244#issuecomment-7676366459), the test result palainp asked for | 723 -> 80 |
| 3 | [QubesOS/qubes-core-admin#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029), netvm change of an HVM with an emulated card | 853 -> 249 |
| 4 | [QubesOS/qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50), management DispVM from a restored backup | 826 -> 243 |
| 5 | [QubesOS/qubes-core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254), the keyring revision marmarek reviewed | 675 -> 241 |

## How the drafts were made and checked

Each draft starts from the post's fact list. Facts stay visible only for symptom, cause, why this fix, result, a merge-relevant limit, or a required reference; the rest are already in the post's folds or the linked record. Scripts checked every draft: visible words with the D6 script, every original fold present byte for byte (0 problems), no lab or lane names in the visible text, and every number in the new visible text found in the post's folds or on the page it links (row 9a). The last check caught three posts whose numbers weren't on the linked page. #1036 now uses the record's 191 s, 29.6 s and 234-248 s. #10754 drops "since July". #243 and #244 now link the folder README, which states the bare-metal 4.3.2 environment. #85 gained the #84 record link for its live numbers. Two replies had stale promises ("I'll close #242", "I'll close #13"); both PRs were closed a minute later, so those sentences are gone. Security items keep a "Security grounds:" paragraph in their first lines (D4.1). The grounds of #11412, which the user asked about on 14 Dec, still come right after one summary sentence. All threads were re-read at about 11:45Z: none has a new comment since the snapshot.

Lab identifiers removed (the only fold changes): `aws-kvm-host` in qubes-gui-daemon#201 folds 1, 3 and 4 and in qubes-desktop-linux-xfce4#39 fold 1, replaced by `<lab host>`. No IP address or cloud instance ID of ours was found. The other addresses in folds are Tor exits, DNS root servers, example.com, Qubes-internal or documentation ranges.

## Open points for the judge or the orchestrator

1. **Row 13** fails for 7 PRs (TABLE.md, last section). Their repositories' last five merged PRs are maintainers' own small changes. The longest is 25 words in qubes-dist-upgrade, 38 in qubes-mirage-ssh-agent, 72 in mirage-qubes, 104 in qubes-gui-daemon, 133 in whonix-firewall, 155 in qubes-desktop-linux-xfce4 and 169 in qubes-manager. Meeting it would mean dropping the verification paragraph D2.1 requires, or the GUI screenshots. I kept D2 and recorded the "no", so the judge decides per item. #254 and #263 were cut to exactly their repositories' maximum (197 and 157 words without the grounds paragraph).
2. **Row 9 inside folds** stays "no" wherever verbatim traces carry lab qube names (`e2e-*`, `a20-*`), KSM or nested-lab notes, or lane-tagged release strings (`4.3.53-3.u27v` in #1036). The brief keeps folds byte-identical, and the skill says traces can't be renamed afterwards. Future runs avoid it by naming test qubes by role (qubes-code-quality C4.4).
3. **qubes-issues#11413** keeps its 4 folds, while D3.4 allows one in an issue. Moving folds 2-4 behind the record link needs an exception to the byte-identical rule.
4. **reynir/qubes-mirage-ssh-agent#20**: REYNIR-20-rebase (open, not before 2026-12-15T08:33Z) replaces the body. Its planned `pr-body.md` fails D6: 338 words, a heading, a 6-row table and a lab qube name in view. Rank 21 is a 182-word replacement with the same two folds, to use with that item.
5. **#19 c7695928876** was posted at 10:44Z today; its item says to apply it only if reynir hasn't replied since.
6. Out of this window, but in the same state: bodies created earlier that the security-grounds pass edited on 14 Dec. These are qubes-issues #11408, #11351, #11325, #11321, #11319 and #11318, qubes-core-admin #1000 and #999, qubes-gui-daemon#193, qubes-core-agent-linux#704, qubes-anaconda-addon#30 and Gizooyx/qubes-os-helper#2. They are worth a follow-up pass.
7. This lane can't start subagents, so the drafts didn't go through the separate prose model. The judge's independent review (rule 6b) is the second pair of eyes.

No duplicate work: these are edits of our own posts. The only pending queue item on the same targets is REYNIR-20-rebase (point 4); the CT-20261214 and SEC-GROUNDS passes touched other posts or other parts.

## Files

| Path (lane dir) | What |
|---|---|
| `TABLE.md` | One row per post: words before and after, problems, action; the posts left as they are; fold changes; remaining D6 "no" answers |
| `edits/<owner>__<repo>__<number>[__comment-<id>].md` | The complete new bodies, ready to PATCH (29); `edits/not-queued/` has the 2 drafts not queued |
| `originals/` | Each body as read at the snapshot, plus `index.json` with its sha256 and `updated_at`, so the judge can spot later edits |
| `judge-items/` | Copies of the 29 queue manifests |
| `raw/` | The collected posts, per-post rows, the repository comparison and the check output |
