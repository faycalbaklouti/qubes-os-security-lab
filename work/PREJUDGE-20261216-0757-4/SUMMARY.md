# PREJUDGE-20261216-0757-4: summary

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council 2026-12-16T08:02Z (no context compaction in this session)
Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5). Every turn of this session ran on it, with no refusal fallback. I wrote none of these patches or texts.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-mgmt-salt-dom0-qvm-PR-43 (QubesOS/qubes-mgmt-salt-dom0-qvm#43) | post | Opus rewrote the Gemini-written guards in its own recorded session (same behaviour, +16/-10, file idiom `__opts__['test']`). No activity on the PR. Shape round clean on tree 65339009. Body = clean cut text. | commit-msg 0/0; shape 0/0 (tree 65339009); pr-body 0 FAIL, 1 WARN (W11: kept, the three names are what a maintainer greps for) |
| RESUBMIT-V3-nil0x42-qubes-screenshooter-PR-4 (nil0x42/qubes-screenshooter#4) | post | Written again by Opus (old author unknown), same behaviour, smaller (15+/3-). The bare-metal run shows master sending unstripped images and the branch sending nothing, with a notification. Councils clean. | commit-msg 0/0; shape 0/0 (tree ad49022d); pr-body 0 FAIL, 1 WARN (lead names `mogrify`: kept, it's the failing command) |
| RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685 (v4l2loopback/v4l2loopback#685) | hold | The body links the 12 Dec proof README (tracker 135db2a4, first 99d80af). No record shows a Claude model wrote it. attribution.json gives this kit's 12 Dec texts to the Gemini 4 Carbon session "K1b2: finish E2E of 5 community kits" and names no model for the VM runs. proof_step.py never checked it because the proof was already a URL. Fix (lane RESUBMIT-V3-v4l2loopback-v4l2loopback, Claude): write a new README for the same logs in proof-for-publish/<new name>/, set "proof" and "proof_author_lane", change nothing else, re-judge. Code, body and councils pass. | commit-msg 0/0; shape 0/0 (tree 5337f421); pr-body 0/0 |
| RESUBMIT-V3-vmm-xen-PR-224 (QubesOS/qubes-vmm-xen#224) | post | Opus revision in its own session: calloc() in server init plus a buffer test after each order test in close(). Checked correct against the Xen 4.19 source, and both Fixes commits exist. New dom0 runs: 139 -> 125. The earlier proof README hold is answered (published at f9fb0954). Councils clean. The bundle commit has the shape-reviewed tree and message, only re-dated. | commit-msg 0/0; shape 0/0 (tree d2559619); pr-body 0/0 |
| REV-193-MARMAREK-A2-revision (QubesOS/qubes-gui-daemon#193) | post | Implements marmarek's review comment 4928925920 exactly (`map_request_pending \|\| local_frame_winid` in validate_override_redirect()), +26/-4 instead of +123/-7. Opus wrote the code in attempt-4; the GPT turns of attempt-1 only read files. The earlier pre-judge's two fixes are done (RESPONSES.md, links pinned to 8abb59f5). I judged the holdfix round's 3 blocking points as answered. Nothing from maintainers after 15 Dec 11:53Z. | commit-msg 0/0; shape 0/0 (tree acc76afa, 30 lines); pr-body 0 FAIL, 1 WARN (S6 on the one required disclosure sentence) |

Style-check outputs: checks/<n>-{commit-msg,shape,body}.txt in this folder (43, 4, 685, 224, 193). Verdicts: JUDGE-QUEUE/verdicts/<id>.json, written through a temp file and rename.

## Notes

- The anonymous GitHub API quota (60/h, shared) ran out during the final read. One earlier call per PR was not possible either. PR heads come from `git ls-remote` at 08:2xZ, all equal to the items' `pr_head_seen`; bases are unchanged. Activity comes from the snapshot (taken 07:20:38Z) and from the public PR pages fetched at 08:2xZ. Those pages show nothing newer by anyone else: on #193, the 16 Dec events are tracker commits that reference the PR.
- The item files and the lab-host bodies and bundles were compared byte for byte just before the verdicts were written. All were unchanged.
- No claim was made or removed under JUDGE-QUEUE/claimed, held or done. No council round was re-run.

## Follow-ups for the orchestrator (not part of these items)

- proof_step.py skips the README authorship check when an item's "proof" is already a URL. Other rework items that reuse 12 Dec proof pages may link READMEs that no Claude lane wrote (v4l2loopback#685 is one).
- The mgmt-salt patch round 2 had only a same-family critic (Astra and Gemini failed). The lane recorded that honestly, and the cross-family shape round covered the exact commit.

## Model record

| Step | Model |
|---|---|
| judging, all checks, verdicts, this summary | Claude Opus 5.5 (this session) |
