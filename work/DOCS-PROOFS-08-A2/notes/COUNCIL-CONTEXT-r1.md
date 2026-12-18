# Context for the prose round on DOCS-PROOFS-08-A2 docs.patch

The patch rewrites 26 proof READMEs of our public audit tracker (github.com/faycalbaklouti/qubes-os-security-lab).
Upstream issues and PRs link to these pages, often at a fixed commit. A reader arrives wanting to check one claim
fast: what was shown, where it ran, and where the raw logs are.

Fixed by the brief, so please don't cut or change them:

- Every fenced code block is a verbatim excerpt of a log in the same folder, kept byte for byte.
- The "Models used for each step" sections (between `<!-- models: ... -->` comments) are written by a pipeline and
  stay byte for byte.
- File names, links and the heading "A fix, and what was tested of it" on the btrfs page (other pages link its anchor).
- Every number, version, commit, date and verdict of the base page stays.
- The "As of 18 December 2026" status sentences are corrections of stale facts (merged, closed or revised pull
  requests, an issue that was filed, a patch that was held). Their sources are docs/submissions.md, the GitHub API,
  upstream git and our judge records.
- Security items (#11386, #11387, #11391, #11392, #11413) open with the grounds as the issue states them.
- Each page ends with one `Written with AI assistance: ...` sentence. Its review clause names the critic of this round.

What I want from the round: cut wording that a reader doesn't need, find sentences that are unclear, and find any
claim that reads stronger than its evidence on the page.

Screenshots: the 11379 page before and after on desktop, and the 11387 result table on a phone.
