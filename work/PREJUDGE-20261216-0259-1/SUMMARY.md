# PREJUDGE-20261216-0259-1

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; all assistant messages of this session, no fallback). Skills loaded: qubes-code-quality (with references/repos/qubes-app-linux-split-gpg2.md), qubes-description-quality, qubes-submission-council, 2026-12-16 03:01 UTC. I wrote none of the code or text I judged, and changed none of it.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-linux-split-gpg2-PR-43 | post | All eight checks pass. The earlier hold (authorship of code first written on lanes4) is closed: the code was written again by Claude Opus 5.5 on 16 Dec in a transcript I could read (35/35 and 113/113 messages claude-opus-5-5, edits on a fresh checkout of `main`), with the same tree `cebb9a7e`, and a Gemini 4 Neon shape round says ship for head `506a97aa`. | pr-body 0 FAIL, 2 WARN; commit-msg 0/0 on all three commits; shape 0 FAIL, 0 WARN (tree `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d`) |

Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-V3-app-linux-split-gpg2-PR-43.json` (`body_sha256` `b799bfe59f52bea8ef2ce449746d5d5729534aac389e1fd9b6fe1dbe8a5d38ce`, `tree_hash` `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d`, `pr_head_seen` `e1983c03`, `checked_at` 2026-12-16T03:08:27Z).

## Answers to the WARNs (pr-body)

- `lead` (the first sentence names `qubes.Gpg2`): kept. The security grounds name the attacker by what policy grants it, and the qrexec service is that grant.
- `W11` ("PKSIGN requires `s`, `c` or `a`."): kept. These are GnuPG's own capability letters, which a maintainer compares with `gpg --with-colons`. The fix commit spells out their meaning.

## Notes

- I ran the repository's checks myself, on aws2 with GnuPG 2.4.4 and Python 3.12.3. Unit tests: `main` 27 OK, then 28, 28 and 29 OK on the three commits (one existing skip each). pylint scored 10.00/10 and `mypy --strict` was clean on every commit. Output: `tests-run.txt`.
- The published proof (tracker `92943ad7`) is byte-identical to the lane's current proof folder. Its three patches equal `git format-patch` of the bundle. Its `Models used:` line includes the 16 Dec rewrite and the Gemini 4 Neon shape review.
- Non-blocking wording point: the body says gpg 2.4 "tries the RSA signing key first" for hidden recipients, while the commit message says "may try". This is based on one measured case (`scratch-hidden-*.log`). It doesn't change the merge decision.
- Follow-up already listed by the code lane: the text of qubes-issues#11366 describes the old head and needs an issue-edit after this push.
- I didn't run council.py (no round was missing). I started no subagents, posted nothing and left nothing under claimed/, held/ or done/.

## Models, per step of this lane

| Step | Model |
|---|---|
| All checks, the verdict, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from this session's transcript) |
