# RESUBMIT-V3-ISSUES-other-1: summary

Rework of five of our open issues to the 15 Dec standard. Four texts are council-clean and queued as issue-edit items. One (linuxboot/heads#2280) has no text, because no Claude writer would or could write it. Nothing was posted.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [BawdyAnarchist/quBSD#13](https://github.com/BawdyAnarchist/quBSD/issues/13) | written: the body now covers the one open security bug (xephyr-xclip paste gate, fix in #14), with one pointer to our 12 Dec status comment; title "Jailed apps can read the clipboard via xephyr-xclip without a paste [sec:low]" (the priority re-judge's title, whose held retitle item this supersedes) | round 1 clean, round 2 clean (GPT 6.3 Astra, cut and reader) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-1-quBSD-13.json |
| [Gizooyx/qubes-os-helper#1](https://github.com/Gizooyx/qubes-os-helper/issues/1) | written: grounds first, steps, the three decisive lines from the 16 Dec bare-metal run, PR #2 as the fix; new symptom title "Copying a folder or Salt formula from a qube lets the qube write other files into dom0 [sec:high]"; the fold links PROOF_URL = the #2 revision lane's proof folder (must be published first) | round 1 clean, round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1.json |
| [linuxboot/heads#2280](https://github.com/linuxboot/heads/issues/2280) | skipped: Claude Opus 5.5 declined the text twice under its cyber-content policy; the gateway Opus and Fable 5.1 routes returned 404; Gemini may not write it. FACTS.md and PLAN.md are ready (ISSUE-heads-2280/STOPPED.md) | not run | none |
| [Nio692001/qubes-bsd-guests#1](https://github.com/Nio692001/qubes-bsd-guests/issues/1) | written: same facts, 969 visible words and seven folds before, 449 words and one fold now; title unchanged | round 1 clean, round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1.json |
| [Whonix/onion-grater#15](https://github.com/Whonix/onion-grater/issues/15) | written: narrowed to the HS_DESC problem that PR #16 fixes (the wrong onion-listing claim and the three non-security items are dropped); title unchanged. Duplicate risk: lane RESUBMIT-V3-Whonix-onion-grater drafts its own #15 edit, so the judge applies only one | round 1 clean, round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-1-onion-grater-15.json |

Duplicate check: no other open item or earlier queue item edits these bodies, except the held quBSD#13 retitle (superseded, said in the item) and the onion-grater lane's draft (said in the item). heads#2280 has the maintainer's draft PR #2295.

## Style check (final texts, --kind issue)

All four: 0 failures, 0 warnings. The WARNs on the writer drafts were fixed in the text before the council rounds: the security-grounds FAILs (first lines missing what was shown, or what the attacker controls), S6 semicolons, W11 identifier density and W12 possessives. Outputs: ISSUE-*/style-check.txt.

## How the final texts were made

The writer wrote each draft in a clean context: the writer card, FACTS.md and three answered issues by other people from the same repository, or a close one where the repository has too few. Each draft got two cut-only prose rounds. I took the cut text and restored only security-grounds facts a cut had removed, plus one grammar fix (each round's RESPONSES.md). quBSD round 1 also changed step 3: the reader showed that a by-hand request can't meet the 50 ms window, so the step gives the script's key-and-request command. Round 2 then judged the exact final texts of all four.

prose_writer.py timed out twice for every item: omo doesn't exit after the writer session goes idle, so the 1800 s limit ends it and the text is lost. run-one.sh in each work folder runs the same omo command and environment, stops omo once the session is idle, and extracts the text with prose_writer.py's own rules (claude-only models, the last assistant text). For quBSD the text came from a direct run of the same command at medium thinking. Follow-up for the orchestrator: prose_writer.py should stop omo after agent_idle.

## Model record (from this lane's transcript and the writer and council records)

| step | quBSD#13 | qubes-os-helper#1 | qubes-bsd-guests#1 | onion-grater#15 |
|---|---|---|---|---|
| finding | unknown | unknown | drop 1 Claude Fable 5.2, drop 2 Gemini 4 Neon | Gemini 4 Carbon |
| verification | Claude Opus 5.5 | Claude Opus 5.5 | drop 1 Gemini 4 Neon, drop 2 Claude Opus 5.5 | unknown (attribution.json), live Qubes-Whonix run in the #16 proof |
| fact sheet, plan, edits after the council | Claude Opus 5.5 (this lane) | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |
| text | Claude Opus 5.5 (writer, clean context) | Claude Opus 5.5 | Claude Opus 5.5 | Claude Opus 5.5 |
| prose council, 2 rounds | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra | GPT 6.3 Astra |

Earlier steps are from R/RESUBMIT-ATTRIB/attribution.json (bsd-guests from its filed body's own model line). No refusal fallback answered for any text that was written. This lane ran on Claude Opus 5.5 throughout (Fable unavailable, family.note).
