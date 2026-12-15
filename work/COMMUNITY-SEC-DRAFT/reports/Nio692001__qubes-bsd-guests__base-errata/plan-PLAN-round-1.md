# Plan: security report for Nio692001/qubes-bsd-guests, OpenBSD template drop 1

## Problem

The drop 1 template ships the OpenBSD 8.0 base system with no syspatch installed, while its version table says "errata up to 035"; nine userland errata are missing, seven of them labelled security fixes by OpenBSD, and nothing prompts a tester to install them. The finding is confirmed at sec:mid by two model families. The project asks for private security reports through a GitHub form that is not switched on, and the queued draft carries helper-binary claims that its saved logs do not show. Facts and their placement: `FACTS.md`.

## Decisions

1. Channel.
   - A (chosen): the project's own channel, a private report through GitHub's "Report a vulnerability" form, as `SECURITY.md` and the README ask ("Don't open a public issue"). On 14 Dec the form is off (API `enabled: false`), so the judge checks again before posting. If it is still off, the judge posts one short public issue that says the form is not available and asks the maintainer to switch it on or name another private contact; it carries no finding. The report follows through the form once it exists.
   - B: post the full report as a public issue through the Bug form now. The content is OpenBSD's published errata and what `syspatch -l` prints in the public release, so nothing secret is at stake; but the maintainer asked twice for no public security issues, and the Bug form repeats it.
   - C: hold the report and say nothing until the form appears. The maintainer would never learn why.
   - The proof folder is published in our tracker in any case (all our research is public, and it holds no exploit); the report says so in one sentence, so the maintainer is not surprised by a public link in a private report.
2. Number of items: one report. The static helpers and the silent update check are part of the same problem (why the missing patches stay missing) and of the same fix. The other seven review findings are not security and stay in our tracker.
3. Shape of the report: title and description for the advisory form, plain paragraphs, in the order `SECURITY.md` asks for.
   1. One line: template and package versions.
   2. What is wrong, in two sentences, no file names.
   3. `Security grounds:` who can reach what (the net qube or the network answering DNS, erratum 015), the boundary, the precondition and why testers stay on the unpatched base, then `Shown:` and what was not shown (no exploit; the bugs are OpenBSD's).
   4. One example: a three-row table, as shipped against after the template's own updater (`syspatch -l`, the resolver bound in libc, the static helper's hash).
   5. Cause and fix direction: apply the signed syspatch sets in the image recipe as it already does for the X sets, rebuild or dynamically link the static helpers; until then correct the version row and put the update first in the tester guide.
   6. One fold with the before and after lines; proof link; `Models used: ...` last.
   - Form fields besides the text: severity "medium"; affected product `qubes-template-openbsd-8` 8.0.1-1.
4. Title: the symptom with the count OpenBSD's errata page supports, ending `[sec:mid]`.
5. Claims held back. The queued draft says both static helpers embed unpatched zlib and X library code and gives instruction counts. The saved logs show the resolver bound in both helpers and a zlib branch difference in one; the X library counts are in no saved log. The report claims only the resolver bound as the helper example and says the helpers need a rebuild. It names no attack through the helpers, the X libraries or zlib: OpenBSD's labels are quoted as labels.
6. The short public issue (only if the form is still off): two sentences, no title tag (it is not a finding), posted through the API because blank issues are disabled in the web form.
7. Evidence: one proof folder that merges the finder's and the verifier's logs under role names, with a page that says for each claim which log shows it.

## Trade-offs

Following the private channel can cost days if the form stays off; it respects the one explicit request this maintainer made about security reports. Keeping the helper claims to what the saved logs show makes the report weaker than the queued draft; every sentence in it can be checked on the linked page.

## What the maintainer would prefer, and why

A private report with versions, what the attacker controls and what they gain: `SECURITY.md` asks for exactly these. No public security issue: `SECURITY.md`, the README ("Security problems: do not open a public issue") and the Bug form ("Security problems go through the Security tab, not here") all say so.

## Choice

1A, 2 one report, shape 3, title as in 4, corrections 5, fallback note 6, evidence 7.
