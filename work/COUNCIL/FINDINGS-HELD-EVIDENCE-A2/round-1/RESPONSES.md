# Responses, council FINDINGS-HELD-EVIDENCE-A2 round 1 (prose, author anthropic/claude-opus-5-5)

Critic and reader: openai/gpt-6.3-astra for all four texts. Result: clean (every reader restated the page).
The final texts take the cut texts as the base. Where a cut is adjusted or a fact restored, the reason is given.
Points from the readers that change the text are answered at the end of each section.

## held-findings-evidence-2026-12-12.md (17 cuts)

1. Lead without the date: accepted; the reader's point 5 also changed "is a security issue" to "showed a security impact".
2. "documented behaviour": superseded. The new lead says five are small bugs and U8-03 is documented design apart from a hang.
3. Delete "This page gives each finding its evidence...": accepted (the text isn't its own subject, D0 T6).
4. "Four audits covered these areas": adjusted to "The findings come from four audits: ...". "These areas" had no antecedent.
5. "The verdicts include the verifier's corrections": adjusted. The brief requires saying that the verifier's verdict wins,
   so the text reads "Where the verifier corrected the finder, its verdict stands, and the corrections are listed below."
6. Active tag sentence: accepted.
7. "prioritise user reports": adjusted to "put problems that users report before bugs found by analysis" (US spelling, same request).
8. Delete the --verify-only explanation: adjusted. The command name moved into the next sentence, which otherwise names no command.
9. Drop "outside Qubes": accepted (the terms paragraph defines a harness).
10. Shorter reviewer sentence: accepted, with "of the run" kept so the mismatch is between the log and its own run.
11. "neither published nor used here": accepted.
12. "No later commit touched the backup code": accepted; the version table keeps e0746d6f.
13. Working data inventory: adjusted to name the finder, the verifier and the submission reviewer without possessive chains.
14. Delete the main sentence for qubes-dist-upgrade: accepted (version table).
15. "U8 reported two bugs": accepted ("in it" kept).
16. "corrected the finder's patch": accepted as "corrected the patch of the finder".
17. Shorter table 2 sentence: accepted.

Reader point 5: "none is a security issue" overstated the evidence: fixed ("showed a security impact"). The count of four bugs
didn't match five bug:low rows: fixed (five bugs; U8-03 is documented design apart from a hang). Why the hang is classed with
documented design: fixed; the table and lead now separate the symlink part (documented design) from the hang (same kind as
the open qubes-issues#11401). Reader point 6, skimmable sentences: "The submission reviewer also found the patch larger than
a maintainer would want." deleted; "The terms follow the coverage page." merged into "As on the coverage page, ..."; the model
sentences stay (disclosure rule).

## harden-network-interfaces-ipv6-limits.md (10 cuts)

1. Lead naming the service and limits: rejected in this form. It moved the point ("doesn't apply") out of the first sentence and
   made the first sentence name code (style-check lead rule). Kept a plain first sentence and merged the next two into one.
2. "remains a bug:low finding in the tracker only": accepted.
3. Rerun versus verification: adjusted after reader point 5 asked what it means: "No verifier reviewed the finding or its patch.
   A later audit reran the check on bare metal and saw the same values."
4. Shorter filter sentence: adjusted to one identifier ("through prefix filters that match only per-interface IPv4 and IPv6
   entries"), as `conf` and `neigh` pushed the sentence over the identifier limit.
5. Provenance of net-run.log in one sentence: accepted.
6. Fedora runs and the report: adjusted. The link target is the work mirror README, so the text says "the finder's report, in the
   audit's working data" instead of labelling that link "report".
7. Container test sentence: accepted.
8. Namespace sentence: accepted.
9. 14 December sentence: accepted.
10. Delete the patch from the file list: accepted (the patch section links it).

Reader point 5 also asks whether a system-wide limit belongs in a per-interface service, and for a live test with the package:
both are already under "The patch" and "Not tested"; no change.

## preload-keeps-old-features.md (19 cuts)

1 to 9: accepted, with "their disposable template" kept in cut 2 so "template" has its referent, and "the tested patch" in cut 3.
10. Heading "Why the patch was rejected": accepted.
11 to 15: accepted.
16. "[verdict record][work]": adjusted; the link is the work mirror README, so the text says the verdict record is in the
    audit's working data.
17 to 19: accepted ("the policy" kept in 19).

Reader point 5 asks whether a feature change alone and a default_dispvm change alone each reproduce it: not tested, now listed
under "Not tested". The other two points (verdict record, a narrower fix for Whonix and menus) are already stated.

## initialize-home-chown-and-nautilus-recent.md (18 cuts)

1. Lead: adjusted to "Both bugs are in qubes-core-agent-linux and stay in the tracker as bug:low records." The cut began with
   "Both ... bugs" before the bugs were named.
2 to 5: accepted ("the Recent view" kept in 3).
6 to 12: accepted.
13. Accepted as "only the Recent view on GNOME templates".
14 to 18: accepted.

Reader point 5: "leave symlinks alone" was wrong, since the table shows the patch changes the symlink and not its target:
fixed ("so they change the symlink itself and not its target"). Reader point 4, reasons for the xargs and `--` changes: added
(xargs skips the call when there is nothing to change; `--` keeps a name that starts with a dash from being read as an option).
