BLOCKING: none

NON-BLOCKING:
- `PLAN.md:60`, T7: “so it missed the page” implies a search error. The hold predates publication by 93 minutes. | Replace with “The judge checked on 15 December at 23:15 UTC. The page was published on 16 December at 00:48 UTC.”
- `PLAN.md:63`, T7: “the item's proof_readme_sha256” isn't present in the supplied judgment JSON. | Cite the original queue record containing that field or record the full README digest alongside the comparison.
- The hold identifies line 56, but the supplied mail matches the recorded SHA-256 and contains exactly one `PROOF_URL`, on line 57. | Identify the substitution by its literal token. Preserve the original digest and record the replacement digest separately so the judge can verify the one-line difference.
- The earlier duplicate and advisory checks date from 15 December. | Record the refreshed checks and the final D6 result before release. Retain the explanation for the existing S6 disclosure warning. D2.6 applies to PR descriptions, not plain-text mail.

CHOICE: (a). The full commit permalink identifies the reviewed README directly. The directory link is less precise, and even a 12-character commit ID leaves a 121-character URL. Xen's 75-column guidance concerns commit messages; it doesn't establish a requirement to shorten links in bug reports. ([xenbits.xen.org](https://xenbits.xen.org/docs/unstable/process/sending-patches.html?utm_source=openai)) Keep the existing publication given the reported byte comparison and additional logs. Republishing the smaller folder would discard evidence. I have not independently verified the published files.

VERDICT: ready after the non-blocking changes
