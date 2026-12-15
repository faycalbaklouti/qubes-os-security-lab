# Responses to council round 4 (prose), DOCS-PROOFS-04

Author: Claude Opus 5.5. Valid critiques: GPT 6.3 Astra (4 blocking, 7 non-blocking) and Gemini 4 Carbon (0 blocking, 8 non-blocking). Gemini 4 Neon wrote a review that the tool did not count (no VERDICT line); its points are answered too. Every point is answered.

## GPT 6.3 Astra, blocking

1. hvm-stubdom-netvm-change, "The netvm is changed with `qvm-prefs <qube> netvm`." **Accepted.** That command without a value reads the property. The sentence now reads: "It happens when `qvm-prefs <qube> netvm` is set to a new value, as in steps 1 and 2 above." The span of the base stays, with its meaning right.
2. features-request-limit, the boundary checks. **Accepted.** The base had "normal" for the concurrent `admin.vm.List` latency in that row. The page now says, under the boundary table: "Concurrent `admin.vm.List` calls from dom0 had normal latency during these checks."
3. pci-live-detach, "No user has reported the problem either". **Accepted.** Back to the base's claim: "We also found no user report of the problem, so it is published here only."
4. expire-on-resume, "The qube gets no more network time than the user granted." **Accepted. This corrects a claim of the base**, which the page's own run 3 contradicts (187.4 s left at the suspend; the rule left nftables 217.0 s after the wake-up). The paragraph now says that the stock timer resumes with the time the rule had left, so the qube gets the rest of that time after the wake-up while dom0 shows the rule as ended, and that the firewall qube can take longer to apply the removal, with the run-3 numbers.

## GPT 6.3 Astra, non-blocking

- features-request-events lead: accepted, "After the test qube restarted, `qvm-start-daemon` no longer logged "Starting GUI" for it."
- 1014 lead: accepted, "At the merge base of the pull request, `main` also assigned it `guivm-dom0` and `audiovm-dom0`."
- 1015 ping command: accepted, "In short form, the ping command is `qvm-run --dispvm=<template> ping`. The full command is in logs/sadmin.sh."
- backup-target-vm-hang "hangs forever": accepted, now "hangs"; the table keeps what was seen (killed by `timeout 60`, pending until the target was killed).
- hvm v2 and v1 capture sentence: accepted, "Each capture starts once the step before it has finished" and the same on the first-version page.
- Model lines: accepted. Every Fable-drafted page now says "rewrite by Claude Fable 5.2, edits by Claude Opus 5.5", and every page lists only the reviews that completed: "review by GPT 6.3 Astra and Gemini 4 Carbon". Gemini 4 Neon produced no valid review in rounds 2 to 4, so it is not listed.
- Out-of-date contact sheet: accepted. Round 5 gets a contact sheet rendered from the reviewed revision.

## Gemini 4 Carbon, non-blocking

1. Model lines of 1015, 997, backup-target-vm-hang, empty-payload-set, 704: accepted, see above.
2. expire-on-resume, the `SuspendPost` journal: accepted. The sentence now says it comes from the run with the long rule list on the same test system, and the link label shows the run folder.
3. `of` chains: accepted on all three: expire-on-resume ("the second test system's CPU use after a wake-up, as its host saw it"), hvm v2 ("the stubdomain of test-hvmpv has an empty `device/vif`"), backup-target-vm-hang (two sentences, one possessive).
4. expire-on-resume run labels: accepted. The table, the run list and the key-line headings all say "1. Stock", "2. Fix", "3. Stock again" (or "Run 1, stock", "Run 2, with the fix", "Run 3, stock again").
5. qmemman-balance-guards list: accepted. All three items now report the harness results in the past tense, and the code expressions are in parentheses instead of "that is" clauses.
6. 1016 lead: accepted, "When the clock qube never answered 30 callers, 24 `qrexec-client` processes stayed in dom0."
7. Code spans on 1014, 1015 and empty-payload-set: accepted, also on the same package sentence of 1017.
8. 1017 legend and backup-target-vm-hang `[log]` labels: the second accepted (the Files list now names `unit/` with the unit and lint logs). The first rejected: with the literal answers in the cells the three-column table no longer fits the 390 px view (the round-1 decision put them in the legend for that reason), and the legend is two short sentences under the table.

## Gemini 4 Neon (not counted by the tool)

- Model lines: accepted, see above.
- Run labels on expire-on-resume: accepted, see Carbon 4.
- Fronted frames in four leads: accepted. expire-on-resume, zfs-remove-empty-parent and 704 now start with their main clause. protect-backup-restore-tags now states the stock behavior in the present tense without the "Before this change" frame.
- "of that kind" on features-request-limit: accepted, now "0 `supported-rpc.*` entries". The not-tested sentences of that page stay; their facts are the base's.
- Long subjects in five leads (S2): rejected. Each subject is the object the page is about ("A running HVM whose guest has no Xen PV network driver"); moving its condition after the verb would separate the condition from the claim it limits.
- Three to five identifiers per sentence (W11): accepted for the zfs commit sentence, now a short list. The others name the tests, packages and paths a reader needs to find the evidence.
- British spelling: accepted, "behavior" in prose on all pages; code and verbatim blocks unchanged.
