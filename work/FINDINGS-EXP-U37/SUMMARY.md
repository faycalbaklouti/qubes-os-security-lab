# FINDINGS-EXP-U37: internal status, 2026-12-15

Blocked before publication. The lane requires a Claude author for public
pages and forbids starting subagents. The fallback running this turn is
openai/gpt-6.3-astra. No tracker checkout, docs.patch or prior review
record for this documentation change was present in the lane.

This is an inventory of earlier decisions, not a new verification or text
for the tracker. No public page was created for any row. Sources below
are relative to the completion run directory. The verdicts come from
EXP-U37-ver/SUMMARY.md; the initial reports are in EXP-U37/finding-NN/report.md.

| Item | Recorded disposition | Additional source |
|---|---|---|
| 01 | Policy gap, bug:low. The verifier narrowed the claim about intended use. | EXP-U37-ver/logs/lab/f01.log, f01reg.log |
| 02 | Exposure confirmed, no demonstrated boundary violation, bug:low. | EXP-U37-ver/logs/lab/f02.log |
| 03 | Hardening, bug:low. | EXP-U37-ver/logs/lab/f03.log |
| 04 | Verifier upgraded the USB finding to sec:mid. The classification review agrees. The separate report review remains blocked. | EXP-U37-04-KIND/SUMMARY.md, EXP-U37-04-FABLE/STATUS |
| 05 | Updater reliability bug including a hang, bug:low. | EXP-U37-ver/logs/f05-check.log |
| 06 | Duplicate of freedomofpress/securedrop-client#3776, bug:low. | EXP-U37-ver/logs/f06-check.log |
| Additional observation | Console service setting, tracker only, bug:low. | EXP-U37-ver/tracker-notes/qubes-core-agent-getty-tty1-gate.md |

Coverage: use the corrections in "Checks of the finder's coverage claims"
in EXP-U37-ver/SUMMARY.md alongside EXP-U37/covered-clean.md. The verifier
rejected the claim that the logger stored a 1,200-byte line intact. The
checks on log attribution, nested viewer disposables and proxy key scope
held in that review.

Model record: the source summaries attribute discovery, testing and
prototypes to Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, and
verification to Claude Opus 5.5. The authors overlap. This lane's transcript
records anthropic/claude-opus-5-5 for earlier preparation and
openai/gpt-6.3-astra for recovery, inventory and the blocked status.
No new lab tests, raw evidence validation, live submission checks, public
writing, rendering, style checks or council review ran in this recovery.
There is no tracker base or changed file list to report. Nothing was posted.
