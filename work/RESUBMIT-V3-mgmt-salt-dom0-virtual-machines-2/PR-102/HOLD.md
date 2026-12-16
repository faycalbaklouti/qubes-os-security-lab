# QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102: held for the orchestrator (RESUBMIT-V3, 16 Dec 2026)

**Resolved 16 Dec 2026, 05:00Z:** the orchestrator granted round 4. It came back clean (GPT 6.3 Astra, cuts and reader; `round-4/RESPONSES.md`), and the item is queued as `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102.json`. The commit-message decision below is still open for the orchestrator. The rest of this note is the record of the hold.

**Status: held, no queue item.** Council round 3, the cut-only prose round, ended blocking with one reader gap. Round 3 is the last round, so this lane stops here, as the brief and `council.py` require. Nothing was pushed or posted.

## Where it stands

- Code: kept. The PR head `0fa1b879` (tree `af8ca7f581a7fdd41994033969cd7b267706592d`, signed on 15 Dec) is unchanged, and upstream `main` is still its base `e0836d54`. Claude Fable 5.2 wrote the patch (both edit calls in lane EXP-U51-01-FABLE's transcripts on aws2). Round 2, the removal-only shape round on that tree, said ship (GPT 6.3 Astra).
- Commits: one fix commit. The repository has no unit tests, so there is no test commit to split. Checks: style-check `--kind commit-msg` 0 failures and 0 warnings, `--kind shape` 0 failures and 0 warnings.
- Proof: the published end-to-end proof of 14 Dec still binds this head. The macro file on the PR head is byte-identical to the one installed in the fix runs (sha256 64bebbc2...), and `main`'s to the main and revert runs. No new run is needed.
- Text: `PR-102/body.md` (sha256 `85e2683c879ae1a77ad96f21b46d83032f148200d94febf6ce209cb40d6c306d`, 184 visible words). style-check `--kind pr-body` reports 0 failures and 0 warnings, and its three trace folds are byte-identical to the published logs. It is the round-3 cut text with the round's own rule applied (`round-3/RESPONSES.md`). It holds no critic-written words.
- Queue item: drafted as `PR-102/queue-item.json` with every field the README asks for, including `models`. It is not in `JUDGE-QUEUE/items/`.

## Why round 3 blocked

GPT 6.3 Astra returned an empty cut answer, so council.py gave the cut pass to Gemini 4 Neon. Gemini critics are told to describe edits in words and not to write replacement text. council.py's `apply_edits()` still pasted its three REPLACE descriptions into the text. One of them replaced the sentence that says what the change does, so the reader answered "not stated" for question 3. The text sent in (body-r1.md) states the change. The final text restores that sentence and the two others, because each holds a required fact.

## What would unblock it

Either of these:

1. The orchestrator writes `GRANT-ROUND-4` in `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102/` on aws2. A lane then runs one cut-only round on the final text:
   `python3 /srv/lanes/council.py --item RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102 --round 4 --kind prose --repo QubesOS/qubes-mgmt-salt-dom0-virtual-machines --author anthropic/claude-opus-5-5 --context /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2/PR-102/FACTS.md /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2/PR-102/body.md`
   If the result is clean, the lane takes the cut text, refreshes `body_sha256_at_queue`, adds the round-4 folder to `council_record`, and copies `PR-102/queue-item.json` to `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102.json`.
2. The orchestrator accepts round 3 as it stands, because its only gap came from council.py and not from the text, and queues the draft unchanged.

## Decisions for the orchestrator

- The commit message's upgrade sentence: "If you already lowered the permission, apply the state once more after updating, with its pillar enabled." The round-3 reader found a corner case. A user who removed the permission by disabling the pillar top, instead of editing the pillar file as the documentation says, would get the shipped `rwx` back by following it literally. With the fix, applying the state with the pillar top disabled already removes both sets. The PR text no longer carries the sentence. My recommendation is to leave the commit unchanged: the documented way is editing pillar data, and the sentence keeps `ro` users from losing all global read access. Rewording it would need a new commit on the same tree, signed again (`pr-revision`).
- Optional, only with a round 4: one clause in the testing fold saying that the same 15 checks passed on this commit cherry-picked onto `release4.3` (4.3.19). The proof page has that run. The writer left it out, and the reader asked about a backport.
- Follow-up outside this lane: council.py applies REPLACE edits from critics told not to write replacement text. Every prose round whose cut pass falls to a Gemini critic can block this way.
