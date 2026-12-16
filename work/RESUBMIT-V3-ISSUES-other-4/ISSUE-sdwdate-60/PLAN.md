# PLAN: Kicksecure/sdwdate#60 (author Claude Opus 5.5)

Problem: the live body has two errors: it says the 8-hour grace is in 3:29.6-1 (it is only in 3:29.7-1, master), and it says the comment on CONSENSUS_FAST_GRACE_SECONDS names the replay protection and the pool median as guards (it doesn't). It also narrates and ends with an offer to send a PR, which we won't do (non-security). No comments, no PR.

Options:
A. Correct the two errors in place and keep the rest. Keeps the narration and the offer.
B. Rewrite short: what goes wrong (one bad run persists a floor up to about 10 hours ahead, then honest sources are "slow" until real time catches up, and on Qubes it survives reboots); precondition (two of three pools must agree on the wrong time); cause permalink; one fold with the two harness lines and one with the live-check lines; what wasn't tested; the clamp idea in one sentence with its harness result; proof link; disclosure. A direct question to the maintainers on whether they consider this an accepted trade-off, instead of an offer.
C. Close it ourselves as a known trade-off. Not ours to decide.

Trade-offs: B fixes the errors and drops the offer; the question gives the maintainers an easy decision. No reproducer outside the harness exists, so the fold carries the harness lines.

Choice: B. Title unchanged.

Evidence of maintainers' preference: Kicksecure repositories have no issue template and no reporting guide (CONTRIBUTING.md only has legal terms). Issues by others that adrelanos or ArrayBolt3 answered are short and plain: tb-updater#42 (three sentences: what breaks, a link, "I experienced it myself"), security-misc#284 (two short paragraphs), kicksecure-base-files#2 (one sentence and the error output); the longest, privleap#4, uses Summary/What happens/Root cause headings with the decisive command output inline. ArrayBolt3 answers point by point, quoting sentences (privleap#11). Kicksecure accepts AI-assisted work (sdwdate commit e9663cc is co-authored by Claude). Maintainers' steer we follow (ben, 12 Dec): when a PR carries the fix, the issue stays short and points to it.

Decision after round 1 (council answered in round-1/RESPONSES.md): option B with the accepted changes; new proof folder proof-for-publish/Kicksecure__sdwdate__issue-60-v3/ with a README by Claude Opus 5.5.
