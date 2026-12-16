# PLAN: Kicksecure/tor-control-panel#6 (author Claude Opus 5.5)

Problem: the live body is dense (commit hash, three problems in one sentence) with two long folds, and the title is code-shaped. Our open PR #7 carries the fix and the Qubes-Whonix 18 run, and cites #6 for the sandbox runs with 10 legitimate configurations and for the low priority ("user ... can already send SETCONF to Tor (see #6)").

Options:
A. Pointer only. Breaks PR #7's two references.
B. Short report plus pointer: what goes wrong (tcp-write-torrc writes configurations that fail its own checks and returns 0; the Unicode check fails on every call); why it's low priority (user in debian-tor can already SETCONF, the baseline is on the proof page); steps, expected, actual; one fold with the decisive sandbox lines; cause permalink; PR #7; proof link; disclosure.
C. Restyle the current text in place.

Trade-offs: B keeps what PR #7 relies on and stays short. The kind stays bug:low: a 14 Dec sweep proposed sec:low but it was held, and Tor runs the plugin as debian-tor, which user can already reach through SETCONF.

Choice: B. Title change to the symptom: "tcp-write-torrc writes configurations that fail its checks and reports malicious Unicode on every call [bug:low]" (tag unchanged).

Evidence of maintainers' preference: Kicksecure repositories have no issue template and no reporting guide (CONTRIBUTING.md only has legal terms). Issues by others that adrelanos or ArrayBolt3 answered are short and plain: tb-updater#42 (three sentences: what breaks, a link, "I experienced it myself"), security-misc#284 (two short paragraphs), kicksecure-base-files#2 (one sentence and the error output); the longest, privleap#4, uses Summary/What happens/Root cause headings with the decisive command output inline. ArrayBolt3 answers point by point, quoting sentences (privleap#11). Kicksecure accepts AI-assisted work (sdwdate commit e9663cc is co-authored by Claude). Maintainers' steer we follow (ben, 12 Dec): when a PR carries the fix, the issue stays short and points to it.

Decision after round 1 (council answered in round-1/RESPONSES.md): option B with the accepted changes; new proof folder proof-for-publish/Kicksecure__tor-control-panel__issue-6-v3/ with a README by Claude Opus 5.5.
