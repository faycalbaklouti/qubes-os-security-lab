# PREJUDGE-20261216-0932-2: verdicts on five rework items

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, direct Anthropic; every assistant message of this session, no
fallback). I wrote none of these patches or texts. skills loaded: qubes-code-quality qubes-description-quality
qubes-submission-council clear-human-communication (09:35Z, see NOTES.md).

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-linux-utils-2-PR-157 (pr-keep) | post | Head 3f04e1ca and tree cd173011 stay; the body is the prose round's cut text plus one recorded restored fact; all checks pass. | body 0 FAIL 0 WARN; commit 0 FAIL 2 WARN (prefix, W12: the signed commit isn't changed by a pr-keep; answered in shape r2 RESPONSES); shape 0/0 |
| RESUBMIT-V3-linux-utils-PR-156 (pr-revision) | hold | The disclosure sentence says the AI "ran every test on bare-metal Qubes OS", but the Testing fold says the Arch check ran in a container, and the CI commands ran on the lane host. Fix: lane RESUBMIT-V3-linux-utils cuts "on bare-metal Qubes OS" in one cut-only prose round. | body 0 FAIL 1 WARN (T1 "During file copies,", accepted in prose r2); commits 0/0 x3; shape 0 FAIL 1 WARN (size 134, mostly the deleted CRC table, net -64) |
| RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101 (pr-revision) | hold | Its own order condition is still unmet: qubes-issues#11389 still says #101 gives `!` for an empty field, and no new issue edit is queued (lane RESUBMIT-V3-ISSUES-qi-11). The disclosure also says the RPMs were built in dom0, but they were built in a fedora:41 container (cut "built and"; lane RESUBMIT-V3-mgmt-salt-dom0-virtual-machines). | body 0 FAIL 1 WARN (S6 on the one-sentence disclosure); commit 0/0; shape 0/0 |
| RESUBMIT-V3-unman-shaker-2-PR-38 (pr-revision) | post | Removal-only revision to tree 3ba53389 (shape ship); body and title are the prose round's cut text; all checks pass. | body 0 FAIL 1 WARN (lead names `/bin/sh`: kept, since it decides which clients break); commit 0/0; shape 0/0 |
| RESUBMIT-V3-vmm-xen-2-PR-226 (pr-revision) | post | ret plus break on patch 1011's three exits (+7 -4), tree 4e0ce031 built and booted; [bug:low] matches PRIORITY-qubes-issues-11354; the untested 4.19.6-9 merge is stated. | body 0/0; commit 0/0; shape 0/0 |

## Checks done on every item

- Live state: `git ls-remote` of every refs/pull/N/head (all equal to the items' `pr_head_seen`), the GitHub snapshot
  (taken 09:29:32Z), the public PR pages, and a final anonymous API read at about 10:02Z (see `live.json`; all five PRs open). No person other than us
  has commented on or reviewed any of the five PRs. On #156, marmarek only added the "Low priority" label (9 Dec),
  and Codecov's bot comment doesn't count.
- Bundles: each bundle was fetched into a fresh upstream clone. Head, `HEAD^{tree}` and bundle sha256 match the
  item; author and committer are the noreply identity; no Co-authored-by or Signed-off-by.
- Council: all rounds listed in the items exist with SUMMARY.md and RESPONSES.md. The last code round is a shape round
  with `ship` on the shipped tree, by another family than the author (Opus), and the last prose round is clean.
  Bodies were compared with the last cut text after normalising the proof URL. The differences are a restored fold
  summary (#157), and one collapsed double space in #101 and #226 that renders the same. All are recorded in
  RESPONSES.md. No ORCHESTRATOR-DECISIONS.md exists in any of the five lane dirs.
- Authorship: on aws2, every assistant message in the five lanes' transcripts (out.jsonl and attempt-*/out.jsonl) is
  claude-opus-5-5. The prose_writer records say claude-opus-5-5, or claude-fable-5-1 for the #156 draft. lanes4 doesn't
  resolve from aws2, and no submitted file depends on a lanes4-only lane: the w2 lanes' contribution is bare-metal or
  nested-lab traces, which the proof pages name as such.
- Proof pages: every permalink exists on tracker main, and its "Models used for each step" table matches the item's
  `models` record and the transcripts. The numbers in each body appear on its page.
- Shape check ran without `--last-review` because no review by another person exists on any of the five PRs.

## Models used in this lane

| Step | Model |
|---|---|
| all checks, style-check runs, verdicts, this summary | Claude Opus 5.5 (this session, no fallback) |
| council.py | not run (no round was missing) |

Style-check outputs and commit messages: `style/PR-<n>/`.
