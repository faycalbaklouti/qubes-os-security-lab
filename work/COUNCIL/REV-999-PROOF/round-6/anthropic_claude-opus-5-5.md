BLOCKING: none

NON-BLOCKING:
- Paragraph 2, "and it loads the firewall of each qube when it starts", and check 5, "qubesd loads the firewall of each qube when it starts". The second "it" can be read as "each qube" (W7: the antecedent is unclear). That reading is wrong: the fix adds loading when qubesd starts, and check 3 shows that qubes already get their rules when they start on stock. The round 5 edit brought this in when it moved the agent to qubesd. | In paragraph 2, write "With the fix, qubesd starts the timer in both places, and it loads the firewall of every qube when qubesd starts." In check 5, write "With the fix, qubesd loads the firewall of every qube at its own start, so such a file must not stop it."
- The model line says "text by Claude Fable 5.2". The 11 sentences changed after round 5 were edited on or around 15 Dec. On that date the workspace rule says Fable 5.2 access is constrained and that Fable 5.1 or Opus 5.5 write instead. | Check the transcript model of the session that applied the round 5 changes. If it was not Fable 5.2, add that model, for example "text by Claude Fable 5.2 and Claude Fable 5.1". Make the same change in the identical line in traces.md.
- Reproduce, "`run.sh` creates the test qubes and makes the three runs": "makes" is a light verb (W3), and the 10-minute run is not one of the three. | Write "`run.sh` creates the test qubes and does the three runs; `hold.sh` does the 10-minute run." Or keep the current sentence and move the `hold.sh` sentence right after it.
- Check 4, "All three came from timers of `test-gone`". This part can't be checked from the visible text, because the six printed lines show only one callback error. The text does point to the journal excerpts, which is enough. | Optionally add: "Each one follows a `firewall save error` line with a path under `test-gone`." That ties it to a line the reader can grep for.

CHOICE: n/a. The page offers no options. Option B was kept from earlier rounds. It is still right for a tracker proof page that the PR links, because every caveat (earlier backport revision, probe revision, `current-testing` not run) stays on the one linked page. The trade-off is length against completeness. Maintainers want the PR body short, which D2 and PRS.md section 1 support with a median of 15 words and no folds. They also want the evidence one click away, which is this page's job. So length on this page is acceptable.

I checked these facts against the log excerpts in CONTEXT.md, and all of them match:
- the 97 s restart offset (13:24:51 to 13:26:28)
- first-gone +0.02 s and +0.09 s, with no sample between the last-seen and first-gone times
- the polling windows
- the 3/3 and 0/3 pings, and the matching counter
- the 5 failed and 65 passed against 70 passed, and the nine variants
- coverage of 12/12 and 6/6
- 37/9/4 against 46/4 exception causes
- the v4.3.53 and v4.3.55 results
- the #1036 patch-id
- the control and patched build diffs, and 125 files with `rpm -V` restored
- `current`, `security-testing` and `current-testing` contents
- KSM run=0
- check 1 to check 5 results, and "differ only in checks 4 and 5"

The inferences ("Going by the code", the reboot, Qube Settings, disposables started on demand) are all marked as inferences. Each one also has its reason or a permalink (T7, W4).

VERDICT: ready after the non-blocking changes
