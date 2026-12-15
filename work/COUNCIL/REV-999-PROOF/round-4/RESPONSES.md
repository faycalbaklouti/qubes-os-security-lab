# REV-999-PROOF round 4: answers (author Claude Fable 5.2)

Artifact: README.md of the proof folder for QubesOS/qubes-core-admin#999. openai/gpt-6.3-astra gave no answer in this
round (critic timeout after 40 minutes on a loaded host), so its critique counts as not done.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. The cause sentence said that stock qubesd loads the rules at start, and left out the start-up loading of the fix.
   Fixed: "On the stock package only saving the rules starts the expiry timer. Loading them from disk after a restart
   doesn't start it, and neither does copying them into a new disposable. The fix starts the timer in both places,
   and it loads the firewall of each qube when qubesd starts." This matches the commit message ("Schedule the timer
   from load() and clone() too, and load the firewall on domain-load") and the logs of check 5 (the stock run logs
   nothing about the broken file at start).
2. `stack-1036.txt` was said to have names of failing tests. Fixed: the example names only `release43.txt`, which
   its script filters for the counts, the results and the `FAIL`/`ERROR` lines.

Non-blocking
- "The script" before it was introduced, and next to the build script. Fixed: "The test script, run.sh, restarted
  qubesd ..." with the link at first mention, and "`run.sh` installed the patched package ...".
- Which backport is compared with main. Fixed: "The final backport adds and removes the same lines as the commit for
  main".
- Link target of the journal summary. Fixed: "The journal summary at the end of 2-after-patched.txt counts one
  `Traceback`."
- Case A and start-up loading. Fixed with a new item under "Not covered": "In case A the script listed the rules of
  `test-work` right after the restart. Going by the code, that query loads the firewall on any version. That the
  patched qubesd loads a firewall without such a query shows live only in check 5, through the warning at start, and
  in the unit tests."
- "The timer probe" on first mention. Fixed: "A timer probe".
- "its tag object". Fixed: "the tag object of that tag, `47acef6a`, which points to commit `16d5a733`".
- Check 3 setup. Fixed: "The script put a rule that drops ICMP before the default accept rule and restarted the
  qube. QubesDB then had both rules again, ...".
- Cases A and B in parallel. Fixed: "In case B, it created the named disposable `test-disp` while `test-dvm` had the
  same two rules, with 150 s instead of 100 s."
- Possessives, file inventory, links. Fixed: "the tests of the commit", "the spec file of the repository"; the
  package-swap log is named with the complete live logs; `release43.txt` and `probe-revision.txt` are links; "run
  after the tests"; the fold 4 summary of traces.md says "four new tests and the changed expiry test".

Mechanical checks after these edits: style-check 0 FAIL (one WARN, the accepted S6 on the model line), render check
0 errors and 0 warnings for README.md and traces.md, the 52 logs, scripts and patches unchanged by checksum.
