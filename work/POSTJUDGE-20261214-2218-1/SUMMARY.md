# POSTJUDGE-20261214-2218-1: summary

One item judged. Its verdict file is `JUDGE-QUEUE/verdicts/EXP-U51-01-FABLE.json`. No `mail` item was in the list.

| Item | Decision | Reason | Style check |
|---|---|---|---|
| EXP-U51-01-FABLE (new PR on QubesOS/qubes-mgmt-salt-dom0-virtual-machines plus a qubes-issues ticket, `[sec:low]`) | hold | The patch, proof, council, security grounds, priority and texts all pass. The item can't be executed, though: one item carries three submissions (ticket, PR, later ticket edit). It has no `title`, `branch`, `head_commit`, `tree_hash` or `template` keys, and `planned` lists files that aren't posted. The texts still hold `<PROOF_DIR>`, `<ISSUE>` and `<PR_URL>`. The planned commit message adds a `Fixes` line that the bundle head lacks. Lane EXP-U51-01-FABLE should split the item: a `new-issue` item with the proof permalink filled in and no `PR:` line, then a `new-pr` item with a re-made commit on the same tree and a new bundle, then an `issue-edit`. That is placeholder filling only. | pr-body: 0 FAIL, 1 WARN. Ticket: 0 FAIL, 1 WARN. Commit message (final and bundle): 0 FAIL, 0 WARN. Shape on the bundle head: 0 FAIL, 0 WARN. |

WARN answers: both S6 warnings sit on the required `Models used:` line. It names every step and model, so it stays one sentence.

Facts the next judge can reuse:

- Bundle head `465165c9589df016da80a7f3f93c2eecba9d326f` has tree `af8ca7f581a7fdd41994033969cd7b267706592d`, the tree of the shape round. Its parent `e0836d54` is upstream main HEAD at 22:2x UTC. Author and committer are the noreply identity, with no trailer. The fork branch `gui-global-permissions` doesn't exist.
- The proof is published at tracker commit `001b2a063060b81f96a6f313f1fb178d2a936c50`. Its folder holds the run logs the texts link.
- sha256 values: `pr-body.md` 50713e01..., `issue-body.md` 93ad4872..., `commit-msg-final.txt` c8862de1.... Each equals the round-6 input.
- Duplicates: none found in submissions.md, the queue dirs, the snapshot (21:26Z) or anonymous searches.
- Model families: the finding (EXP-U51) is all Claude Opus 5.5. The verification (EXP-U51-ver) is all Gemini 4 Neon. The writer lane is Claude Fable 5.2, then Claude Opus 5.5, with no Gemini message. Counts come from `/srv/lanes/<lane>/out.jsonl` on aws2.

Style-check outputs are in `style-check/` in this folder.

## Model record of this judge lane

| Step | Model |
|---|---|
| All checks, the verdict, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; no fallback answered in this session) |

No council round was re-run. No subagent was started. Nothing was posted, pushed or mailed.
