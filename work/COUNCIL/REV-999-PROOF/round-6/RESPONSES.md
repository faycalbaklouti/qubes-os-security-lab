# REV-999-PROOF round 6: answers (author Claude Fable 5.2)

Artifact: README.md of the proof folder for QubesOS/qubes-core-admin#999, the round 5 text (clean) with the accepted
non-blocking changes of round 5. One blocking point, which all three critics raised (two of them as non-blocking).

## ai-gateway/gemini/gemini-4-neon

Blocking
1. "loads the firewall of each qube when it starts" (paragraph 2 and check 5): "it" can be the qube, and check 3
   shows that a qube already gets its rules when the qube starts. Fixed, with qubesd named in the clause about
   starting: "With the fix, qubesd starts the timer in both places. When qubesd starts, it now also loads every
   qube's firewall." and, in check 5, "With the fix, when qubesd starts, it loads every qube's firewall. So such a
   file must not keep qubesd from starting." This is what the commit message says ("load the firewall on
   domain-load") and what check 5 logs (the warning for `test-bad` right after the qubesd restart).

Non-blocking
- "makes the three runs" (light verb). Fixed: "`run.sh` creates the test qubes and runs the checks three times: with
  the stock package, with the patched package and with the stock package again. It installs the patched package in
  dom0 for the second run and puts the stock package back afterwards."
- Check 4, the relative clause after `test-gone`. Fixed: "All three came from timers of `test-gone`. Each timer
  tried to save into the directory of that qube, which was gone."

## openai/gpt-6.3-astra (no blocking point)

- "when it starts". Fixed, see above.
- "that query loads the firewall on the stock package and on the patched one" says more than the code does once
  qubesd has loaded the firewall at start. Accepted: "Going by the code, that query loads the firewall if qubesd
  hasn't loaded it yet, on either package."
- `release43.txt` "has only the test counts, the results and the names of failing tests", but it also has the
  revision lines and the clean-tree checks. Accepted: "keeps the test summaries and the names of failing tests, not
  the full output." (`release43.sh` filters the runner's output with
  `grep -E '^(FAIL|ERROR): |^Ran |^OK|^FAILED'`.)
- The five "retain" points. Nothing to change; all of it is kept.

## anthropic/claude-opus-5-5 (no blocking point)

- "when it starts". Fixed, see above.
- Model line, "text by Claude Fable 5.2" on a day when Fable 5.2 access is constrained. Checked in the transcript of
  the session that made the changes of 15 Dec (`out.jsonl` on the lane host): all of its assistant messages are
  `anthropic/claude-fable-5-2`, and every edit of README.md and traces.md is in one of them. The line stays.
- "makes the three runs", and the 10-minute run is not one of the three. Fixed, see above; the `hold.sh` sentence
  follows directly.
- Check 4, an optional sentence that ties the three errors to the `firewall save error` lines. Not added: the
  paragraph after the list already sends the reader to the two journal excerpts, where each callback error follows
  such a line with a path under `test-gone`.

## After this round

Changed in README.md, in six places: paragraph 2, "Reproduce", checks 4 and 5, one item of "Not covered" and the
`release43.txt` example. traces.md is unchanged since round 6. Mechanical checks after the edits: style-check 0 FAIL
and 1 WARN (the accepted S6 on the model line) for both pages, render check 0 errors and 0 warnings, the 52 logs,
scripts and patches unchanged by checksum. Round 7 checks this text.
