# Responses, round 1 (plan), qubes-issues#11395

BLOCKING
1. Proof page lacks model record. Rejected. The brief for this lane says the pipeline writes the 'Models used for each step' table into the proof page from the queue item's `models` field before the pre-judge, and points the body's proof links at that commit; lanes must not write it themselves. The item carries the full per-step record.
2. Overstated claims. Accepted. The text says OK was tested; a second Apply is not claimed. "Stays unrestricted longer" becomes "full access comes back for a new N-minute period after the first one ended", and the net-qube effect is stated as the rule seen in its nftables chain, without claiming traffic.

NON-BLOCKING
- Title: accepted in part. New title: `Qube Settings grants a new "Allow full access" period on OK after Apply [bug:low]`. It keeps the UI label a maintainer searches for and drops the "N min" variable.
- In place, six headings, no patch offer: accepted. No comments exist on the issue.
- Step 1 wording, dom0 as command location: accepted.
- Expected/Actual: accepted; raw timestamp and reopened dialog go to the proof page.
- main comparison: accepted ("The same code is on main 55a87fe; only the shipped package was run"); the unit-test claim is dropped. Both permalinks stay, since the missing reload in Apply is half of the cause.
- #11319 distinction: accepted.
- Video plus one fold with both listings: accepted.
- Evidence citations: accepted.
