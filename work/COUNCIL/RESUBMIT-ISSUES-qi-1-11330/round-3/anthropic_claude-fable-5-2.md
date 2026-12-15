BLOCKING: none

NON-BLOCKING:
- W9, one term per referent: "has an empty entry in its list of values" (Brief summary) against "empty value" in Steps, Expected, Additional information and the proof README. | "The GUI daemon aborts when a cardinal property on its command line lists an empty value."
- D1.5 and S8, new text this round: "A qube can't set it for its own windows, so this isn't a security issue." Its first clause restates the sentence before it in negative form. "Set" is the wrong verb for a command line, and "a qube" also covers the interface qube. This reverses the second clause I proposed in round 2; the split it led to is the new evidence. Maintainers give this reason in one sentence: "It isn't a security issue, since 'domid' xenstore entry comes from a trusted dom0" (core-vchan-xen#34) and "Since the source is dom0, this is not a security fix." (desktop-linux-manager#361), both in PRS.md s.6. It also brings the summary to four sentences against ISSUES.md rule 4. | "Only the interface qube (dom0 by default) builds that command line, so this isn't a security issue."
- `TRACKER_SHA` is a posting condition the checker does not catch: `style-check --kind issue` exits 0 with the token still in the link. | Before the PATCH, the judge replaces the token and confirms three things: the body no longer contains `TRACKER_SHA`, the URL opens logged out, and `run.txt` there equals the fold (1141 bytes, identical to `fold-4.3.20.txt` today).
- Proof README leaves out two facts a maintainer would ask about. `qubes-gui-daemon-4.3.20-1` is in R4.3 `security-testing` and `current-testing` on yum.qubes-os.org, while `current` still has 4.3.18-1. A reader on `current` gets the assertion at `xside.c:4367` (the old body's 4.3.18 trace), not 4421. The workspace rule also asks every proof to state the KSM state. | Add to the README's third paragraph: "The package is the one in security-testing; with 4.3.18-1 from current the assertion is at `xside.c:4367`." Add the KSM state in one clause. The issue body's release line stays as it is (ISSUES.md rule 3, #11086).
- Facts checked this round | No change needed:
  - Tag `v4.3.20` resolves to commit `0542143e`. In `gui-daemon/xside.c` there, line 4397 is `long *value_c`, 4405 is `malloc(nelements * 4)`, 4411 is the `strtok` loop and 4421 is the assertion.
  - Both Actual lines and "exit status 134" are in the fold, and the fold equals `fold-4.3.20.txt` byte for byte.
  - `qvm_start_daemon.py` on `main` adds only `-p _KDE_NET_WM_COLOR_SCHEME=s:...`, a string property.
  - The qubes-doc glossary on `main` has "interface qube" and calls "GUI domain" outdated.
  - PR #191 is open at head `c61820de`, closes this issue, and its after run shows `Invalid cardinal value in -p argument: ''`, which matches Expected.
  - The live issue has 0 comments and the snapshot's `updated_at`; PR #191 has 0 comments and 0 reviews. No quoted sentence exists, so none is changed.
- Decisions maintainers would agree with | Keep:
  - the six template headings only, with `R4.3` plus the package version (ISSUES.md rules 3 and 8);
  - a symptom-only summary with the normal-use limit in the QSB form (SECURITY-WRITING.md s.4, QSB-127 "This does not affect normal usage");
  - two numbered, pasteable `-f` commands (ISSUES.md rule 5, #11042);
  - two verbatim lines in Actual (rule 7; s.2 gives 42% fixed with a code block against 28% without);
  - one cause permalink and the fix link to #191 (rule 8);
  - one fold of the observed run with its raw-log link and no lab vocabulary;
  - the old folds, the ASan claim and the "once listed here" note left out.
- Settled points | Not raised again: the title and its "(title first written by Gemini 4 Argon)" note, and the "Related to" line in gui-daemon#200. Both are with the orchestrator, and there is no new evidence.
- Trade-offs | Maintainers would take a self-contained reproduction over a bare pointer, because the issue carries `needs diagnosis` (ISSUES.md s.2). They would take one reason sentence over two for "not security" (PRS.md s.6). They would take both defects in one issue, as one parser with one fix PR, over a split that leaves #191 closing two issues.

CHOICE: A as amended after rounds 1 and 2: two steps, the two abort lines, one fold with the raw-log link, the cause in two sentences with a permalink, and the PR link. B brings back lab paths, audit IDs and superseded post-fix output. C keeps code names in the summary and the editing notes.

VERDICT: ready after the non-blocking changes
