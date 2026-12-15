# DOCS-PAGES-R4-2 round 4: responses

Writer of the changes: Claude Opus 5.5 (writer gate of 15 Dec; Fable 5.2 and Fable 5.1 unavailable). Every point was checked against the page and the source it names before the change. All changes are in the combined docs.patch.

Valid critique: GPT 6.3 Astra, 9 blocking and 6 non-blocking points. Gemini 4 Neon and Gemini 4 Carbon timed out.

## Blocking

1. trace49 lines 3 and 25, "The command runs as that user". Accepted. Trace 49 lines 78-79 and 172-173 record what the agent would start ("would start as its own account ... handler user field ... qrexec-wrapper runs the local command as that user"), and Wine runs everything as one user (line 33). Fixed: the lead says the pipe server takes the account from the client's request. The table row says the agent hands that account to `qrexec-wrapper`, which runs the command as it in a real install, and that with the diffs it uses the client's own account.
2. reproducers/README.md line 18, "built with -Werror and checked live". Accepted. Fixed: "For the current patches and the tests recorded for each, use ../patches/verified/README.md."
3. Line 172, W2_POINTER_MATCHES attributed to the draft patch. Accepted. Advisory 01 says the draft 01 patch was never built and leaks a reference on resume, and that the live count of 0 in Trace 34 comes from 11315-linux-xen-blkback-events-uaf.patch. Fixed: the draft is named as a draft, the verified replacement is linked, and the 0 is attributed to it with a link to Trace 34.
4. Line 324, "are left out of backups". Accepted. test_invariants.py lines 147-168 show the named disposable included in the backup with `firewall.xml` omitted. Fixed: "The backup of the named disposable leaves out its firewall rules."
5. Lines 348-354, "all 5 assertions about the bugs fail". Accepted. The third-pass 03 patch is marked "WITHDRAWN — NOT A PATCH; DO NOT APPLY", partly because it changes device behavior that #11323 found intended. Fixed: the result is attributed to the historical patch, the three checks a fix of the real bugs makes pass are listed, and the two device changes are described as not part of any current fix.
6. Line 403, "ip is no longer cloned into a duplicate". Accepted. Trace 55 lines 146-179 show the clone keeps 10.137.0.233, and the start of the clone is refused while the original runs. Fixed: the historical patch and the submitted fix are described separately, with a link to Trace 55.
7. Lines 645 and 693, h02 as current and "@dispvm source tokens match disposables". Accepted. Advisory 20 line 13 supersedes the older combined patches, and line 18 withdraws the H02-03 part. Fixed: h02 is marked superseded, qubes-core-qrexec#263 is named as the current RemoteVM fix, and the five-check paragraph is labelled as the behavior of the historical combined patch.
8. audit/README.md line 31, "HIGH reduced to MEDIUM". Accepted. Advisory 09 says "LOW. Earlier HIGH and MEDIUM labels were reduced by review." Fixed: "HIGH and MEDIUM reduced to LOW." The same check found the firewall row stale as well: phase2/vpn-netvm-leaks.md rated the firewall stop claim (F1) HIGH, and advisory 05 is now LOW, so that row now says "Firewall claim reduced from HIGH to LOW."
9. title-suffix line 3, "Every issue and pull request ... ends its title with a short tag". Accepted. 33 items in docs/submissions.md (list of 15 Dec 12:52 UTC) carry no tag. Fixed: "Issues and pull requests from this audit end their titles with a short tag ... Some older items have no tag."

## Non-blocking

1. Coverage ledger lead. Accepted: it now starts with "All 109 components in the Qubes OS R4.3 builder configuration are audited", and the definition of "audited" stays at line 18.
2. title-suffix line 45. Accepted: "It never checks out the code of the pull request".
3. reproducers/README.md lines 701 and 795. Accepted: "Most findings here are rated Low ... Only the ClientPIN forwarding is rated Medium, in the narrow configuration that advisory 25 describes". The count is now "the 76 advisories of the first run" (the lane-27 record has the 83 of the later graph check, and the PC-control page says so).
4. Glossary terms on the reproducers index. Accepted: "hidden qube", "New qubes", "standalone qube", "while a qube is being restored", "starting qubes". The case labels C1, C3 and C2B are now named once as the labels of the recorded output.
5. CORRECTIONS.md. Accepted: the sentence about the page itself is gone, "W1" is replaced by the claim it stood for (the anchors stay), the "supportable statement" sentence now says what the test showed, and "demonstrator" is gone. The retractions are unchanged.
6. Advisory link names on the trace 48, 49 and 50 pages. Accepted: descriptive link text, the same targets. The trace 50 sentence that repeated the 8/8 result of the lead is removed.
