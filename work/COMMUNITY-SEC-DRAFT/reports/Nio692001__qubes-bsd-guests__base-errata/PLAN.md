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

## Changes for drop 2 (15 Dec 2026, Claude Opus 5.5)

The project published `openbsd-drop2` (`7824c4d`, package 8.0.2-1) on 15 Dec. A drop 2 audit and its verification confirmed the finding there at `[sec:mid]`: the same base files, no syspatch, the same update check. The orchestrator asked for one report for both drops, and for the maintainer's framing: a template is updated like any newly deployed template, so the report is about why that update doesn't happen by default and what it can't fix, not about stale errata alone.

1. Scope: one report for drop 1 and drop 2. The duplicate search was repeated on 15 Dec at 10:37 UTC (`DUPLICATE-SEARCH-20261215.md`): nothing filed, private reporting still off.
2. Framing. The project's documented position is the drop 2 tester guide, lines 63-66: errata "come from OpenBSD as usual", through `syspatch`, run from the Qubes Update tool or a login shell. No repository file, forum post or lab record has other words of the maintainer on this. So the text accepts that path and reports the two gaps in it: the update check never starts with dom0's defaults (the agent wants the service set to 1, dom0 only ever sets it to 0, so dom0 is never told; read from dom0's code, the update widget and the Qubes Update tool then don't pick the template), and an update leaves the static Qubes programs with the old resolver code. The missing errata stay in the security grounds, as the reason it matters.
3. Title: "OpenBSD template lacks seven security errata and its update check is off by default [sec:mid]".
4. Example: one table, two rows (`syspatch -l`, `syspatch -c`), three columns (drop 1 as shipped, drop 1 after the updater, drop 2 as shipped). The updater was run on drop 1 only, and the text says so.
5. Left out of the visible text, kept on the proof page: the drop 1 updater stopping with exit 24 right after boot (not seen on drop 2), and the qube created from the updated template. The text no longer claims either, so their folds are gone from it.
6. Fixes taken from Fable's critique of the incomplete round 5: programs in the qube parse the answers, not the template; the limit sentence follows the attempt sentence; the Linux agent covers app qubes, templates and net qubes; the guide sentence split in two.
7. One proof folder for both drops, renamed `Nio692001__qubes-bsd-guests__openbsd-base-errata`, with the role-named drop 2 logs and scripts of the drop 2 verification added and an index that names the log for every claim.
8. Channel unchanged: the private form, and while it is off only the contact request, which now names 8.0.2-1 and 8.0.1-1.
9. Round 5 runs again as the arbiter round, with the open kind question of round 4 and the drop 2 framing put to the critics.

## Changes after council round 5 (arbiter round, 15 Dec 2026)

- Kind: `[sec:mid]` kept. Two of the three arbiter critics chose it, on the maintainer's own SECURITY.md (the network named as an attacker, no proof of concept required); GPT 6.3 Astra's `[bug:mid]` is answered in `RESPONSES-round-5.md`.
- Framing kept by all three critics. The text now states the problem first, scopes every updater result to drop 1, shows that a manual run of the check sets dom0's `updates-available`, puts the README row in the errata paragraph, leads the remedies with the agent default (drop 2 already reads a missing `qubes-user-doas` service as on) and names the static programs across two sentences.
- Title: "OpenBSD template ships an unpatched DNS resolver, and its update check is off [sec:mid]".
- Contact request: says only that the "Security problem" link points to the same form.
- Round 6 is a confirmation round on these changes.

## Changes after council round 6 (15 Dec 2026)

- The live folds now show each run whole, apart from sections that belong to other findings: the drop 1 update run in full, drop 2 lines 2-68 and 103-130, bare metal lines 1-181. The drop 2 fold says the template was installed with `--skip-start`; the proof folder holds that reinstall as `logs/drop2-reinstall.log`.
- Updater results are scoped to drop 1 throughout; the text says the manual check set `updates-available` on drop 1; the documentation suggestions are their own paragraph.
- Kind: `[sec:mid]`, as the arbiter round decided; GPT 6.3 Astra's dissent is recorded in `RESPONSES-round-5.md` and `RESPONSES-round-6.md`.

## Public issue (15 Dec 2026, Claude Opus 5.5)

The user decided on 15 Dec at about 14:25 UTC, relayed by the orchestrator: "post in public issue tracker in their's". So the report goes out as one public issue in Nio692001/qubes-bsd-guests for drop 1 and drop 2. The private form stays off (`{"enabled": false}` again at 21:16 UTC), and no contact request is sent. The texts are `issue-title.txt` and `issue.md`.

Body shape, three options:

1. The round-9 text as a free-form issue body, with the security grounds first. Chosen.
2. The layout of the repository's Bug form (`### Guest` to `### Logs or check output`), since `config.yml` sets `blank_issues_enabled: false` and the form requires guest, version, area, kind of qube and Qubes OS version. Not chosen: the form's own intro says "Security problems go through the Security tab, not here", its labels `type:bug` and `status:triage` would file the report as a plain bug, and its first fields would put seven field values above the security grounds.
3. The grounds paragraph above the Bug form's fields. Not chosen: it reads as an edited form submission and splits text that round 9 reviewed as one piece.

Evidence for option 1: SECURITY.md asks reporters to "Say which template and package versions, what an attacker controls (a qube, the network, a device), and what they gain", and the first three paragraphs say that. The facts the Bug form asks for are in the body as plain sentences: the guest, both package versions with their release names, the kind of qube (the template and qubes based on it) and Qubes OS 4.3.2.

Changes against round 9 (`CHANGES-from-advisory-round-9.diff`); everything else, folds included, is byte-identical:

- The release names and dates, once, in the Affected paragraph: `openbsd-drop1` of 14 December and `openbsd-drop2` of 15 December (GitHub releases, published 02:59 and 01:46 UTC).
- The advisory form's severity field as a plain sentence: "I'd rate the severity as moderate", with two reasons the text already gives (the drops are for testers; I didn't establish what a malicious answer can do). The package field was already a plain sentence, the Affected line.
- The sentence written for a private channel ("I've already published ... in a public repository") is replaced by one that says why this is a public issue: SECURITY.md asks for private reports, and private reporting is off. Its two facts stay: the missing fixes are OpenBSD's published errata, and the proof page holds no exploit.
- Title unchanged. Tag `[sec:mid]`, as the cross-family review set and the drop 2 verification confirmed.

Posting: through the API without an issue template, because the Bug form's intro excludes security problems; labels stay with the maintainer. The judge checks private reporting again first; if it has been switched on, the judge holds the item and asks the orchestrator, because SECURITY.md then has a working private channel.

## Changes after public round 1 (15 Dec 2026)

- Channel: unchanged, a public issue, as the account owner decided. GPT 6.3 Astra blocked on it (SECURITY.md says "Don't open a public issue"); the point is answered in `RESPONSES-public-round-1.md` and recorded for the orchestrator. Both Gemini critics chose option 1.
- The channel note is two sentences in its own paragraph after the Affected paragraph: SECURITY.md's request and private reporting being off, then "I decided to report this in public, since the missing fixes are OpenBSD's published errata." The proof link at the end says the page "holds no exploit".
- Severity: the bare sentence "I'd rate the severity as moderate.", without the repeated reasons.
- Release dates carry the year. The errata paragraph says the drop 2 Xen kernel wasn't checked for the kernel errata. The Linux agent citation adds `qubes-sysinit.sh` lines 30-39.

## Changes after public round 2 (15 Dec 2026)

- The channel paragraph now says what SECURITY.md asks (the "Report a vulnerability" button, no public issue), that private reporting is off so the button is missing, that SECURITY.md names no other private contact, and "I decided to report this in public anyway, since OpenBSD's errata already describe the vulnerabilities themselves."
- The README-row sentence is split in the proof page's words; the recommendation names the qube types the Linux agent covers; the drop 2 update sentence takes GPT 6.3 Astra's wording.
- The proof page's `qubes-sysinit.sh` row links lines 30-39 too.

## Result (15 Dec 2026)

Public round 3 is clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; 0 blocking points). `issue-title.txt` and `issue.md` are final as that round reviewed them.
