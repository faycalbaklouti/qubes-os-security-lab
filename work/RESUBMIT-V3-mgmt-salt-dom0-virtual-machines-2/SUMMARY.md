# RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2: summary

One PR was listed: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (`[sec:low]`). The code, the commit and the title stay as they are, and a new body is ready. Round 3 of the prose council blocked because council.py pasted a Gemini critic's described edits into the text. The orchestrator granted round 4, which came back clean, so the item is **queued** as `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102.json` (`pr-keep`). Nothing was pushed, posted or mailed, and no VM or qube was started.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#102](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/102) | keep (`pr-keep`): code by Claude Fable 5.2, shape round 2 `ship` on tree `af8ca7f5` | 1 commit `0fa1b879`, unchanged and signed. The repository has no unit tests, so there is no test commit to split | 1 file, +15 -15 before and after (same commit, same tree) | no unit tests or lint in CI (build only); style-check commit-msg 0/0 and shape 0/0; end-to-end proof of 14 Dec binds this head by file hash, so not re-run | [tracker 9bd0b3a8](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9bd0b3a83206efc010a06de472701941d034ebd0/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md), unchanged | queued: `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102.json` (`pr-keep`, body sha256 `dbc0c5c4...`) |

## What the orchestrator needs to decide

1. Done: round 4 ran after `GRANT-ROUND-4` and was clean (`round-4/RESPONSES.md`).
2. The commit message's upgrade sentence ("... with its pillar enabled") has a corner case the reader found: a user who removed the permission by disabling the pillar top would get `rwx` back by following it. My recommendation is to keep the commit unchanged (HOLD.md has the reasons). The PR text no longer carries the sentence.
3. Follow-up outside this lane: council.py's `apply_edits()` applies REPLACE edits from Gemini critics, who are told to describe edits in words. Any prose round whose cut pass falls to Gemini can block this way.

## What was done, step by step

- Read the PR (anonymous API, 03:52Z): open, 0 comments, 0 reviews. Its head is `0fa1b879` (tree `af8ca7f5`) on base `main` `e0836d54`, which is still upstream `main`. The live body was 61,782 characters, with the testing narration visible and the older `Models used:` line.
- Duplicates: none. docs/submissions.md lists only #102 and its issue #11416. Nothing else for #102 is in the queue's items, claimed, done or held dirs. No other open PR in the repository touches stale global entries. No earlier rework of #102 exists.
- Code provenance (DECISION.md): both edit calls on `qvm/template-gui.jinja` are `claude-fable-5-2` messages in lane EXP-U51-01-FABLE (14 Dec 18:03:50Z and 19:05:17Z), so the code may be reused. The owner note, the alternatives and the duplication counts are in DECISION.md. Counts in source, `main` / head: pillar lookup 2 / 1, entry text 2 / 1.
- Proof binding: `qvm/template-gui.jinja` on the PR head (sha256 64bebbc2...) is the file installed in `run-fix-4.4.0.log`. `main`'s file (8043389f...) is the one in the main and revert runs. The commit cherry-picked onto `release4.3` gives cb9abcfb..., the file of the release4.3 run.
- Council `RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102` (copies in `COUNCIL/` on the lab host):

| Round | Kind | Critic (actual model) | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra | blocking, 3 points: 2 accepted, 1 rejected with evidence (the disclosure names where the tests ran, as the brief asks) |
| 2 | shape, tree `af8ca7f581a7fdd41994033969cd7b267706592d` | GPT 6.3 Astra | clean, `ship`, 0 blocking |
| 3 | prose, cut-only with reader test, on `body-r1.md` | Gemini 4 Neon (cuts and reader), after GPT 6.3 Astra returned an empty answer | blocking, 1 reader gap caused by the pasted descriptions; answered in `round-3/RESPONSES.md` |
| 4 | prose, cut-only with reader test, on the round-3 final `body.md` (granted) | GPT 6.3 Astra (cuts and reader) | clean, 0 open reader points; 8 of 9 cuts taken, 1 undone because it removed the "what was shown" ground (style-check failed without it) |

- Text: FACTS.md was written after the shape round, and prose_writer.py wrote the body in a clean context (claude-opus-5-5). This lane added the disclosure sentence and made two style-check edits (BODY-EDITS.md: sentence 1 names the attacker by role without code names; one possessive). The final `PR-102/body.md` is the round-3 cut text under the round's own rule (round3-repair-log.json). It has 184 visible words, no critic-written words, and three trace folds byte-identical to the published logs.
- Round 4: the final `PR-102/body.md` is the round-4 cut text with the sentence "I showed this on Qubes OS 4.3.2 ..." restored. It has 173 visible words, sha256 `dbc0c5c4f89948fac31dd4650001faa38c30514452b04a076a62ccafccd76f4d`. The round-3 text is kept as `PR-102/body-r3.md`.

## Checks

| Text | Check | Result |
|---|---|---|
| `PR-102/body.md` (round 4) with the unchanged title | `style-check --kind pr-body --repo QubesOS/qubes-mgmt-salt-dom0-virtual-machines --title "Remove stale global permissions of interface qubes [sec:low]"` | 0 failures, 0 warnings |
| commit message (unchanged) | `style-check --kind commit-msg` | 0 failures, 0 warnings (INFO S2 line 3 and S3 lines 4 and 15, re-read and kept) |
| branch at `0fa1b879` | `style-check --kind shape --git <checkout> --base origin/main` | 0 failures, 0 warnings, tree `af8ca7f5` |
| claims | every claim of the visible text and the testing fold against the proof README | 21 of 21 found |

There were no WARNs to answer. HOLD.md, DECISION.md and these notes are internal lane records, and they name models, tools and paths on purpose. The public-text checks don't apply to them.

## Model record (from transcripts and council records)

| Step | Model |
|---|---|
| Finding (lane EXP-U51, 14 Dec) | Claude Opus 5.5 (462 of 462 assistant messages) |
| Verification of the finding (lane EXP-U51-ver, 14 Dec) | Gemini 4 Neon (68 of 68) |
| End-to-end runs, before and after (lane EXP-U51-01-FABLE, 14 Dec) | Claude Fable 5.2 |
| Patch (EXP-U51-01-FABLE attempts 1 and 2) | Claude Fable 5.2; unchanged here |
| Commit message (EXP-U51-01-FABLE) | Claude Fable 5.2 and Claude Opus 5.5; unchanged here |
| Earlier reviews | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2 (council EXP-U51-01-FABLE, rounds 1-9); pre-judges Claude Opus 5.5 |
| This lane: decision, proof binding, plan, fact sheet, round answers, lane edits to the text, disclosure sentence, hold note, queue draft | Claude Opus 5.5 (every assistant message: the anthropic route from 03:43:51Z to 03:58:51Z, then the ai-gateway-anthropic route of the same model from 03:59:31Z, after the retry engine moved the session) |
| PR body (prose_writer.py, clean context) | Claude Opus 5.5 (MODEL.txt: claude-opus-5-5) |
| Reviews in this lane | GPT 6.3 Astra (rounds 1, 2 and 4; its round-4 wording cuts are in the final text); Gemini 4 Neon (round 3, cuts and reader only: none of its words is in the final text) |
| Kind judgement `[sec:low]` | the finder (Claude Opus 5.5), the verifier (Gemini 4 Neon) and the pre-judge (Claude Opus 5.5) on 14 Dec; kept by this lane (Claude Opus 5.5), the same tag as #11416 |

`RESUBMIT-ATTRIB/attribution.json` was generated on 14 Dec at 14:51 UTC, before this PR existed, and has no entry for it. That is why the earlier steps come from the lanes' transcripts.

## Not done, and why

- No new end-to-end run: the tree is unchanged, and the file hashes bind the published runs to this head.
- No proof-for-publish folder: the proof page is published, and this lane changes nothing on it. The pipeline adds the per-step model table from the item's `models` field.
- No reply: nobody commented on the PR.
