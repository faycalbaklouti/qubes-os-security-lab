# RESPONSES, council RESUBMIT-PROSE-core-admin-1000, round 3 (prose)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5, with short spans on ai-gateway-anthropic/claude-opus-5-5). Written 15 Dec 2026.

Valid critiques: openai/gpt-6.3-astra (3 blocking) and ai-gateway/gemini/gemini-4-neon (no blocking point, "ready after the non-blocking changes"). ai-gateway/gemini/gemini-4-carbon timed out with an empty file (not done).

Body judged: sha256 23ac021b... Revised body: sha256 65e3329a... (45,004 bytes).

## openai/gpt-6.3-astra

B1. "complete logs" against "not the complete pytest output". Accepted for the wording, rejected for the request to publish a complete pytest log, with the reason. Visible now: "The [test record] has the scripts, the logs of the live runs and the other checks." The container fold says exactly what exists: "The test record keeps the exit codes, the last lines and the failing ids of each run. The complete output of the test-suite runs wasn't kept." Why no complete log: this lane can't publish, the run of this tree kept no pytest log, and the queue item has one proof slot, which holds the published live record. The one complete log kept for the same container run on a sibling PR (#1036) is 359 KB, more than five times the GitHub body limit, and consists of the tracebacks of the 50 failures that the fold already lists by id. The decisive traces, the three live runs and the three unit-test arms, are in the folds complete. If the judge wants the full-suite output published, rerunning these commands keeps it; SUMMARY.md lists that as an optional follow-up.

B2. "the commands of the repository's CI jobs" overstates. Accepted. The fold is now "Tests and lint in a Fedora 41 container, on the tree of this commit and on main", introduced with "I ran these commands on the tree of this commit and on `main` 54618967 with [the container script]." The exact commands, exit codes and failing ids stay.

B3. Provenance of "finding by Gemini 4 Carbon, verification by Kimi K3". Accepted. The sources are now in a file passed to this round, `MODEL-SOURCES.md`: the finding comes from the transcript of the session that first wrote the finding (model ids `gemini/gemini-4-carbon` for all 43 messages, 2026-12-01T18:24:49Z); the earlier verification from the Kimi K3 verifier session that wrote the verdict file (`nebius/moonshotai/Kimi-K3`, 34 messages) and the Claude Opus 5.5 session that produced the earlier proof folder. This revision's patch, verification and review models come from the code lane's FACTS.md and the council records. The queue item gets the same sources under `model_line_sources`.

NB1. Sentence 1. Accepted: "A disposable loses the firewall rules it inherited from its disposable template when qubesd restarts. It then has the default rule, which accepts all traffic."

NB2. Attacker, boundary and condition. Accepted in the form Neon also asked for (mechanism before effect): "If the disposable starts after a qubesd restart, for example after a reboot, the firewall qube enforces the default rule for it. So the software can reach destinations that the rules of the disposable template block. The attack needs a disposable template with rules that restrict traffic, which the default configuration doesn't have."

NB3. Subject of the default-rules sentence. Accepted: "For a disposable template with the default rules, qubesd still writes no `firewall.xml` and fires no `firewall-changed` event."

NB4. Temporary-rule sentence qualified, comparison moved to the fold. Accepted: "Saving also arms the timer of an inherited temporary rule, so qubesd can log `firewall save error` when such a rule ends after its disposable was removed." The comparison with a qube removed with its own rule is in the two second-run folds.

NB5. The recovery action. Accepted, scoped as Neon asked: "A disposable created before the fix has no `firewall.xml` if its rules came only from a restricted disposable template. It has the default rule after the next qubesd restart, or has it already, so users should set its rules again."

NB6. Three package results together. Accepted, as one table of three rows (D1.3): the package, the rule listed for the named disposable, its 3 pings. The grounds point to its first row. The running-disposable qualification follows the table: "A disposable that kept running across the restart listed the same rules, but I didn't probe its traffic."

NB7. release4.3 wording. Accepted: "Qubes OS 4.3 is affected. On `release4.3` only the test needs to move, because its neighbouring tests don't exist there."

NB8. Fold notes. Accepted: "The script failed to create its packet counter, so ignore the `Error:` lines and the second number of each PROBE line. Only a successful ping command gives a result."; "The packet counter failed here too."; "The qrexec calls ... timed out, so this probe has no result."; and the backup count: "The count of `firewall.xml` in the backup is always 0, because the file sits inside an encrypted member of the archive. The restored file and the rule after the restart are the check."

NB9. Fold separation. Agreed, unchanged.

NB10. Trailer. Agreed, unchanged; the priority stays with the priority judge.

## ai-gateway/gemini/gemini-4-neon

NB1. Causal order, possessive and repetition in the grounds. Accepted (see GPT NB2): the firewall qube's default rule comes first, "the software" and "the rules of the disposable template" remove the ambiguous "its".

NB2. Heavy subject and continuity. Accepted (see GPT NB3).

NB3. Scope of the existing-disposables sentence. Accepted (see GPT NB5).

NB4. Verification paragraph. Accepted: the reverted result is a table row; the running disposable got its own sentence with its outcome ("listed the same rules"); the release note says what moves and why; "complete logs" is narrowed (see GPT B1).

NB5. The backup count. Accepted (see GPT NB8).

NB6. Style slips in the folds. Accepted: the fold 1 sentence with three code spans is split; the 39-word sentence of fold 2 is split; no "repository's" or "commit's"; the semicolon in fold 5 is a full stop; the stacked links in folds 2 and 7 are unpacked into "as the [build log] shows" and "from [exit-codes.txt] and [summary-line.txt]".

## Mechanical check

`style-check --kind pr-body --repo QubesOS/qubes-core-admin --title "Save firewall rules cloned from the disposable template [sec:high]"`: 0 failures, 1 warning (S6 on the fixed-form model line, D2.1 item 5).
