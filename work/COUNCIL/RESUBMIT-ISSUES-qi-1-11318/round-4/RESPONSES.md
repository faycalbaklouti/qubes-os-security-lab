# RESPONSES: RESUBMIT-ISSUES-qi-1-11318, round 4

Author of this revision: anthropic/claude-opus-5-5 (Claude Opus 5.5 wrote the draft and the revisions after rounds 1 and 2, Claude Fable 5.2 the one after round 3). `body.md` is built again from `body.src.md` and trace 10 with the same fold (ranges 2-16, 28-104, 106-251, the same declared renames). The next round is round 5, the arbiter round of the council skill.

Facts checked for this round: the bare-metal backup and restore run in QubesOS/qubes-core-admin#1000 ("run stock", qubes-core-dom0-4.3.53-1) lists `0 drop` for the named disposable before the backup and after the restore, and `ls` reports no `firewall.xml` both times; restore rc=0. No network request was made in that run.

## openai/gpt-6.3-astra

B1. "I tested network access only for a named disposable that was shut down while qubesd restarted" contradicts the request from the preloaded disposable in the fold. Accepted. The sentence is gone. The visible text now claims one tested case, in the summary ("I tested this with `systemctl restart qubesd`, and the named disposable reached a web server outside Qubes OS on its next start."), and one untested trigger, the reboot ("A reboot restarts qubesd too, so it will probably have the same effect. I didn't test a reboot."). The preloaded disposables are now described where the trace shows them, in the paragraph that introduces the fold, as observations only: "The trace also shows two preloaded disposables that stayed paused across the restart. They listed `accept` afterwards, but sys-firewall kept their `drop` rule. A request from one of them didn't reach the server."

N1. "A default installation sets no firewall rules on disposable templates" mixes no custom rules with no rules. Accepted, your wording, joined into one sentence and moved to the end of Brief summary (Opus N2): "Disposable templates allow all traffic by default, so only users who restrict traffic on a disposable template are affected."

N2. "I tested a named disposable whose disposable template had `drop` as its only rule" repeats the precondition. Accepted: the sentence is gone; sentence 1 carries the precondition and the test sentence names the disposable (Gemini N2).

N3. "so they will probably get `accept` then": ambiguous "they", and an inference beside an observation. Accepted in a different way: the prediction about the preloaded disposables is dropped, with "I didn't restart sys-firewall". The issue only needs what was observed about them; the visible text keeps one untested item (the reboot), which is what Opus N1 asked for under D6 check 5, and nothing about the preloaded disposables is now claimed beyond the trace.

N4-N7 (release, steps, Expected and Actual, cause, workaround, fold, title, disclosure): kept. The restore qualification stays, reworded for Opus N4 (see there).

## ai-gateway/gemini/gemini-4-neon

B1. Same contradiction as GPT B1. Accepted, same change.

N1. Pronoun "they" in the preloaded paragraph. Resolved by dropping the prediction (GPT N3); the fold paragraph names "two preloaded disposables" and "sys-firewall" in full.

N2. "I started it": two possible antecedents. Accepted: "I tested this with `systemctl restart qubesd`, and the named disposable reached a web server outside Qubes OS on its next start." The named disposable is the only qube in that sentence and the subject of "reached". ("In my test" was the first wording; the style checker's security-grounds check needs a word such as "tested" for what was shown.)

N3. Step 1 misparse ("`drop` and a named disposable"). Accepted: "Create a disposable template whose only firewall rule is `drop`, and create a named disposable from it. Then list the rules of the disposable and the files of both qubes:"

## anthropic/claude-opus-5-5

N1. Four untested items in Additional information. Accepted: one remains visible (the reboot). The preloaded disposables keep only their observations, beside the fold that shows them (GPT B1). The restore test's limit stays in the Fix paragraph, because the title names "backup" and that run is the only observation the body has for it (round 3, Fable N7).

N2. "How common" belongs in the first lines. Accepted: it is the last sentence of Brief summary, in GPT's wording (GPT N1), and it is gone from Additional information.

N3. Possessive and noun stack in summary sentence 1. Accepted: "even when the user gave its disposable template a firewall rule that drops everything".

N4. "In its restore test on the stock package". Accepted in short sentences, so no "its" is left to resolve and no subject is heavy (the checker flagged "the backup and restore test in that PR" under S2): "Fix: QubesOS/qubes-core-admin#1000. That PR also tests a backup and restore. On the stock package, the restored named disposable still listed `drop` but had no `firewall.xml`. That test didn't check network access."

N5. The linked full trace (d99ad3f) still carries lab vocabulary. Out of scope for this text: a lane can't publish to the tracker, and other posts link the same commit. Recorded in SUMMARY.md as a tracker item for the orchestrator (publish a scrubbed copy of trace 10 at a new path, then switch this link). The fold itself is clean (your diff, and `build_body.py`'s check for lab words).

N6, N7. Facts checked, title. Kept; the title stays under the brief.

style-check (wrapper with spaCy) --kind issue on the rebuilt body: exit 0. WARN title prefix (brief: title unchanged); WARN S6 on the `Models used:` line (a trailer of fixed form that names every model). [low] S3 on "are affected" read and kept: "only users who restrict traffic" is the topic of that sentence.
