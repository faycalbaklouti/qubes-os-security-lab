# Responses to council round 3: EXP-U43-ver-qubes-mcp-lead-clone-issue

Writers: the revision after round 3 was started by Claude Fable 5.2. After the model switch at 18:47 UTC Claude Opus 5.5 finished it (the table of calls, the options sentence, the model line) and wrote these responses. Round 4 therefore runs with `--author anthropic/claude-opus-5-5`: GPT 6.3 Astra and Gemini 4 Neon are the independent critics, and Claude Fable 5.2 reviews a text it partly wrote. Critics of round 3: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5.

## openai/gpt-6.3-astra

Blocking
1. The claim assumes a restriction the cited rule doesn't establish. Fixed with an independent project rule. The 1.2.0 changelog (lines 47-50) says a create on a proxy may only use a network the slot may use, "so a proxy never gives the hub a gateway it could not put a qube on directly". The text quotes it and says: "A clone of a lead can give it one." `_clone_network()` states the same rule for clones that land in a project; the text says it holds a hub clone to the worker networks of its project, but only for a clone that lands in one. The closing question now also asks whether the current behaviour is intended, as you suggested.
2. "nothing else" left out DNS. Fixed: "dom0 writes it to allow the model endpoint, DNS for a host name, and nothing else."
3. "starts" claims a runtime observation. Fixed: "inherits", "had `netvm=''`", "the clone has no network".

Non-blocking
1. Title. Kept.
2. The clause that repeated the opening. Removed. Both walkthrough lines are linked (583 and 621).
3. The link between the commands and the run. Fixed differently: the text no longer shows shell one-liners. It shows the calls as the script ran them: the program, its arguments and its input, in a table. That form was run as written, which also answers D3.5.
4. A8 and E2. Fixed: A8 denies the hub the firewall of a qube tagged `qmcp-lead`, and E2 allows the write; both linked.
5. "The third needs a new tag". Fixed: reusing the lead badge would make `qmcp check` flag the clone and give it the lead services, "so it would probably need a tag of its own".
6. The anonymous case. Fixed: "Only the first option also covers a clone of an anonymous project's lead, which the prototype refused. The proof page shows that case, and I don't claim a separate security impact there."
7. Alternatives, question, combined-build note, folds. Kept.
8. Publication gate. As `POSTING.md`.

Choice (ask whether the restriction is intended; option two if it is): the question asks both.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. Wrong causal link for the missing lead badge. Fixed: "A clone never gets a lead badge: `svc_clone` stamps it with at most the member badge of its slot" (services.py 1280-1281), and the proof page quotes the stamp comment in `birth.py` (lines 15-21: "every role and slot badge, so a clone of a lead is no lead"). `_clone_slot()` is now tied to what it does: the clone lands in no project, so `_clone_network()` does not check its network.

Non-blocking
1. README paraphrase and heavy subject. Fixed.
2. Walkthrough link 621. Fixed.
3. "starts". Fixed.
4. Light verb. Fixed: "the test script ran ... three times".
5. "of" chains, "hub agent", passive traffic sentence, mid-clause qualifier. Fixed: one possessive per sentence where it reads better ("the lead's gateway", "the clone's firewall"), "A compromised hub", "I sent no traffic", and the normal-mode clause is gone from the issue (the proof page keeps it).
6. Option 3 cost. Fixed: the lead services are named.
7. Proof folder: index lead sentence and model lines. Fixed: the index opens with a plain sentence, and every page names all three reviewers.

Choice (option two, with the anonymous case decided alongside): the text names the precedent for option two and says that only option one covers the anonymous case.

## anthropic/claude-opus-5-5

Non-blocking
1. Say that both steps are documented on purpose. Fixed: "Each step is documented on its own. Only their combination gets around A8."
2. The README caveat. Fixed: the second paragraph quotes it and says what the clone adds: "network reach beyond the lead's firewall".
3. Paragraph 1 too long. Fixed: the scope sentences are a paragraph of their own.
4. S2 in the README sentence. Fixed.
5. W7 "it". Fixed: "where the hub has no other qube".
6. W12 over-corrected. Fixed where a single possessive reads better.
7. "keep the firewall lock". Fixed: "lock its firewall as A8 locks the lead's".
8. Light verb. Fixed.
9. Expected after the observation, past tense. Fixed.
10. Expected wording. Fixed with your sentence.
11. Version twice. Fixed: paragraph 1 names only the Qubes release.
12. The anonymous case in the options. Fixed, as Astra 6.
13. Prototype folds to the proof page. Not done: the text makes a live claim about the prototype, and the standing rule keeps the trace of every run in the body (one fold per run). Astra asked to keep them in round 3.
14. `TRACKER_SHA`. As `POSTING.md`.

Choice (option two; keep the question): as the text.

## Checks

`style-check.txt`: 0 failures. The one warning is the long `Models used:` line, which the disclosure rule prescribes as one line.
