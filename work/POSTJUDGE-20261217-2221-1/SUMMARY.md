# POSTJUDGE-20261217-2221-1 | 2026-12-17

The judged item is held. Everything passed except the commit: its message still ends with `Fixes QubesOS/qubes-issues#ISSUE`, and the executor signs commit messages unchanged.

| Item | Decision | Reason | Style-check |
|---|---|---|---|
| EXP-U49-02-FABLE-A2-pr (new-pr, QubesOS/qubes-zfs, "Skip qube volumes in zpool import [sec:mid]") | hold | The commit dc8cd5ff ends with `Fixes QubesOS/qubes-issues#ISSUE`. `post_apply.py` copies each commit message byte for byte when it signs (line 419), and `links_step.py` skips `.bundle` files, so the placeholder would be published in signed history. Lane EXP-U49-02-FABLE-A2 (a Claude writer) changes only that line to `Fixes QubesOS/qubes-issues#11424` on tree 9ace9833c825f3f210bc1726018041f86e544196, rebuilds the bundle and updates head_commit, bundle_sha256, commit-msg.txt and the patch file. | pr-body 0 FAIL, 1 WARN; commit-msg 0/0; shape 0/0 |

The WARN is S6 long_sentence on the disclosure sentence, the one-sentence form the 15-16 Dec rule asks for, so it stays.

Nothing else blocks it. The bundle head's tree is the shape-reviewed 9ace9833 on base b6b27b0 (still upstream main), with our author identity and no trailer. The body unfills to the council-reviewed sha 50c4bb47. All 183 quoted trace lines are in the published logs at tracker 1fc925c. Companion issue qubes-issues#11424 is open with no comments. The fork doesn't exist yet, so there's no branch clash. Once the one line is fixed, a re-judge only has to compare the new commit's message with this one (only the last line differs) and confirm the tree is still 9ace9833.

Verdict: `R/JUDGE-QUEUE/verdicts/EXP-U49-02-FABLE-A2-pr.json`. Check outputs: `checks/` in this lane dir.

## Steps and models (from the transcripts on aws2)

| Step | Model |
|---|---|
| Finding (EXP-U49) | Gemini 4 Neon (72 messages), Claude Fable 5.2 (61), Gemini 4 Carbon (33) |
| Verification (EXP-U49-ver) | Claude Opus 5.5 only |
| First version of the patch (EXP-U49-02-FABLE attempt-1) | Claude Opus 5.5 |
| Patch as sent, tree 9ace9833, CI builds (attempt-2) | Claude Fable 5.2 only |
| Test arms (attempt-5) | Claude Opus 5.5; Claude Fable 5.1 read files; GPT 6.3 Astra 2 messages, no writes to code or texts |
| Main EXP-U49-02-FABLE session | GPT 6.3 Astra wrote only an internal handoff note; Claude Opus 5.5 |
| Patch review rounds 3-4 (shape) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 |
| PR text, title, commit-message rewording, proof README (SG-EXP-U49-02) | Claude Opus 5.5 (Claude Fable 5.1 turns only read) |
| PR text council (A2-pr rounds 1-2) | GPT 6.3 Astra |
| This judgement | Claude Opus 5.5 (anthropic/claude-opus-5-5) |

No council round was re-run, nothing under claimed/, held/ or done/ was touched, and nothing was posted.
