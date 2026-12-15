# Round 3 (prose) responses, REV-999-BODY

Critics: GPT 6.3 Astra (1 blocking), Gemini 4 Neon (0 blocking, ready), Claude Fable 5.2 (1 blocking). Fable checked the
body against the proof lane's current folder, which REV-999-PROOF had changed after this lane's copy (new README,
`logs/unit/full-suite-failure-reasons.txt`, `logs/live/journal-traceback-2-after-patched.txt`, `logs/probe-revision.txt`;
every log the folds quote is byte-identical in both copies). The body is now built from that folder, and round 4
gets its README.

## Blocking points

1. Fable B1, unit fold "The 50 tests that fail on both need loop devices and btrfs" contradicts the proof folder.
   **Fixed:** the fold now quotes `full-suite-failure-reasons.txt` in full under "The same 50 storage tests fail or
   error in both runs, none of them on the firewall. They never ran: on main the container had no mkfs tools, with the
   commit their test directories already existed, and both lack one helper". The file is in the fold's raw-log links.
   Checked: the 50 IDs are 42 storage_reflink, 4 storage_file and 4 app.py pool tests, and none mentions the firewall
   or `vm/mix/net`. Every other authored `#` line and every visible number was checked against the new README: 0.02 s
   and 0.09 s, 8 s, 3 of 3, 0 of 3, 10 minutes, the restart on update (now linked to the spec line there), the two
   context conflicts, five failing tests of which four are new.
2. GPT B1, the regression checks had results but no commands. **Fixed:** the first fold now opens with how the runs were
   made (run.sh as root in dom0 for the three runs and the swaps, then hold.sh), the test bed with its exact
   `qvm-create`, `qvm-service` and nft counter commands, the label "Commands for cases A and B", and the commands of
   checks 1 to 5 and of hold.sh. To stay under GitHub's 65,536 characters, the unit fold drops only pytest's warnings
   summary (marked where cut) and quotes release43.txt by link instead of in full; nothing else is cut.

## Non-blocking points

- Neon: "It also skips" anaphora. Fixed: "The timer callback also skips a qube removed in the meantime instead of failing
  with a traceback."
- Neon: "as well" had no referent. Fixed: "Saving now drops expired rules from `self.rules`, not only from the file."
- Neon: "none of three pings" could read as three in total. Fixed: "none of the three pings passed in either case".
- Neon, GPT, Fable: the reply's question. Fixed with Fable's wording, close to Marek's: "Should `_expire_rules()`
  instead remove the expired rules and return the next expiry to its callers, as you suggested?"
- Fable: the helper sentence. Fixed: "One helper, `_schedule_expire_rules()`, finds the next expiry and starts the
  timer. Loading, cloning and saving call it, so saving walks the rules twice."
- Neon: model-line warning. Kept as one line (D2.1); the sentence is in NOTES.md, and the text-review list matches the
  council summaries (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2).
- Fable: the After fold's Traceback. Fixed: "The run's one Traceback is not from qubesd: qvm-appmenus for test-bad lost
  its connection when the script restarted qubesd (journal-traceback-2-after-patched.txt)", with that file linked.
- Fable: the proof README now says "finding by an unrecorded model"; the body says Gemini 4 Carbon. Kept: the current
  RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB, 15:40 UTC) records the finding from the transcript of the 1 Dec audit
  session, all 43 messages `gemini/gemini-4-carbon`. Flagged in SUMMARY.md so the judge makes the two agree.
- Fable, GPT: "The stock `qubes-core-dom0` 4.3.53 still applied the rule" gives the package agency. Fixed: "With the
  stock `qubes-core-dom0` 4.3.53, the net qube still applied the rule ...".
- Fable: "allow rule" versus `qvm-firewall`'s "accept". Fixed: "an expired accept rule".
- Fable: a sentence opening with "4.3" after a parenthesis. Fixed: "Release 4.3 needs the fix too".
- Fable: the `test_006_auto_expire_rules` sentence repeats the commit message (optional cut). Kept: C4.3 asks the
  description to say when an existing test changes.
- GPT: "The restart case needs qubesd to restart while the rule is pending" repeats paragraph 1. Fixed: "Updating
  `qubes-core-dom0` restarts qubesd." The proof README links the spec line.
- Fable: the critic's environment had no spaCy. This lane's checks ran with the detectors (`/root/venv-style`); their
  output is in `style-check-*.txt`.
- Fable: `firewall:` prefix. Answered in REV-999-DEDUP NOTES.md; the title stays the commit subject plus the tag.
- Fable, GPT: size. 61,670 characters with a 40-character commit permalink.
- GPT and Fable listed decisions to keep (plain paragraphs, title, `Fixes` line, one untested item, the reply in the
  review thread, none in the `domain-load` thread): kept.
