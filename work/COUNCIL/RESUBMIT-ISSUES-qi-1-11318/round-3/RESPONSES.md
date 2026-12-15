# RESPONSES: RESUBMIT-ISSUES-qi-1-11318, round 3

Author of this revision: anthropic/claude-fable-5-2 (the refusal fallback gave this turn to Fable 5.2; Claude Opus 5.5 wrote the draft and the revisions after rounds 1 and 2). Revised `body.md` is built from `body.src.md` and trace 10 (ranges 2-16, 28-104, 106-251; every rename and shortened path is declared in the text). style-check `--kind issue`: exit 0; WARNs: title prefix (brief: title unchanged) and S6 on the `Models used:` line, a trailer of fixed form.

Checked for this round on the lab host's upstream clone of qubes-core-admin: `v4.3.53` is commit `16d5a7333423497c0dcfd4ced50a69e958b0743b`; at that commit `qubes/vm/dispvm.py` line 397 is `self.firewall.clone(template.firewall)`, `qubes/vm/mix/net.py` lines 746-758 are `on_domain_qdb_create`, which reloads the firewall of every connected qube with `is_running()`, and `qubes/backup.py` lines 433-435 back up `firewall.xml` only when it exists.

## openai/gpt-6.3-astra

B1. The fold omits the network test of the preloaded disposable while the text predicts what will happen to it. Accepted, the first of your two fixes. The text now gives the observation ("A request from one of them didn't reach the server."), says what was not done ("I didn't restart sys-firewall.") and keeps the prediction as an inference with `probably` and its code link. The fold now runs without a cut from trace line 106 to 251, so it carries the request from the preloaded disposable (lines 182-198) and the two result lines after it. The temporary file `/tmp/lab1-dispfw-preload.out` appears as `/tmp/dispfw-preload.out`; the text declares it ("In the trace I also shortened two file paths").

N1. Two events in one summary sentence. Accepted, your wording: "After the restart, the disposable lists the default `accept` rule instead of the rules it copied from its disposable template. Its net qube applies that rule when the disposable next starts."

N2. Summary sentence 3. Accepted: "I tested a named disposable whose disposable template had `drop` as its only rule. After `systemctl restart qubesd`, I started it, and it reached a web server outside Qubes OS." The disposable stays the subject of "reached": in your version "I ... reached a web server" would make the tester the one who got out.

N3. "It never saves them to `firewall.xml` afterwards". Accepted: "and it doesn't save them when it creates the directory". The `qvm-backup` clause is gone (Fable N7).

N4. "The server received only the request sent after the restart." Accepted: "Of the two requests from the named disposable, only the one sent after the restart reached the server."

N5. Two references to the PR. Accepted: one paragraph, "Fix: QubesOS/qubes-core-admin#1000. In its restore test on the stock package, the restored disposable still listed `drop` but had no `firewall.xml`. That test didn't check network access."

N6. Workaround sentence. Accepted in the shorter form the other two critics asked for: "Workaround: set the rules on the named disposable itself with `qvm-firewall`. The end of the trace shows that they then survive a qubesd restart."

N7-N10. Release, steps, Expected, classification, trace selection, attribution, editing hygiene. Kept as they are.

## ai-gateway/gemini/gemini-4-neon

N1. Summary sentence 3: person shift, colon, precondition inside the test sentence. Accepted. The precondition is in sentence 1 with the user as its agent ("even when the user has set its disposable template's firewall rules to drop everything"); the test is two first-person sentences in plain finite syntax (GPT N2).

N2. "I tested only a qubesd restart ..." beside the preloaded disposables; eight-word subject; three clauses. Accepted: "I tested network access only for a named disposable that was shut down while qubesd restarted." The preloaded case is now four short sentences with the subject "Two preloaded disposables".

N3. Cause sentence: three clauses, `It`, no permalink for the cause. Accepted: two sentences, and the cause has its permalink (dispvm.py line 397 at v4.3.53, checked as above).

N4. The edit declaration covers only the fold. Accepted: "In the output above and in the trace, I changed the qube names to those of the steps. In the trace I also shortened two file paths and wrote `server` for the machine outside Qubes OS."

N5. Step 1 has no directory listing. Accepted: step 1 ends with the traced command `ls -la /var/lib/qubes/appvms/fw-dvm/ /var/lib/qubes/appvms/fw-named/` (trace line 77 after the renames), and its lead-in says so.

N6. Workaround narrates the end of the trace. Accepted (see GPT N6).

## anthropic/claude-fable-5-2

N1. Title contradicts the body; prefix; length; Gemini wrote it; `:high`. Not changed here: the brief allows a title change only where the kind tag changed. Recorded for the orchestrator in the lane SUMMARY.md with your proposed title and the request to re-judge the priority.

N2. Summary sentence 3. Accepted (see GPT N2); "`drop` as its only rule" is yours.

N3. "How common" only implied. Accepted: "A default installation sets no firewall rules on disposable templates, so only users who add such rules are affected." Round 1 left this out for lack of evidence; I checked it now in source: the default salt states that create the qubes (qubes-mgmt-salt-dom0-virtual-machines at `e0836d5`, every `.sls`, `.top` and `.jinja` file) set no firewall rule on any qube, and without a `firewall.xml` qubesd loads the single rule `accept` (`qubes/firewall.py`, `load_defaults`, at v4.3.53). A disposable that copies those defaults has nothing to lose.

N4. Actual: "never" clashes with "After the restart". Accepted, your wording.

N5. Control request also reached the server. Accepted (see GPT N4).

N6. Preloaded disposables: subject, colon, missing measured result. Accepted (see GPT B1, Gemini N2).

N7. `qvm-backup` clause raises a question the text doesn't answer. Accepted: the clause is gone. The restore paragraph stays while the title names "backup": it is the only observation the body has for that trigger.

N8. One cause permalink. Accepted (see Gemini N3).

N9. Workaround names no command. Accepted (see GPT N6).

N10. "Proposed fix, with its own before and after tests:". Accepted: "Fix: QubesOS/qubes-core-admin#1000."

Agreed decisions, facts checked, trade-offs: kept. The model line now names both writers: "text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Neon)".
