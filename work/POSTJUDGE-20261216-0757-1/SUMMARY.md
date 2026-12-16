# POSTJUDGE-20261216-0757-1: summary

Six items judged, six verdicts written in `JUDGE-QUEUE/verdicts/` (temp file, then rename). Three are `post` and three are `hold`. Nothing was posted, pushed or mailed, and nothing under claimed/, held/ or done/ was touched. Judge model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this session). There is no mail item in this batch.

| Item | Decision | Reason | style-check on the approved bytes |
|---|---|---|---|
| REPLY-11352-RYRONA2-1216 (comment, QubesOS/qubes-issues#11352) | post | Answers ryrona2's three questions with links that match qubes-core-agent-linux 573c5c05 and the 43e92464 test record. No security claim. Nobody has answered ryrona2 since 07:07:56Z (live read 09:02Z). | --kind reply and --kind comment: 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-other-1-onion-grater-15 (issue-edit, Whonix/onion-grater#15) | hold | Order condition: live #16 still has head aecec285 and the old title (08:13Z). The #16 revision has a post verdict but isn't applied. Re-judge unchanged once done/RESUBMIT-V3-Whonix-onion-grater-PR-16.md exists. | --kind issue: 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1 (issue-edit, Gizooyx/qubes-os-helper#1) | post | PR #2 now shows the revision the body describes (e297c884, posted 07:20Z), and the body links its r3 proof. Clean prose round. Live title and body unchanged. | --kind issue: 0 failures, 7 warnings (answered below) |
| RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10 (issue-edit, arkenoi/qubes-win-idd-driver#10) | hold | The pending PR #11 revision (head 86360ad2, r2 proof, in prejudge) changes the fix: tag changes are limited to qubes carrying the created-by tag, and tag names stay free. This body still describes head 66b6a872 ("setting win-idd-testbed on qubes it created"), and the revision's own notes ask for this edit to be updated first. Lane RESUBMIT-V3-ISSUES-other-2 should restate that sentence and the fold, run one prose round (needs an orchestrator line), and re-queue. | --kind issue: 0 failures, 0 warnings |
| RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10 (issue-edit, Whonix/qubes-whonix#10) | hold | The first sentence only says which service runs which script at boot, and the problem comes two sentences later. That fails D6 row 3 / T1 and the plan round's accepted point 2. Lane RESUBMIT-V3-ISSUES-other-6 should have the writer redo the opening, run one prose round (round 3 is free), and re-queue. | --kind issue: 0 failures, 6 warnings (the lead WARN is the hold reason) |
| RESUBMIT-V3-ISSUES-other-6-securedrop-workstation-2070 (issue-edit, freedomofpress/securedrop-workstation#2070) | post | The earlier hold is fixed (the models section is on the 135db2a4 proof page). The body uses the repository template, and every quoted line is on the proof page. Its scope (spaces and the false unmount error) is what deeplow asked to keep on #2071. | --kind issue: 0 failures, 1 warning (answered below) |

The full style-check output is in `style-check-all.txt` in this folder.

## WARN answers

- qubes-os-helper#1, 7 warnings. W12 on line 7: "dom0's home folder" and "the destination's existing .bashrc" are plain names. W11 four times (lines 7, 19, 26): the file names are the evidence, and the steps and Expected need exact paths. S6 semicolon on line 26: one observation in two parts. S6 long sentence on line 48: the disclosure must be one sentence. None of these is a known "no".
- securedrop-workstation#2070, 1 warning. The lead names the command, but the sentence still states the user-visible problem (it rejects folders with spaces), and D3.3 allows naming the command the user types.
- qubes-whonix#10, 6 warnings. The lead WARN is a known "no" and is the hold reason. The W11 and S6 warnings would be acceptable on their own (the steps need the paths).

## Live reads and quota

The shared anonymous GitHub quota ran out at 08:15Z. The three holds were written at 08:17Z from the 07:20:38Z snapshot plus earlier live reads: onion-grater#16 at 08:13Z, and arkenoi #10 and #11 at 08:12Z. The three posts were judged after the 09:01Z reset, with a final live read at 09:02-09:03Z of #11352, Gizooyx #1 and #2, and securedrop #2070 and #2071 (comments, timeline and reviews). `ssh lanes4` fails with "Could not resolve hostname". Every writer transcript needed was on aws2.

## Models, from the transcripts on aws2

| Item | Step | Model |
|---|---|---|
| REPLY-11352 | code reading, facts, plan, reply draft (prose_writer) and revision | Claude Opus 5.5 (74 of 74 assistant messages; the writer gate fell back from Fable 5.2) |
| REPLY-11352 | council rounds 1-2 | GPT 6.3 Astra |
| REPLY-11352 | tests and verification cited | Claude Opus 5.5, Gemini 4 Neon, Claude Fable 5.2 (proof page model line) |
| onion-grater#15 | finding; text; cuts | Gemini 4 Carbon; Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-1, 205 of 205 messages Opus); GPT 6.3 Astra |
| qubes-os-helper#1 | text; edits; cuts; title cut (0 cuts) | Claude Fable 5.1 (WRITER-MODEL.txt); Claude Opus 5.5; GPT 6.3 Astra; Gemini 4 Neon |
| qubes-win-idd-driver#10 | text and edits; cuts | Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-2: 247 messages, anthropic and ai-gateway-anthropic routes, all Opus); Gemini 4 Neon (round 1, deletions only), GPT 6.3 Astra (rounds 2-4) |
| qubes-whonix#10, securedrop#2070 | draft; edits; council | Claude Fable 5.1 (prose_writer); Claude Opus 5.5 (lane RESUBMIT-V3-ISSUES-other-6: 98 of 98 messages Opus); GPT 6.3 Astra |
| all | judging (this lane) | Claude Opus 5.5 |
