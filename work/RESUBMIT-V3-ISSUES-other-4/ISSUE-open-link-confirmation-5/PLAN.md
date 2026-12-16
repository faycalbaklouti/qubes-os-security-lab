# PLAN: Kicksecure/open-link-confirmation#5 (author Claude Opus 5.5)

Problem: the live body is a wall of notes (commit hashes, a patch-file link, three long folds with superseded a3/v2 runs) and the old one-line disclosure. Our open PR #6 carries the fix and the explanation, and it cites #5 for two things: the Debian container tests and "xdg-open, Python's webbrowser and qubes.OpenURL already refuse a leading -".

Options:
A. Pointer only: two or three sentences (what breaks, who hits it) and "Fixed by #6". Shortest, but PR #6's two "(see #5)" references would point at nothing.
B. Short report plus pointer: what breaks and when it matters (the three callers that already refuse `-`); why `--` alone isn't enough (chromium wrapper, firefox-esr); steps, expected and actual in one line each; one fold with the decisive container lines (five lines); cause permalink; PR #6 as the fix; proof link; disclosure.
C. Keep the current evidence and only restyle. Keeps the superseded runs, which confuse.

Trade-offs: A is cheapest to read but breaks the PR's references. B keeps what the PR relies on at about the size of privleap#4's visible text without its headings. C keeps noise.

Choice: B. No template headings (the repo has none); plain paragraphs, steps as a short numbered list. Title unchanged (already a symptom). Proof link: the issue's own container-run folder; the Qubes-Whonix run is in PR #6.

Evidence of maintainers' preference: Kicksecure repositories have no issue template and no reporting guide (CONTRIBUTING.md only has legal terms). Issues by others that adrelanos or ArrayBolt3 answered are short and plain: tb-updater#42 (three sentences: what breaks, a link, "I experienced it myself"), security-misc#284 (two short paragraphs), kicksecure-base-files#2 (one sentence and the error output); the longest, privleap#4, uses Summary/What happens/Root cause headings with the decisive command output inline. ArrayBolt3 answers point by point, quoting sentences (privleap#11). Kicksecure accepts AI-assisted work (sdwdate commit e9663cc is co-authored by Claude). Maintainers' steer we follow (ben, 12 Dec): when a PR carries the fix, the issue stays short and points to it.

Decision after round 1 (council answered in round-1/RESPONSES.md): option B with the accepted changes; new proof folder proof-for-publish/Kicksecure__open-link-confirmation__issue-5-v3/ with a README by Claude Opus 5.5.
