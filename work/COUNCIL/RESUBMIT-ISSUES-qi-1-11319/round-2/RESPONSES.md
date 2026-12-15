# RESPONSES: RESUBMIT-ISSUES-qi-1-11319, round 2

Author of this revision: anthropic/claude-fable-5-2 (the refusal fallback moved the session back to Fable 5.2 at 19:42 UTC, after Opus 5.5 declined a turn; Opus 5.5 wrote the draft and the round-1 revision). Fable 5.2 was also a critic in rounds 1 and 2, so from round 3 on the Anthropic critic is Claude Opus 5.5 (`--author anthropic/claude-fable-5-2`), and only the OpenAI and Google critics are independent of both writers. The revised text is `ISSUE-qubes-issues-11319/body.md`, built from `body.src.md` plus the same checked excerpt of trace 11 (lines 3-101).

Not a review: `ai-gateway_gemini_gemini-4-neon.md` is one byte again. It counts as not done.

All three critics block on the same sentence. I checked the code they cite at v4.3.53 (16d5a73) on the lab host's clone: `qdb_entries()` skips expired rules (`qubes/firewall.py` L653-L654); `reload_firewall_for_vm()` (`qubes/vm/mix/net.py` L506-L525) runs on `firewall-changed` (L760-L765), on the qube's `domain-pre-spawn` and `domain-start` (L767-L775, L332-L341), on the net qube's `domain-qdb-create` (L746-L758) and on `net-domain-connect` (L657-L661); `admin.vm.firewall.Reload` fires `firewall-changed` without saving (`qubes/api/admin.py` L1821-L1832); `qvm-firewall` has `--reload` (`qubesadmin/tools/qvm_firewall.py` L139).

## openai/gpt-6.3-astra

B1. "The access lasts until the qube's rules are saved again." overstates. Fixed, but not by deleting: a security item states its limit (D4.3), so the sentence now gives the general condition the code shows: "The rule stays there until qubesd next writes the qube's rules to sys-firewall." The tested case (saving) and the untested ones (`--reload`, restart of the qube or of sys-firewall) are in the workaround paragraph, each with its status.

N1. Restart example next to the precondition, manual restart dropped. Accepted: "qubesd restarts when a dom0 update installs a new `qubes-core-dom0`." follows the two sentences on the precondition; the manual restart is only in the steps.

N2. Observation right after the opening grounds. Rejected for the order, accepted for the wording. D4.1 puts the slots in the order attacker, effect and boundary, precondition and how common, what was shown, so the two sentences on the precondition stay before the test. The sentence has no colon now: "I tested a 20-second rule on R4.3 with the stock package, and a ping from the qube still got replies after it had expired." (It keeps "tested" because the checker's security-grounds rule looks for the "what was shown" slot in the summary.)

N3. Prerequisite as an instruction. Accepted: "In dom0, use a running test qube whose net qube is sys-firewall (here `personal`). The commands replace its firewall rules. Replace `<ADDR>` with an address outside Qubes OS that answers ping."

N4. Expected as the observable. Accepted: "sys-firewall has only the drop rule, and the ping fails." ("fails" and not "times out": in the run after the workaround, sys-firewall answered with "Packet filtered".)

N5. Trace sentence. Accepted: "Full run of the steps and the workaround ([raw file](...)):".

N6, N7, N8. Release, headings, title, cause link, fix reference, attribution, no quoted text. Agreed, unchanged.

## anthropic/claude-fable-5-2

B1. Same sentence. Fixed as under GPT B1. Your replacement kept the narrow sentence and added a "probably" sentence; the new sentence is true for every case in the code, and the workaround paragraph says which case was tested: "The same should happen after `qvm-firewall personal --reload` and after a restart of the qube or of sys-firewall, because qubesd writes the rules to sys-firewall then too. I didn't test those."

N1. Title. Not changed: the brief allows a title change only where the kind tag changed. Your suggested title is recorded in SUMMARY.md for the orchestrator, with the note that Gemini 4 Neon wrote the current one.

N2. "its temporary firewall access", "before the expiry". Accepted in part: "after a temporary firewall rule that allowed it has expired, if qubesd restarts before then." Not "full access": the bug covers every rule with `expire=`, not only the Settings option, which the next sentence names with `qvm-firewall`.

N3. Steps intro attachment. Accepted (see GPT N3).

N4. Step 2 window. Accepted: "Restart qubesd within the 20 seconds, then wait until the rule has expired:".

N5. One ping command, two requests. Accepted: "the ping fails", "the ping gets both replies", "the ping failed after that".

N6. Output label. Accepted: "Output of step 3 in my run (qube address 10.137.0.10, `<ADDR>` 10.0.2.2):".

N7. Trace sentence. Accepted (see GPT N5).

N8. Review list from the round record. Accepted: Gemini 4 Neon returned nothing in rounds 1 and 2 and is not named; Gemini 4 Carbon gave a valid round-2 critique and is added.

N9. Checked items. Agreed; the fold is unchanged.

## ai-gateway/gemini/gemini-4-carbon

B1. Same sentence, with the full list of reload paths. Fixed as under GPT B1; your list matches the code (checked above). The summary sentence is in the active voice, which also removes the checker's S3 note on "are saved".

N1. Setup fragment and placeholder. Accepted: the lead-in is three full sentences, and the placeholder is `<ADDR>`, the docs form for a value the reader supplies (DOCS.md s.4), in the intro, step 3 and Actual.

N2. GUI-only grant, subject jumps, test narration. Accepted: sentence 2 names both ways to add such a rule ("the "Allow full access for" option in Qube Settings or with `expire=` in `qvm-firewall`"), sentences 3 and 4 share qubesd as subject ("qubesd restarts ...", "After the restart, it doesn't remove ..."), and the test is one short sentence.

N3. Workaround. Accepted in part. `--reload` is named, but as untested, because only the re-save was run: the claim bar doesn't let an untested command stand as the workaround. The two commands of the run are no longer narrated: "Workaround: change the qube's firewall rules in any way. qubesd then saves them and writes them to sys-firewall without the expired rule. In my run, the ping failed after that (end of the trace)."

N4. Code spans. Accepted, by writing both as plain words: "In dom0, `qvm-firewall` lists only the drop rule, but sys-firewall still has the accept rule" (with both in code spans the checker's W11 counted three identifiers in the sentence).

N5. Review list. Accepted (see Fable N8). The text credit is now "Claude Opus 5.5 and Claude Fable 5.2".

Choice: A amended, unchanged from round 1 (all three critics chose it).
