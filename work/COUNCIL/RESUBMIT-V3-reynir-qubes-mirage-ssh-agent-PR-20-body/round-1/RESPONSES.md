# Responses, RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20-body round 1 (prose, cut-only)

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra (body.md cut and reader), Gemini 4 Neon via ai-gateway (title.txt cut and reader).
RESULT: clean. The final body is `cut-body.md` byte for byte, and the final title is `cut-title.txt` (identical to the input title.txt).

## Cuts on body.md (all 8 taken)

1. qrexec sentence merged: taken. The `+` form and the commit reference stay.
2. "so it refused all of them" dropped: taken. The first paragraph already says `Wrong prefix` for every call from a qube.
3. The accepted separators are split into two sentences: taken. The dom0 space form is still stated.
4. The `qubes.SshAgentOther` example is dropped from the prose: taken. The rejection stays in the prose, and the example is in the testing fold and the trace fold.
5. The `String.starts_with` / `String.sub` detail is shortened: taken. The behaviour change (now `Wrong prefix` instead of `Invalid_argument`) stays, and the function names are in the diff.
6. "#19 stays open for the missing message length check.": taken. The fact that the length check isn't in this PR stays.
7. The testing sentence is split: taken. The same cases are listed.
8. "Full logs: PROOF_URL": taken.

## Cuts on title.txt

None.

## Reader points

- body.md, answer 5 (do nonempty arguments get through?): already answered in the testing fold ("a call with an argument"). No change.
- body.md, answer 6 quoted `Related to #19` and the disclosure sentence: both are required closing lines (the reference for the open length point and the AI disclosure). Kept.
- title.txt reader: it only saw the title line. No point to answer.

## Facts restored or words changed after the cut

None.
