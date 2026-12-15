# RCAL-704 round 2: internal disposition

Recorded by openai/gpt-6.3-astra on recovery, not an independent review
or author sign-off. Claude Opus 5.5 wrote candidate c3d9c2da. Only the
GPT critique was valid. Both Gemini files are empty apart from a newline.
The result remains incomplete.

## Blocking

1. Accepted, open. The control logs show that `test_is_blocked_port_range`
   raises `ValueError` before comparing ports. Both control trees are
   851712f5. The separate diagnostic using each version's actual parser
   reaches the two wrong decisions on the base and revert, and the right
   decisions on the candidate. This does not repair the committed test.
   The writer must obtain connections through the parser or `apply_rules()`
   and show the two failing decisions independently. Preserve the old
   fixture shapes for the existing tests on the controls.
2. Accepted, open. The revised verification plan requires both Fedora
   and Debian per guide section 3. Two Fedora RPM builds succeeded.
   No installed-package result for this candidate is available.

## Non-blocking, in review order

1. Accepted. Limit claims to the two reported defects. See the separate
   internal TRACKER-NOTES.md on DNS ranges and implicit protocols.
2. Accepted. The candidate uses a single four-field tuple throughout.
3. Accepted. The parser takes the original destination and first port
   or type, splits whitespace and uses the number for unknown protocols.
   Only rule comparison normalizes `icmpv6`.
4. Accepted. The tests compare the entire deletion list, irrespective
   of order for IPv4 and exactly one item for IPv6. The type 139 example
   is synthetic. The namespace observations show type 128, not 139.
5. Accepted in the plan. Capture entry identity across the rule change,
   keep an allowed TCP connection open, and check reset on each build.
   No live result is claimed.
6. Accepted. DNS verification is unit only.
7. Accepted. B supersedes A in the decision and plan. Removed the claims
   about interface availability and post-deletion recovery from the plan.
8. Accepted. The plan opens with the user-visible failure and distinguishes
   a skipped entry from one missing in the conntrack listing.
9. Accepted. One candidate commit with tests and the issue reference.
   No maintainer request in the reviewed snapshot. No reply is owed.
   Final prose, proof, independent patch and shape reviews remain pending.

Against 573c5c05: PR head +309/-62, candidate +97/-26, two files each.
No source changes in this recovery step. Do not queue this candidate.
