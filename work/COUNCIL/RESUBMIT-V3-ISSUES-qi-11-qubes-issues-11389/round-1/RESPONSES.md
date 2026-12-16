# Responses, round 1 (plan), qubes-issues#11389

BLOCKING
1. Trace mixes two inputs. Accepted. The fold holds only the `!!` command and its two error lines. The empty-field result is on the proof page.
2. Second behaviour (`123456` default). Accepted. The body covers the render failure only. One clause under Additional information says the PR also changes what an empty field gives and explains why there, so a maintainer who reads the PR isn't surprised. The default, its replacement and the limitation about what reaches the interface qube stay in the PR and the proof.

NON-BLOCKING
- Which account Salt reads: accepted, the summary says "the first member of the `qubes` group".
- "GUI qube" -> "interface qube": accepted for prose.
- Headings, root in dom0, private mount namespace, keep an enabled top: accepted (already in FACTS).
- Cause wording "YAML reads the unquoted `!!` as a tag": accepted.
- Absence wording on the proof page: accepted; the proof README now says "had no password-hash key".
- bug:low, no grounds paragraph, D4.2 not D4.9: accepted.
- In-place edit, PROOF_URL: accepted. No comments exist on the issue (snapshot 03:03 UTC), so nothing is quoted.
- Disclosure: Accepted in substance: the disclosure is one sentence without a semicolon.
- Unlinked chat evidence: accepted. Evidence is the Minor template on qubes-issues, core-admin#905 (repetition) and #11015 (Expected/Actual).
