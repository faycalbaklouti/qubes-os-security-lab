# Round 8 (prose): responses of the author (written by Claude Opus 5.5, see the correction below)

Correction of the record (14 Dec, 21:2x UTC): Claude Opus 5.5 wrote this file and the text revisions after round 8, not Claude Fable 5.2 as the heading said. From 20:02 UTC the lane's session ran on Claude Opus 5.5 after provider errors on Claude Fable 5.2 (transcript of the lane). The council tool was still told that the author was Claude Fable 5.2, so the Anthropic critic of the next round (Claude Opus 5.5) reviewed revisions from its own model; GPT 6.3 Astra and Gemini were independent of both writers.


Reviewed: the PR text written again after round 7 (`inputs/pr-body.md`, 584 visible words), title unchanged. Result: blocking, 3 blocking points from two valid critiques (GPT 6.3 Astra 2, Gemini 4 Carbon 1). Gemini 4 Neon and Claude Opus 5.5 returned empty answers (30 s and 74 s), which count as no critique; the tool ran Gemini 4 Carbon as the spare. The code did not change (tree `e407fbde02ddf49a6655b1862e340c435581597d`).

The three blocking points are two faults, both about evidence: the opening still stated the archive control as shown, and the count of 84 was read as a count of commands although it counts PRs whose comments contain the word. Both are fixed in the text and in the proof README, with the wording the critics proposed. GPT 6.3 Astra confirmed the rest: the title, the table, the cause and the design reasons, the marked production inference, both test-scope sentences, the folds and the trailer lines.

## openai/gpt-6.3-astra

Blocking:

1. The opening stated the inferred part as shown ("A PR author can make the openQA trigger API move server files"). **Fixed** with the qualification in the subject, as proposed: "A PR author who controls the repo archive of the PR can make the openQA trigger API move server files into a published build, or publish symlinks to them." The grounds paragraph then says why I expect the author to control it, and the limitation sentence says that no PR was opened.
2. The count was read as a count of commands ("which 84 PRs opened in 2026 in the QubesOS organisation have"). **Fixed** as proposed: "This needs a test run, which an allow-listed user requests with an `openQArun` comment. GitHub search finds `openQArun` in comments on 84 QubesOS PRs opened in 2026." The proof README adds the limits of the search: it does not tell a command from a mention, and it does not check who wrote the comment or whether the API accepts the repository.

Non-blocking:

1. "GitLab builds a merge of the PR within seconds": the timestamps show pipeline creation. **Taken**: "GitLab starts a pipeline for a merge of the PR within seconds". Same in the proof README.
2. "Only files of the openQA server are affected." as observed scope. **Kept as a limit**, with this reason: the API and the web server both run on the openQA server, so the files they move or expose are its files by construction, not by observation. Two critics of round 7 asked to keep the limit, and D4.3 asks for limits as precise as the impact.
3. "re-creates only the symlinks that `repo-add` makes" describes origin, not the check. **Taken**: "It re-creates only symlinks whose target is the bare name of a regular file beside them, as `repo-add` makes them for Arch."
4. Merge the two boundary sentences. **Taken**: "Symlinks in a crafted archive can reach across the boundary of the published build directory, to other files of the openQA server." The sentence keeps the word the mechanical check looks for.
5. Keep the title and `[sec:low]`. **Kept.**
6. Keep the three-row table and the empty-directory exception. **Kept.**
7. Keep the cause, the reason for `zipfile`, commit 500709b, the mode-0311 case and the umask consequence. **Kept**, with the walk named precisely: "Keeping `unzip` and checking the result is easy to get wrong. A walk with `os.walk()` misses a symlink below a directory that the archive stores with mode 0311." The log shows that walk, so the text names it instead of claiming that every check after `unzip` fails.
8. Keep the production observation as a marked inference. **Kept.**
9. Keep the test-scope sentences, the folds, the proof link and both trailer lines. **Kept.**

Choice (qualify the archive control in the opening, describe the 84 as comment matches): **followed.**

## ai-gateway/gemini/gemini-4-carbon

Blocking:

1. The count of 84 is a full-text search, not a count of trigger requests: it includes mentions (for example a review comment on QubesOS/qubes-doc#1600), repositories the API does not accept, and commands with `PR_LABEL=`, which unpack no archive. **Fixed** with the first option the critic gave: the text says only what the search measured ("GitHub search finds `openQArun` in comments on 84 QubesOS PRs opened in 2026"), and the long subject before a stranded verb is gone. The proof README states the limits of the search (no check of command against mention, of the commenter, or of the repository) and that a command with `PR_LABEL=` schedules a combined build and unpacks no archive (`run_test_pr()` returns through `schedule_pr_build()` there). The tighter count the critic offered as a second option needs the comment bodies of every PR, more requests than anonymous access allows, and would not change what the sentence is for.

Non-blocking:

1. Too many code spans in table row 2. **Taken**: the first column now reads "symlinks in `repo/` to two openQA configuration files and to `/etc`", and the second column splits the compound sentence: "Both nginx configurations serve `openqa.ini` and `etc/passwd`. The one that passes `/assets` to the web UI also serves `database.ini` (mode 0640)."
2. State the general rule for symlinks first and name `repo-add` after it. **Taken** (GPT non-blocking 3): "It re-creates only symlinks whose target is the bare name of a regular file beside them, as `repo-add` makes them for Arch."

## ai-gateway/gemini/gemini-4-neon and anthropic/claude-opus-5-5

Empty answers (the tool's summary: "failed or refused"). Not counted as reviews. In this session, calls to Claude Opus 5.5 failed with provider transport errors in the same hour.

## Decision

Both critics proposed the same fix for the count, and GPT 6.3 Astra's wording for the opening was taken. Visible words: 584 before the round, 595 after. Rounds on the text so far: 5, 7 and 8. The next round, 9, is the fourth; if it still has blocking points, an arbiter round follows, as the skill says.

Next: prose round 9 on the rebuilt `pr-body.md`.
