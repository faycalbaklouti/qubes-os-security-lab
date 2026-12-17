# openQA trigger API: the openQArun comment check never rejects anything [bug:low]

The character check on `openQArun` comments passes for every comment. Tracker patch 03 already fixes it. This note corrects the reason the tracker gives for not sending that patch.

Applies to QubesOS/openqa-tests-qubesos `api/gitlab_api.py` at b80457c (16 Dec 2026), and to tracker patch `patches/verified/final-completion-20261212/03-openqa-tests-qubesos-comment-validation.diff`.

## What breaks

`run_test_pr()` checks the comment with `re.match(r"[a-zA-Z0-9_,= -]*", comment_body)`. The code comment says the check is there "to avoid command injection". The pattern matches an empty string at the start of any text, so it never fails. When a comment sets `PR_LABEL`, only that value gets its own check, and the other 13 allowed variables go to the GitLab pipeline trigger as written. Comments without `PR_LABEL` are fine, because the four values they can set each have an anchored check.

Patch 03 switches to `re.fullmatch` and adds the dot to the allowed characters, so version numbers keep working. A lab run of the real module stubbed all network calls. Before the patch, a value with a semicolon or a double quote reached the trigger. After it, the comment got `400 invalid parameters format`. Ordinary values passed in both runs.

## Correction to patch 03's note

The patch table says "No security impact: only allow-listed Qubes members can trigger it." The code doesn't guarantee that. `USER_ALLOWLIST` defaults to unset, and then the server processes every GitHub user's comment. The production value isn't public. With the setting in place, only listed members reach this code, and they pick test settings by design anyway. Our open PR QubesOS/openqa-tests-qubesos#70 has the same precondition.

Suggested wording for the row: "No security impact demonstrated. Who can trigger it depends on the server's `USER_ALLOWLIST`, which defaults to unset. The production value isn't public."

## Related: the CI parameter file

`scripts/start-openqa-repo` in QubesOS/qubes-continuous-integration (47b178b8) writes its JSON parameter file with `echo` and no escaping. A variable that contains `"` makes the file invalid JSON. With patch 03 in place, a comment can no longer carry a quote. Otherwise only the GitLab project can set these variables. Building the file with `jq -n --arg` would remove the problem.

## Status

No security impact demonstrated. Kept in the tracker, because non-security submissions are on hold. Re-judge both items if a maintainer says the production server runs without `USER_ALLOWLIST`.

Evidence: proof folder `QubesOS__openqa-tests-qubesos__comment-validation`.

Models used: finding by Gemini 4 Neon, verification by Claude Fable 5.1, text by Claude Fable 5.1.
Written with AI assistance.
