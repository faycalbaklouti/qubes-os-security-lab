# RESUBMIT-PROSE-gui-daemon: lane notes (session 2, model anthropic/claude-opus-5-5 per PI_MODEL; writer gate moved the lane off Fable 5.2)

skills loaded: qubes-description-quality/SKILL.md f4e23140, clear-human-communication/SKILL.md ce0062ea, qubes-submission-council/SKILL.md c4bf7894, qubes-code-quality/references/repos/qubes-gui-daemon.md 91c202f6 2026-12-15T13:40:14.352Z
guide read: qubes-gui-daemon (qubes-code-quality/references/repos/qubes-gui-daemon.md 91c202f6) 2026-12-15T13:41Z

## Resume, 15 Dec 13:35 UTC

- Attempt 1 (11:54 to 13:10 UTC) ended after 21 errored turns. It only copied inputs to work/ (snapshot, proof copy, re-judge notes). This lane started no lab VM, build, lock or monitor, so nothing needed stopping.
- The lab host lane dir had only HANDOFF-PRIORITY-REJUDGE.md: #198 re-judged to [sec:mid] (use the 64 s measurement, not 8 s); #193 held for REV-193-MARMAREK.

## PR #193: skipped (held)

- marmarek posted inline review comment 4928925920 at 2026-12-15T11:53:17Z (gui-daemon/xside.c:3941 of 63761e0a): "This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"
- JUDGE-QUEUE/held/RESUBMIT-CODE-gui-daemon-193.md holds the code item, and lane REV-193-MARMAREK owns the PR now. No text written; the queue item is untouched.

## PR #198

- Thread (snapshot of 13:08 UTC): open, head be749abe, no review, one comment (DemiMarie, 14 Dec 16:46 UTC), which quotes nothing and asks for nothing. updatedAt unchanged since.
- Kind and priority: SEC-KIND-XFAM/final has no entry for #198 or #11368; PRIORITY-REJUDGE-20261215 (round 5 clean) set [sec:mid]. Title = commit subject + tag: "pulse: wait for record vchan space in the main loop [sec:mid]" (51 characters before the tag).
- Proof: published at tracker a1ef3c18 (README and traces.md byte-equal to the code lane's proof-for-publish copy). FACTS.md's links are broken by a placeholder swap (".../README.md/kit/..."), so the body links the README permalink only. The README lists logs/build/, which is not in the published folder (tracker follow-up, not in the body).
- Folds: the seven <details> of the published traces.md, byte for byte (from its first <details> line to the end). Body 59,448 characters, under GitHub's 65,536.
- Style checker: spaCy 3.8.21 in the lane's own venv (tmp/venv-style), denylist /root/.config/qubes-style-denylist. Draft: 0 failures, 1 WARN (S6 on the Models used line, a fixed one-line trailer that can't be split), 2 INFO.
- Transcript model mix: this session 47 assistant messages on anthropic/claude-opus-5-5 (toolUse) plus 1 error; attempt 1 only claude-opus-5-5 (anthropic and ai-gateway-anthropic): 46 toolUse, the rest errors.
- Council round 1 (plan) started 13:56 UTC. It waits for a critic slot: 48 of 48 were busy at 14:15, and RESUBMIT items need fewer than 42 running.
