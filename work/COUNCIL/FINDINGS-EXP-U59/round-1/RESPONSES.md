# FINDINGS-EXP-U59 round 1: responses (author anthropic/claude-opus-5-5)

Critic: openai/gpt-6.3-astra (cut pass and reader). RESULT: clean, 0 open reader points. Artifact: docs-prose.patch (the four prose pages only; the raw logs in docs.patch are verbatim and were not under review).

## Cuts (31)

Audit notes page, docs/audits/exp-u59-2026-12-15.md:
1. DELETE "Everything else it tested held." Accepted: the clean table says it.
2. DELETE "All four bugs stay in this tracker." Accepted: the lead says nothing was sent upstream.
3. REPLACE the two sentences on the known failure cases. Accepted as given.
4. REPLACE the workaround sentences with "A drop-in ... prevents startup if ...". Accepted in a variant: "prevents startup" reads as if the qube wouldn't start, so the text says the drop-in "skips the uplink". Still a cut.
5. REPLACE "The counts of the restarts depend on timing, and these ran with KSM off." Accepted as given.
6. REPLACE the first paragraph of "Corrections to the first run". Partly accepted: "The audit ran twice, with different models." stays, because the page uses "first run" and "second run" and this is the only place that explains them. "Its results stand." stays, because the brief requires the page to say that the verifier's verdict wins.
7. REPLACE the empty-capture sentence. Accepted as given.
8. REPLACE "No fuzzing was part of this audit." with "Fuzzing." Accepted: it is an item under "Not covered".

Minimal-template record:
9. REPLACE the lead sentence on the five failures. Accepted as given.
10. DELETE "The two leaking cases are known and have their own records." Accepted.
11. REPLACE "This record adds the minimal templates and the IPv6 side to them." Accepted as given.
12. REPLACE the KSM sentence with "... with KSM off because restart counts depend on timing." Accepted in a variant: the test machine runs without KSM by policy, not because of this test, so the cause was turned around. Text now: "with KSM off. That matters because restart counts depend on timing."
13. DELETE "The tables of that service are missing from the list of tables." Accepted: the paragraph before the excerpt says so.
14. REPLACE the net-qube sentence. Accepted as given.
15. REPLACE "The DNS queries of the Fedora run didn't leave the net qube." with "Fedora's DNS queries stayed in the net qube." Accepted in a variant: the queries came from a Debian client, not from Fedora. Text now: "In the Fedora run the DNS queries didn't leave the net qube."
16. REPLACE the "Not tested" item on the second run. Accepted as given.

Template comparison README:
17. REPLACE "A later test on bare metal, on 15 December 2026, captured the traffic." Accepted as given.
18. REPLACE the lead of the new section. Accepted in a variant: "The audit" would read as the audit of this page, which is the earlier one, so "A later audit" stays.
19. DELETE "These differences matter most:" Accepted.
20. REPLACE the AppArmor sentence. Accepted as given.

Whonix uplink record:
21. REPLACE the first sentence. Accepted as given.
22. REPLACE "Programs that run in sys-whonix itself ..." Accepted as given.
23. REPLACE the sentence on the one unit that requires the firewall. Accepted as given.
24. DELETE "Upstream knows about the gap." Accepted.
25. REPLACE the pull request search sentence. Accepted as given.
26. DELETE "The last column is the lockdown doing its job." Accepted: the column heading says it.
27. REPLACE the `Requires=` sentences. Accepted in a variant that keeps the two facts apart: "The drop-in omits `Requires=`: Whonix disabled that line in its own attempt after it broke networking on package upgrades."
28. REPLACE the first sentence of "The first run". Accepted, but "first run" stays in place of "first audit", the term the page uses.
29. REPLACE "The second run corrected two points of the first, and its results stand:" with "The second run corrected two claims:". Partly accepted: "claims" replaces "points", and "its results stand" stays because the brief requires it.
30. REPLACE the empty-capture sentence. Accepted as given.
31. REPLACE the description of the run records. Accepted, but "second run" stays in place of "second audit".

## Reader

Answers 1 to 4 restate the lead correctly. Points of answer 5, each fixed in the text:

- "Workstations behind sys-whonix aren't affected" while their Tor check timed out. Fixed: the Whonix record now says the workstations lose their Tor connection but none of their test traffic reached the uplink. The audit notes page already said "stay cut off".
- The categorical claim that nothing outside sys-whonix can cause the failure. Fixed on both pages: breaking `nft` takes root in sys-whonix, its template or dom0, and "no way is known" for a workstation, the upstream net qube or the network to cause it. That is the claim the evidence supports.
- "No security issue" against "no security impact demonstrated". Fixed on the audit notes page: "none of its findings showed a security impact". The Whonix record already says "no security impact shown".
- FeatherPad "opened" the files but never started. Fixed: `qubes-open` "handed" the files to FeatherPad. The next sentences already say that FeatherPad didn't start for lack of a display and that the choice of handler doesn't depend on it.

Answer 6, sentences the reader skimmed:

- "Nothing was sent upstream." Kept: where each finding went is a required fact of the page.
- "The audit continues the audit of ... 14 December 2026." Kept: it links the earlier audit whose inconclusive test this one settles.
- "The last three rows are in ..." Deleted: the clean table has a Record column now.
- "The two templates were installed for this test and removed afterwards." Deleted.
- "The audit ran twice, with different models." Kept, see cut 6.
- "The test qubes had unique names on a test system that other tests share." Deleted on both proof pages; the mapping to role names stays, as the proof rules require.
- "Work directories and the names of test systems were replaced in the same way." Kept: it says what was changed in the raw logs.
- "Written with AI assistance." Kept: the disclosure line always stays.

Answer 7: these are tracker pages, not a pull request, so there is no "Testing and verification" fold. The setup and the untested scope are in their own sections.
