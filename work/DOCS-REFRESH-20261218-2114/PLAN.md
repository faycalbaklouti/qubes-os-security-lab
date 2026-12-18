# DOCS-REFRESH-20261218-2114: plan

## Problem

Since the last refresh (facts of 18 December to about 15:40 UTC, published as tracker commit `d149e8a11`), the audit published its investigation of a forum report (Tor Browser frozen at start in preloaded Whonix disposables: an audit page and two proof folders, `14cabb9b3` at 18:58 UTC), closed its own issue Kicksecure/privleap#11 after the maintainer confirmed the fix on his branch (21:13 UTC), and got a maintainer comment on the open security fix qubes-app-linux-split-ssh#3 (DemiMarie, 20:17 UTC: "I would switch to Python for this."). The tracker pages don't say so: the README's 18 December entry and the proof index don't mention the Tor Browser investigation, which no other page links; advisory 62 still calls privleap#11 open; UPSTREAM-STATUS.md and advisory 33 stop at our 16 December revision of split-ssh#3.

## Facts and their sources (checked 18 December, 21:15 to 21:35 UTC; details in NOTES.md)

- Tor Browser audit: docs/audits/tor-browser-preloaded-freeze-2026-12-18.md and the two proof READMEs at the base commit.
- privleap#11: the judge-queue done note and the posted comment (21:13 UTC); the anonymous GitHub API shows it closed as completed by us.
- split-ssh#3: the GitHub snapshot of 20:30 UTC.
- Unchanged: R4.3 dom0 `current` still has Xen 4.19.6-7 and GUI daemon 4.3.20 (21:21 UTC); qubes-secpack head `32b11ee0` (QSB-132); newest XSA is XSA-552; no merge or closure of our items until 20:30; besendorf's comment on #11425 points to his 17 December analysis and changes no fix state.

## Options

A. Minimal: one paragraph in the README's 18 December entry for the Tor Browser investigation, and the privleap row of advisory 62.
B. A, plus two proof-index rows for the new proof folders (they reached the tracker inside a findings commit, which adds no index row), the split-ssh#3 comment on UPSTREAM-STATUS.md with the page's GitHub check time moved to 20:30 UTC, and the same comment in advisory 33's upstream table with its date moved to 18 December (every other row of both tables checked against the snapshot).
C. B, plus a WORKAROUNDS section for the Tor Browser workaround (turning preloading off) and a README mention of the privleap closure in the community-projects row.

## Trade-offs

- A leaves the two proof folders out of the index that lists every record, and leaves the two pages that track the split-ssh finding behind a maintainer comment that asks for a different implementation.
- C adds a workaround the audit itself calls unverified (no freeze occurred) to a page that promises tested workarounds, and lengthens a README row that is already long and makes no wrong claim about privleap#11.
- B corrects everything that is now old or incomplete, with edits a reader can check in the diff, and nothing the sources don't support.

## Choice

B. The owner's preference: the user asked to "keep them up to date in general"; the refresh brief names the README's status lines, advisories' status and fix state, and proof READMEs; the previous refreshes put each day's notable audit results in the README's dated entry (the input-diversion audit on 18 December) and added index rows for new records; WORKAROUNDS.md carries only tested workarounds.

Out of scope, with the reason, in SUMMARY.md: README section 1a, SECURITY.md and the update part of WORKAROUNDS (no package or bulletin moved); #11425 pages (no fix-state change); docs/submissions.md (regenerated every 4 hours by a tool).
