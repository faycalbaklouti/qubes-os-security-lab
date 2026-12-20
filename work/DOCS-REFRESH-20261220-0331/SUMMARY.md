# DOCS-REFRESH-20261220-0331: summary

Nothing changed between the last refresh (19 December 2026, 21:28 UTC) and 20 December 03:48 UTC that makes a user-facing page of the tracker old or incomplete, so `docs.patch` is empty. The pages published by the previous refresh as `ebd92edbc` still hold. No maintainer merged, closed, reviewed or commented on any of our items in the window. No judge-queue file, lane verdict, proof folder, package, template, bulletin or XSA changed. Nothing was pushed, posted or mailed, and no council round ran, because there is no text to review.

The docs loop's publisher will log `DOCS-PUBLISH-FAIL DOCS-REFRESH-20261220-0331: no docs.patch` for this lane, because `docs_publish.py` stops when `docs.patch` is empty (`test -s`). That is the expected outcome: nothing is applied.

## Owed to maintainers (do these first)

Each needs a lane of its own with `"priority": "maintainer"`. On each item the maintainer spoke last (snapshot of 03:23:04 UTC), and no lane for any of them changed after 21:28 UTC on either host.

1. **QubesOS/qubes-core-agent-linux#712** (`sec:high`, open). marmarek requested changes on 19 December at 18:06:31 UTC, with one inline comment at 17:55:52 UTC on `archlinux/PKGBUILD.install`: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?"
2. **fwupd/fwupd#11617** (`sec:low`, open). hughsie, 19 December 15:23:37 UTC, on the amount of Qubes code and the `jcat-tool verify` step.
3. **QubesOS/qubes-core-admin#1047** (draft, `perf:low`). ben-grande, 19 December 13:44:11 UTC, asked how the benchmark was run (sequential calls or `qvm-ls` during an attach) and whether fewer HVMs change the times. Our last comment (07:50:30 UTC, from REV-1047-BEN-R3-20261219) came before it.

## What was checked

Sources and check times are in `NOTES.md`.

| Source | Result |
|---|---|
| docs/submissions.md | One regeneration, `cc2f96360` (22:40 UTC). It only moved QubesOS/qubes-issues#11425 to the top, after besendorf's comment of 20:29 UTC, which the previous refresh already handled as unverified. Counts unchanged: 230 open, 30 merged, 67 closed |
| GitHub | Search `involves:faycalbaklouti updated:>=2026-12-19T21:30:00Z` at 03:38 and 03:48 UTC: one item, boykopovar/AnyPS5#28132, in the separate graphics project that the submissions list leaves out. The snapshot of 03:23:04 UTC has no open item updated after 20:29:53 UTC |
| JUDGE-QUEUE | No file changed after 21:28 UTC in any folder (newest: `done/REV-1047-BEN-R3-comment.md`, 19 December 07:50 UTC) |
| Lane verdicts | No STATUS or SUMMARY.md changed after 21:28 UTC on either host, apart from the previous docs lane. No EXP or verification lane finished, nothing was confirmed, downgraded, refuted or retracted |
| Tracker commits and proof folders | The previous refresh (`ebd92edbc`), the submissions list (`cc2f96360`) and `work/` mirrors. No proof folder was added |
| Upstream code | The upstream delta of 02:39 UTC shows 0 new commits on the default branches of all 263 tracked repositories. `git ls-remote` of 10 key repositories at about 03:40 UTC agrees. No `release4.3` branch behind a "fix merged, not released" row moved (the newest is from 16 November) |
| Packages and templates | R4.3 dom0 `current`, `current-testing` and `security-testing` have the same versions as at the previous refresh, and no upload after 21:28 UTC. The newest Arch Linux template is still `4.3.0-202608190001` in `templates-community-testing`, so no template built with QubesOS/qubes-builder-archlinux#83 is published yet |
| Bulletins and XSAs | qubes-secpack `main` is still `32b11ee0eeb1` (QSB-132), the newest XSA is still XSA-552, and the newest commit on Xen `staging` is from 19 December 00:00:28 UTC |
| #11425 | Arch's xorg-server is still 26.1.0-4 (last update 18 December 01:36 UTC) with the same X ABI versions, so besendorf's "This is fixed upstream now" is still unverified |
| #11422 | `625da9654a88` is still on `qubes-dev`, whose head hasn't moved since 14 December, so "The patch is still on the branch." holds |
| Wyng | The newest tag is still `v0.8.1`, and neither fix commit is in a tag, so "No release carries it yet" holds |
| Forum thread 44428 | The last post is from 19 December 18:44 UTC, before the window |
| Mail | Not checked: this lane can't read the audit's inbox, as in the previous refreshes |

## Not changed, with the reason

- Every user-facing page: nothing it states changed in the window. The README's "Issue and PR status checked 19 December 2026" and the upstream-status page's list of GitHub check times are still true as written. Adding this check time alone would be churn on pages nothing changed for.
- docs/submissions.md is generated, and its 22:40 UTC run is current.

## Follow-ups

None of these comes from a change in this window. Each is older than the last refresh, so this lane left them alone, as the brief asks for pages nothing changed for. Each would be a one- or two-sentence edit for the next refresh or a small docs lane.

1. **Advisory 53's lead paragraph names only the container run.** This was the previous refresh's follow-up 4. It says "It was shown on the files of the published R4.3 template RPM in an Arch Linux container: pacman accepted a forged package signed with the leaked key, and refused it after the remediation." The record `proofs/QubesOS__qubes-issues__11350/README.md` shows the same result on bare-metal Qubes OS 4.3.2 on 12 December 2026. The record landed at 12:37 UTC that day, and the lead was last rewritten on 18 December. The status table of the same page already names the bare-metal run. A possible added sentence, after the quoted one: "On 12 December 2026 the same happened in the published template on bare-metal Qubes OS 4.3.2, with a local test repository standing in for the mirror ([record][r11350])." The link definition `r11350` already exists on that page.
2. **Row 1 of the folder 02 index doesn't name the bare-metal run or the plain-KVM environment.** `advisories/02-outside-threat-model-worth-fixing/README.md` line 36 says "Shown by inspecting both RPMs and by a real template build (`1 -> 0` secret keys with the fix). The remediation held across reboots and a 335-package `pacman -Syu`." WORKAROUNDS.md §20 and the README row say that the reboot and `pacman -Syu` runs were under plain KVM, not under Qubes OS. A possible text: "Under plain KVM the remediation held across reboots and a 335-package `pacman -Syu`. On bare-metal Qubes OS 4.3.2, pacman in the published R4.3 template installed a package signed with the copied key and refused it after the re-key steps ([record][...])." It needs a new link definition to `../../proofs/QubesOS__qubes-issues__11350/README.md`.
3. **The Wyng row of the upstream-status page counts only tags as releases.** Chris Laprise wrote on Codeberg issue 311 on 11 December that the change "will be released as main next week if there are no pointed objections". Wyng's `main` has carried both fix commits since 13 December. The row ("No release carries it yet. The newest tag is v0.8.1 from May.") has said this since it was written on 17 December, after `main` got the commits. Whether `main` counts as a release under the page's own definition ("something users can install") is an editorial call for the orchestrator. On the same row, the commit hashes in "the fix is in the 08beta and 09alpha branches since 13 December (commits 736a4b1654 and b0e1597237)" are both on `08beta` and `main`. `09alpha` holds `a257842`, a cherry-pick of the first, and no commit with the subject of the second ("Check prior_auth crypto mode vs current mode #311"). The row reports his own words ("Patches have been pushed to 08beta and 09alpha."), so it stays as it is.
4. **Carried from the previous refresh, still waiting on events:** a template built with #83 being published (a `qubes-template-archlinux` newer than `4.3.0-202608190001`); the next state of #712; confirmation of besendorf's note on #11425; fwupd/fwupd#11617 moving on; valpackett dropping `625da9654a88` from `qubes-dev`. None happened in the window.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | Empty: `git diff` of the clone at BASE, with no edits |
| `BASE.txt` | The base commit, `73061a319b079834f990075da2816a31fc7d2a87` |
| `FILES.txt` | Empty: no file changed |
| `renders/README.md` | Says why there are no screenshots: no page changed |
| `NOTES.md` | The skills line, host check, base, and the source and check time of every fact above |
| `pkg.sh`, `dates.py` | The read-only scripts behind the package, template and upload-date checks |

The clone on aws2 (`/srv/lanes/DOCS-REFRESH-20261220-0331/tracker`) and the Wyng clone were deleted after the checks.

## Duplicates

This is a tracker docs refresh, not a PR, issue, comment or mail, so no judge-queue item was created. No other docs lane ran after the previous refresh.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, NOTES.md and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`). It is the PI_MODEL of the session, and every assistant message of the transcript ran on it (34 of 34 at 03:50 UTC). The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 03:31:11Z). No refusal fallback answered any turn |
| Council | None: docs.patch is empty, so no text needed a review |
| Checks | git, curl, `pkg.sh`, `dates.py` and the Codeberg, archlinux.org, GitHub and forum read APIs; no model |
