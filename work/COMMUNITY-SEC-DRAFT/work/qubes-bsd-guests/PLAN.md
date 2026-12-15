# Plan: security report for Nio692001/qubes-bsd-guests, OpenBSD template drop 1

Revised after council round 1. `RESPONSES-round-1.md` answers each point. The first version is `PLAN-round-1.md`.

## Problem

The drop 1 template ships the OpenBSD 8.0 base system with no syspatch installed. `README.md` says "8.0, errata up to 035", which holds for the Xen kernel only. Nine userland errata are missing, and OpenBSD labels seven of them security fixes. Two review lanes on different model families confirmed the finding; the second set it at sec:mid. The project asks for private security reports through a GitHub form that is switched off. The queued draft makes claims about two helper binaries that the verification run's saved logs don't show.

## Decisions

1. Channel.
   - A (chosen): a private report through GitHub's "Report a vulnerability" form, as `SECURITY.md`, the README and the Bug form ask. The judge checks the form again before posting.
   - If the form is still off, the judge opens a contact request and nothing else: an issue in the fields of the repository's Bug form that says the form is unavailable and asks the maintainer to switch it on or name a private contact. It contains no finding. GitHub's own guidance for a repository without private reporting is to ask the maintainers for a security contact in an issue.
   - What follows the maintainer's answer: the form is enabled, so the report goes through it. An e-mail address is named, so the report goes there. A public report is invited, so the report is posted as an issue. No answer comes, so the finding stays in our tracker and no public security issue is forced.
   - B, the full report as a public issue now: rejected. The maintainer asks three times for no public security issue.
   - C, hold and say nothing: rejected. The maintainer would not learn that the form is off, and `SECURITY.md` promises an answer within a week.
   - The maintainer's forum thread (44607) takes reports too. We have no forum account, so SUMMARY.md offers the user the option to post the two sentences there.
   - Our tracker publishes the proof in any case. The report says so in one sentence, and no text asks for or promises an embargo.
2. One report with three facts, each with its own remedy: the image lacks the base patches; the template's update check did not start under dom0's defaults; two statically linked helpers stay as built after the update. The other seven review findings are not security and stay in our tracker.
3. Shape: title and description for the advisory form, plain paragraphs.
   1. What is wrong, in two sentences. Sentence 1 has no file or function name.
   2. `Security grounds:` who can reach what (whoever answers the qube's DNS queries; erratum 015), the boundary, the precondition and why testers stay unpatched, what the attacker gains stated with its uncertainty, then `Shown:` and what was not shown.
   3. One sentence of affected versions: release tag, commit, package version, Qubes OS release.
   4. One example: a table of three rows and three columns with live observations only (installed patches, missing patches, the helpers' hashes), before and after the template's own updater.
   5. Cause in two sentences: the Xen kernel is built with the 26 kernel errata, the userland is the release as built, and `/var/syspatch` is empty, which is why the updater installs 35.
   6. Fix direction at the level of the goal: ship the image with the base patched and recorded in `/var/syspatch`; rebuild the helpers against patched libraries; start the update check when dom0 sets no key. Until a new drop: correct the version row and the line about X in the tester guide, and tell testers to run the updater once `reorder_kernel` has finished. One sentence says that no change to the recipe was built or tested.
   7. One fold: the commands and complete output of the update run, and the shipped libc compared with the libc in OpenBSD's syspatch archive. One proof link. `Models used: ...`, then `Written with AI assistance.`
   - Form fields: ecosystem "Other", package `qubes-template-openbsd-8`, affected version `8.0.1-1`, no patched version, severity medium. No CVE is requested.
4. Title: `OpenBSD template drop 1 lacks seven userland security fixes that OpenBSD has published [sec:mid]`.
5. Dropped claims: instruction counts; that the helpers embed unpatched X library code; any attack through the helpers, zlib or the X libraries; the libc bound "after the update" (the run had no disassembler in the qube).
6. Limits to state: no exploit was written or run; what the overflow allows was not analysed; dom0 and other qubes are not directly affected; the comparison of libc is between the shipped file and OpenBSD's archive.
7. The contact request (only if the form is off): two sentences in the Bug form's last field, the other fields filled plainly, title ending `[bug:low]`, both disclosure lines.
8. Evidence: one proof folder whose index says for each claim which log shows it and what kind of observation it is (live run, file comparison, read from source). Logs under role names, boot IDs removed, KSM state on the index. The update attempt that failed right after boot and the full run are both in it, and a qube started from the updated template.
9. Who does what: Claude Fable 5.2 writes both texts and the index in this lane; a judge posts.

## Trade-offs

Following the private channel costs time if the form stays off. A narrower helper claim makes the report weaker than the queued draft; each sentence in it can be checked on the linked page.

## What the maintainer asked for

A private report that says "which template and package versions, what an attacker controls (a qube, the network, a device), and what they gain" (`SECURITY.md`).

## Choice

1A with the contact request as fallback, decisions 2 to 9 as written.

## Texts written after council round 1

- `advisory.md`: title and description for the private "Report a vulnerability" form. Form fields: ecosystem "Other", package `qubes-template-openbsd-8`, affected version `8.0.1-1`, no patched version, severity medium, weakness CWE-1395 (dependency on a vulnerable third-party component). No CVE is requested.
- `contact-request.md`: the fallback, posted only if the form is still off. It is the rendered body of the repository's Bug form, with no finding in it, and the disclosure lines at the end.
- The proof index (`proof-index.md`) says for each claim which log shows it and what kind of observation it is.
- Writer: the session ran on Claude Opus 5.5 after a model switch at 18:47 UTC (the route to Claude Fable 5.2 failed), so Opus 5.5 wrote both texts and the index. The council runs with `--author anthropic/claude-opus-5-5`, so Claude Fable 5.2 reviews as the third critic.
- The GitHub API was rate-limited at 19:20 UTC, so the state of private reporting was last read at 14:17 UTC (`enabled: false`). The judge reads it again before choosing the text.
