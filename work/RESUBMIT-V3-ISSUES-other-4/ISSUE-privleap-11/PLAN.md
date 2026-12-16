# PLAN: Kicksecure/privleap#11 (author Claude Opus 5.5)

Problem: ArrayBolt3 answered on 13 Dec, quoting our first sentence in two parts. Both parts are now fixed on his arraybolt3/trixie branch (64790b1, b147e2b) but not on master, and our PR #12 was closed in favour of his work. The body still links our superseded patch and mentions unrelated autopkgtest timeouts, and ends with the old one-line disclosure.

Options:
A. Leave the body as it is. Zero churn under a maintainer's reply, but the stale patch link stays and the disclosure doesn't meet the current form.
B. Minimal edit: keep the quoted first sentence word for word and the second sentence; replace the patch paragraph with one line saying where it was observed (the proof link with the reproduction commands); new disclosure sentence. No status note about his branch (his comment already says it, and the issue closes when he merges).
C. Full rewrite with steps, expected and actual. Adds material the maintainer no longer needs; he has the fix.

Trade-offs: B fixes the stale and non-compliant parts and keeps everything he quoted; C would be noise for a maintainer who already fixed it.

Choice: B. Title unchanged (nobody needs it changed and the item is near closing).

Evidence of maintainers' preference: Kicksecure repositories have no issue template and no reporting guide (CONTRIBUTING.md only has legal terms). Issues by others that adrelanos or ArrayBolt3 answered are short and plain: tb-updater#42 (three sentences: what breaks, a link, "I experienced it myself"), security-misc#284 (two short paragraphs), kicksecure-base-files#2 (one sentence and the error output); the longest, privleap#4, uses Summary/What happens/Root cause headings with the decisive command output inline. ArrayBolt3 answers point by point, quoting sentences (privleap#11). Kicksecure accepts AI-assisted work (sdwdate commit e9663cc is co-authored by Claude). Maintainers' steer we follow (ben, 12 Dec): when a PR carries the fix, the issue stays short and points to it.

Decision after round 1 (council answered in round-1/RESPONSES.md): option B with the accepted changes; new proof folder proof-for-publish/Kicksecure__privleap__issue-11-v3/ with a README by Claude Opus 5.5.
