# Plan: body of Kicksecure/open-link-confirmation#5

Problem. The body has no model line, and a fold holds brave's version string, which the style checker fails as a public IP. Two of its folds show superseded patch variants (a3, v2) instead of the code in PR #6. PR #6 (open, "Fixes #5") explains the fix and has the live Whonix-Workstation 18 run. It points back to #5 for the Debian container tests and for the claim that xdg-open, Python's webbrowser and qubes.OpenURL already refuse a leading dash.

Facts: FACTS.md in this folder.

Options.
A. Short issue that keeps what #6 cites. Two sentences on what breaks (the live Tor Browser profile case and the container browsers), one on why -- isn't enough, one on scope (the other openers refuse a leading dash), the pointer to #6, the trade-off line. Two folds: the base-only part of the container run, and an excerpt of the -- checks (chromium wrapper, firefox-esr, xdg-open; no brave version line). Each fold links its full file.
B. Pointer only (two sentences and #6), with the container evidence only behind a link to the proof folder.
C. Keep the body as it is, fix the FAIL and add the model line.

Trade-offs. B is shortest, but #6's "(... are in #5)" would then need one more click to reach evidence. C keeps runs of patch variants that #6 doesn't contain, which raises questions the issue doesn't answer. A keeps exactly the evidence #6 refers to.

Reviewer recommendation (no Kicksecure maintainer has commented on #5 or #6). No Kicksecure maintainer has commented on #5 or #6. On privleap#11, ArrayBolt3 answered by quoting individual sentences and checking each against his branch, so precise claims with checkable output fit this project. Choice: A.

Decision (to be confirmed by the council): A.

## Decision after round 1 (council RESUBMIT-ISSUES-other-1-5)
Option A, amended per round-1 RESPONSES.md: the live Tor Browser run becomes a pointer to #6 with its condition stated; the Python claim is scoped to Debian 13 with source links, and qubes.OpenURL's scheme check is linked; the trade-off line is left to #6, which states it; one fold of the unpatched container run and one of the "--" checks.
