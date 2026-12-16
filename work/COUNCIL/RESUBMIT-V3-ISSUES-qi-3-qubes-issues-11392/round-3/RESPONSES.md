# Responses: RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392, round 3 (prose, title and body)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut pass and reader test on title.txt and body.md). Result: clean, 0 open reader points.
This round answers the pre-judge hold: the restored caveat and the new title were judged here together with the rest of the body.

## title.txt

1. "install.sh of qvm-create-windows-qube" -> "qvm-create-windows-qube/install.sh" - accepted. It names the script the user runs by its path in the repository, and it isn't a `component:` prefix (D3.3). New title: `qvm-create-windows-qube/install.sh installs code from an unsigned commit into dom0 after "Good signature" [sec:mid]`.

Reader: restated it correctly. Its questions (which commit is verified and which installed; whether someone without the key controls the code) are answered in the body's first paragraph and the trace fold.

## body.md cuts (5 applied by the tool)

1. "A user who checks the output sees" -> "Users see" - rejected. The clause carries why the check doesn't protect the user: even a user who reads the output and checks the key sees a valid signature (security grounds, D4.1; FACTS.md "Why checking the output doesn't help").
2. "I reproduced this on bare-metal Qubes OS 4.3.2 with the stock `install.sh` in dom0, as the README says." -> "I reproduced this with the stock `install.sh` in dom0." - rejected. It removes what the demonstration ran on (bare-metal Qubes OS 4.3.2) and the precondition (the README's install path, so only users who install that way are affected); both are grounds D4.1 asks for in the Brief summary.
3. Delete ", the commit it installs from," in Expected behavior - accepted. The Brief summary already says `install.sh` copies the script from `HEAD`.
4. "With the fix, the installer refuses any tip ..." -> "The fixed installer rejects tips ..." - accepted.
5. "But it reads that key file from the same clone, so an attacker who controls the repository ..." -> "But it reads that file from the same clone, so an attacker controlling the repository ..." - accepted; "controlling" matches the lead's wording.

## Reader (body)

1-4. Restated correctly, including that PR #102 verifies `HEAD` and refuses tips not signed by a key in `maintainers.asc`.
5. Asks whether the maintainer keys could come from a source independent of the clone. That is a design question for the PR's maintainers, not a fact for the issue; the body now states the limitation (the key file comes from the same clone, so the printed key still has to be checked out of band), which is what the pre-judge asked to restore. No change.
6. Skimmed the disclosure sentence, which always stays.
7. No Testing and verification fold: that spoiler is for PR bodies (D2.6); an issue carries one fold of decisive trace lines and links the proof page (D3.7). The fold shows the unfixed run; the fixed and normal-use runs are on the proof page and in PR #102. No change.

## Outcome

Queued title = cut-title.txt. Queued body = this round's cut text with cuts 1 and 2 rejected (the original sentences kept). Style check after the edits: 0 failures, 0 warnings.
