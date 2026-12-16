# Responses, prose round 1, RESUBMIT-V3-qubes-release-PR-38

Writer: anthropic/claude-opus-5-5 (prose_writer.py, clean context; `/srv/prose-writer/RESUBMIT-V3-qubes-release-PR-38/MODEL.txt`). Cut critic and reader: openai/gpt-6.3-astra. RESULT: clean (15 cuts applied, 0 open reader points).
Input of the round (`inputs/body.round1.md`): the writer's text with two changes by this lane before the round: "chooses" -> "controls" in sentence 1 (style-check FAIL security-grounds, "what they control"; same meaning), and the one-sentence AI disclosure appended (the writer never writes it).
Final text: `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-qubes-release/PR-38/body.md` = `cut-body.round1.md` with the changes below and nothing else (`diff` of the two in the lane note). style-check `--kind pr-body`: 0 failures, 0 warnings.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | Lead split into two sentences, "controls" back to "chooses" | Taken, with "controls" restored: it states what the attacker controls, a slot of the security grounds, and style-check fails without it. |
| 2 | "This works because a default ..." -> "A default ..." | Taken. |
| 3 | "The UpdateVM can only send ..." -> "Only packages ... qualify, including devel builds." | Taken, then the sentence deleted (reader answer 6). The limit stays in sentence 1 ("can't sign packages"), and the lead says the payload was a devel build. |
| 4 | "R4.3.2 installs also have the devel key, shipped since qubes-release 4.3-5." | Taken, then deleted (reader answer 6). The precondition stays: "A default R4.3.2 install trusts two keys". |
| 5 | Cleanup sentence merged | Taken. "Fresh R4.3 installs have none of them." deleted (reader answer 6); the cause stays in the merged sentence. |
| 6 | "It removes keys individually, skipping missing ones." | Taken. |
| 7 | "still ships ... still runs" -> "ships ... runs" | Taken, with "still" restored in "Cleanup still runs 5 minutes after the update.": without it the sentence reads as a new delay, and the cut rule keeps every claim as it was (the delay is unchanged). |
| 8 | "dom0 doesn't need the removed keys: qvm-template ..., and qubes-repo-devel imports ..." -> "qvm-template checks templates with its own key files." | Taken, with "dom0 doesn't need the removed keys:" restored: the cut dropped the claim that makes the removal safe. The qubes-repo-devel half stays cut; the next paragraph covers it. |
| 9 | Reason for the deferred check, shortened | Taken. |
| 10 | "the `%if` leaves this part out there" -> "cleanup skips it" | Taken. |
| 11 | Backport sentence shortened | Taken. Kept although the reader skimmed it: D2.3 and qubes-maintainer-review 0b.8 ask the PR to say whether R4.3 needs it and whether it cherry-picks cleanly. |
| 12 | QubesOS/qubes-core-admin-linux#254 sentence merged | Taken. |
| 13 | First testing sentence split into two, "built by this repository's CI job" -> "This repository's CI built the package" | Not taken: the cut says the project's CI ran the build, which it didn't (the lane ran CI's build job with podman; the proof page says so). The writer's sentence is restored with "built by" -> "built with", the wording of FACTS.md. This also keeps the fold at five sentences. |
| 14 | qubes-repo-devel test sentence shortened | Taken. |
| 15 | Untested-scope sentence -> "I tested only the devel build and scriptlet in a container, not ..." | Not taken: the cut reads as if all testing was a container run, which contradicts the live run. The writer's sentence is restored; it is the untested case a reviewer would assume was tested. |

One more deletion by this lane: "With stock 4.3-6, dom0 accepted the devel build." in the testing fold. The visible lead states the same result, and the "Before" trace shows it. Without it the fold holds five sentences, the most the 15 Dec standard allows.

## Reader

| Answer | Outcome |
|---|---|
| 1-4 | The reader restated the problem, who is hit, the change and why, matching FACTS.md. No change. |
| 5: do later updates import the removed keys again, and reopen the 5-minute window? | No. The import list still names only the Fedora 41, R4.3 and R4.3 unstable key files, and the live run's key set after the timer has those three keys. The 5-minute delay after the first update is the existing cleanup timer, unchanged. No text change. |
| 5: does template installation still work? | qvm-template checks each template package against the repository's key file in a temporary RPM database (qubes-core-admin-client main e0746d6, `qubesadmin/tools/qvm_template.py`, `verify_rpm`, lines 781-818), so dom0's rpmdb keys take no part. That is source-level evidence, not run live in this revision. It is listed under "Not tested" on the proof page. No body change: the body states it as a code fact. |
| 5: does qubes-repo-devel installed during the delay keep its key? | Tested live and in the container arms; in the testing fold. |
| 5: does the R4.3 backport work without QubesOS/qubes-core-admin-linux#254? | The live run is the release4.3 build on R4.3.2, which doesn't have #254. |
| 6: skimmed sentences | Three deleted (cuts 3, 4, 5). The backport sentence is kept (cut 11). The disclosure always stays. |
| 7: would open the testing fold | No change. |
