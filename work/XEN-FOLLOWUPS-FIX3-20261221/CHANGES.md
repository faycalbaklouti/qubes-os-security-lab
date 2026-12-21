# XEN-FOLLOWUPS-FIX3-20261221: changes

Every change is in the sandbox copy of `xenwave_prompts.py` (/srv/lanes/xenwave/orchestrator/followups-fix3/ledger/ on
aws2): 10 lines added, 4 removed. No template changed, and `lane_queue.py`, the queues and the state files are as in
ORIG. PATCH.diff is `diff -ru ORIG ledger`; applied to a copy of ORIG with `patch -p1`, it gives the sandbox file byte
for byte. The command lines (`finders`, `verifier`, `lab`, `followups [--dry-run]`), the function names, the default
hosts and paths, the earlier fixes and the lab lanes on Gemini 4 Neon stay as they were.

**1. A negated "one go" in SPOTCHECK.tsv counted as a one-go ledger (blocking).** XV-R03 took extra samples although
its three redo lanes' ledgers were "not in one go by the brief's test", and said so in each extra row. The second
round's code counted those three lanes as one-go. An ONEGO row now counts only when `ONE_GO_RE` matches its reason and
the new `NEGATED_ONE_GO_RE` doesn't. That regex matches "not", "never" or a word ending in "n't" at most three words
before "one go", with only spaces between: "not in one go", "not written in one go", "wasn't written in one go".

The review's example regex looks for a negation anywhere before "one go", up to the next `,` `;` `:` `.` or newline.
On the 254 live ONEGO rows both rules leave out the same 9 rows (TESTS.md). The difference is in true notes: the CC
template has verifiers add "ledger written in one go" to their own analysis, which often says "not". 18 of the 245
true live rows have an earlier negation and are kept by the review's rule only because a `;` or `.` comes first. A
note such as "The index is not guest-controlled (ledger written in one go)" would be dropped by it and is kept by the
new rule. Like the review's rule, the new one misses a negation farther away or set off by punctuation ("not, by the
brief's test, in one go"); no live row has one.

The comment above the SPOTCHECK.tsv read in FOLLOWUP_SCRIPT now says that followups checks the row's lane and its
reason. The awk line is unchanged.

REDO rows keep `ONE_GO_RE` alone. The brief asked for the review's change or a smaller one, none of the 93 live one-go
REDO rows is negated, and the CC template writes one-go ledgers into SPOTCHECK.tsv only. SUMMARY.md lists it as a
follow-up.

**2. ONEGO rows weren't checked for a known finder lane (non-blocking).** As for a REDO row, an ONEGO row whose lane
column is not the finder lane of a chunk in the chunk list is now left out, with
`FOLLOWUP-WARNING <verifier>: SPOTCHECK.tsv names '<lane>', which is no finder lane of a known chunk` on stderr. That
covers both of the review's cases, a 5-column `#` comment line and a malformed lane id. No live row is affected.

**3. `finders` read the chunks file with a bare `open()` (non-blocking).** `main()` now reads it with
`pathlib.Path(argv[1]).read_text(encoding='utf-8').splitlines()[1:]`, the way `followups()` reads the same file, so
the file is closed right away. The output is the same for every chunk (TESTS.md).
