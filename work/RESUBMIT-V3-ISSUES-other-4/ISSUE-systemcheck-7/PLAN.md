# PLAN: Kicksecure/systemcheck#7 (author Claude Opus 5.5)

Problem: the live body says four rules (PR #8 removes five), and its fold is a container log mixing three other repositories. Our open PR #8 carries the fix, the explanation and a Qubes-Whonix 18 run, including the fact that default Qubes-Whonix (user-sysmaint-split) isn't affected.

Options:
A. Pointer only: one or two sentences and "Fixed by #8".
B. Short report plus pointer: what `user` can do where it can run sudo (read the whole boot journal and run anondate as root, past privleap's log checker); who is affected (not default Qubes-Whonix 18); four paste-able sudo -n commands; expected and actual one line each; one fold with three decisive lines; cause permalink; PR #8; proof link (PR #8 proof page, which has the live base run); disclosure.
C. Keep the old fold and fix the count. Keeps the unrelated output.

Trade-offs: A loses the who-is-affected limit, which a maintainer needs to judge priority. B stays well under the size of privleap#4.

Choice: B. Title change to the symptom without the file path: "Leftover sudoers rules let user read the full boot journal without privleap's log checker [bug:low]" (tag unchanged).

Evidence of maintainers' preference: Kicksecure repositories have no issue template and no reporting guide (CONTRIBUTING.md only has legal terms). Issues by others that adrelanos or ArrayBolt3 answered are short and plain: tb-updater#42 (three sentences: what breaks, a link, "I experienced it myself"), security-misc#284 (two short paragraphs), kicksecure-base-files#2 (one sentence and the error output); the longest, privleap#4, uses Summary/What happens/Root cause headings with the decisive command output inline. ArrayBolt3 answers point by point, quoting sentences (privleap#11). Kicksecure accepts AI-assisted work (sdwdate commit e9663cc is co-authored by Claude). Maintainers' steer we follow (ben, 12 Dec): when a PR carries the fix, the issue stays short and points to it.

Decision after round 1 (council answered in round-1/RESPONSES.md): option B with the accepted changes; new proof folder proof-for-publish/Kicksecure__systemcheck__issue-7-v3/ with a README by Claude Opus 5.5.
