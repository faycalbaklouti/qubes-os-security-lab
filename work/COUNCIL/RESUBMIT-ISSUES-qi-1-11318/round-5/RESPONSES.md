# RESPONSES: RESUBMIT-ISSUES-qi-1-11318, round 5 (arbiter round, clean)

Author of this revision: anthropic/claude-opus-5-5. Round 5 was clean (3 valid critiques, 0 blocking points). Two non-blocking points were about accuracy (an undeclared edit in the fold, and "two requests" while the fold shows a third), so I applied them and the small wording points, and round 6 confirms the changed text. The arbiter rulings on the round-4 disagreement (the preloaded-disposable prediction stays out) are followed.

## ai-gateway/gemini/gemini-4-neon

N1. "The trace below is an excerpt of this run": "this run" can point back to the PR's restore test. Accepted: "The trace below is an excerpt of my run" (Fable's wording).

N2. Step 2, "shut it down" right after "the server". Accepted: "Start `fw-named`, send a request to the server, then shut the disposable down:". A second `fw-named` in that sentence would put three code spans in it (W11).

N3. S4, "the user gave" in a statement about behaviour. Accepted: "even when its disposable template has a firewall rule that drops everything".

N4. Arbiter ruling on the preloaded-disposable prediction: followed, no change.

N5. Arbiter audit of the other decisions: no change.

## anthropic/claude-fable-5-2

N1. Facts checked: no change.

N2. Undeclared trace edit: six comment lines read "(outside Qubes OS)" where the trace has "(outside Qubes)". Accepted: the substitution in `fold.spec.json` now writes "# server (outside Qubes): ", so the only edit on those lines is the declared one ("wrote `server` for the machine outside Qubes OS"). `build_body.py` checks every fold line against the trace after the declared substitutions; the rebuilt body has no "(outside Qubes OS)" left.

N3. "Of the two requests from the named disposable": the fold shows a third request from it, after the workaround. Accepted, close to your wording: "Of the requests in steps 2 and 4, only the one after the restart reached the server."

N4. S4: accepted (see Gemini N3).

N5. W7, "this run": accepted (see Gemini N1).

N6. "verification by Kimi K3": checked in `work/attr-11318.json`, whose line reads "verification by Kimi K3"; that is the name the attribution record gives. No change.

N7. Title (reboot and backup in it, prefix, length, written by Gemini 4 Neon): not changed under the brief. Recorded in SUMMARY.md for the orchestrator with your proposed title, "Named disposables lose inherited firewall rules after qubesd restart [sec:high]", and the note that the restore sentences can go once the title no longer names backup.

N8. Restore sentences: kept while the title names backup (as you say).

N9. `:high`: recorded in SUMMARY.md for the orchestrator's priority judge (no D4.4 signal in the evidence; the issue has `P: default` and no `security` label; QubesOS/qubes-core-admin#1000 shares the tag).

N10, N11. Preloaded sentences and the full-trace link: kept, as ruled.

N12. Reboot: kept as written. A reboot run would let the summary state it as observed; recorded in SUMMARY.md as a possible follow-up, not done in this lane (it needs a reboot of a lab dom0 that other lanes use).

N13. QubesOS/qubes-core-admin#1000's own body still claims "reboot, or backup restore" and "full network access" and has no model line: out of scope for this issue text; recorded in SUMMARY.md (the PR needs the same rewrite).

## openai/gpt-6.3-astra

N1. Optional shortening of the two summary sentences about the restart. Not applied: "instead of the rules it copied from its disposable template" is the reason the `accept` listing matters, and the round-4 and round-5 critics asked for precision over shortening.

N2-N7. Keep: no change.

style-check (wrapper with spaCy) --kind issue on the rebuilt body: exit 0. WARN title prefix (brief: title unchanged); WARN S6 on the `Models used:` line (a trailer of fixed form). [low] S3 on "are affected" read and kept (the subject, users who restrict traffic, is the topic).
