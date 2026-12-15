# Responses to round 1 (plan), FINDINGS-EXP-U34

Author: anthropic/claude-fable-5-2. Result of the round: blocking (13 blocking points from 3 critics). Every point is answered below. The decisions are recorded at the end of PLAN.md.

## anthropic/claude-opus-5-5

Blocking:

1. A "Corrected by the second pass" list is an editing diary, and "first pass" and "second pass" are internal words. Accepted. No corrections list. Each page states the final verdict. Where a published raw log says something else, or a run failed, one sentence next to that log's link says so. The words "first pass" and "second pass" appear in no page and no file name (the folder is `recheck/`). One thing stays, because the brief asks for it ("downgraded and refuted claims (with the reason)"): the findings table has a verdict column that says when the independent check lowered a rating, with the reason.
2. Test qubes' own names stay in the raw logs. Accepted. One fixed substitution in every published log and script: the lab prefix goes and the role suffix stays (`test-fws`, `test-up`). Each README says so once. One script is renamed for the same reason, with its one reference.
3. "18 of 19 bugs still present on `main`" claims more than was run. Accepted. The result sentence names the R4.4 development packages. The regression README gives the tested package and the source commit for each repository. `main` is claimed only for the files under test, on two records: the version-pin logs from the run, and a new `source-checks.log` that prints each file's hash at the tested commit (with the shebang rewritten as RPM does where needed) and whether `origin/main` changed the file since (no, for all 21).

Non-blocking:

- No inbound link to the notes page and the two dated records. Accepted as a follow-up I can't do in this patch: the brief forbids editing index pages. SUMMARY.md lists the links for the documentation pass. The notes page path is the one the brief fixes.
- How to refer to issues outside the gate's inventory. Accepted: plain `QubesOS/qubes-issues#N`, no URL. Full URLs only for PRs and for inventoried issues.
- What happens to the two new non-security bugs. Accepted in part. I searched qubes-issues with four queries and found no report of either. Each README says the bug stays in the tracker and why. The rating column stays, because the brief asks for kind and priority for every finding. It is worded as a rating, not as an upstream title.
- No "still reproduces" comments on the 19 PRs. Accepted: SUMMARY.md states that nothing is queued upstream.
- Screenshot ordering. Changed, see Gemini point 1 for the test. The patch has no image embed. The four captures and a small embed patch form one later step, so no commit ever has a broken image. The time note for the widget capture is in that embed patch.
- "Clean" claims that rest on the withheld source-audit log. Accepted: five small public check logs replace it, each with date and boot_id.
- Host load, KSM and the lab setup only next to a timing or memory claim. Accepted in the form both rules allow: the brief requires each proof README to say whether KSM was on, so one sentence states it together with the scope (no result is a timing or memory measurement). Host load appears only where it changed a result.
- First sentence bounded. Accepted, wording adopted.
- Writer and checks named. Accepted, in the decision record.

## openai/gpt-6.3-astra

Blocking:

1. The installed build is not `main`. Accepted, as Opus point 3.
2. Internal qube names in published logs. Accepted, as Opus point 2. Screenshots were checked too: the three captures whose window titles show lab qube names are not published.
3. Publication with missing screenshots. Accepted. The patch contains no image embed and no claim that rests on an image. The widget failure and the setup dialog wording are stated only in the later step that brings the captures. The initial-setup finding stands in the patch on text records: the source, the run's settings log, and an already published first-boot journal from R4.3.2 where the same task failed and no later command ran.
4. "The second pass wins" follows chronology, not evidence. Accepted. I checked each difference against the raw logs. The one-off new connection is reported as unexplained and not reproduced. The widget capture is described as what the screen showed at 15:27, with no claim about when the dialog appeared.
5. Gap in public evidence for source corrections. Accepted. Each source claim links an upstream commit and a published check log. Two claims had no record at all in the lab logs (the devel repository's "testing only" status, and the fingerprint statement for the weekly ISO key). I read both on the public issue pages (QubesOS/qubes-issues#10478 and #8106). The pages cite them in plain text, and say that the signature on the fingerprint comment was not verified by us.

Non-blocking:

- Links from the notes page to both dated records and their original findings. Accepted. Incoming link: SUMMARY.md, as above.
- "No new security issue" reads as a general assurance. Accepted: "in the configurations tested", with the two known findings named as confirmations and linked.
- Two regression tables. Accepted: one table, in the regression README. The notes page has the totals, the exceptions and a link.
- "Verbatim" contradicts the substitutions. Accepted: "The logs keep the command output except for the substitutions listed here." Scripts are published once. Line references are computed after scrubbing.
- Corrections as separate entries, and the count of valid probes. Accepted in Opus's placement (next to each log): the key commit, the capture time, the failed first re-run, the unexplained connection. The failed re-run is not counted: 11 later probes means 3 in the audit run and 8 in the clean re-run.
- Findings before methods. Accepted.
- Headings and "evidence tiers". Accepted: "Checks that found no problem", "How each result was verified". KSM state is in every proof's environment sentence.
- Final checks. Accepted, in the decision record.

## ai-gateway/gemini/gemini-4-neon

Blocking:

1. Decision 4B publishes broken image embeds, and the premise about binary hunks is unverified. Accepted on the outcome, and the premise is now tested. I ran the publisher's own sequence (`git apply --3way --whitespace=nowarn`, `git add -A`, commit) in fresh clones with a patch that creates one PNG as a binary hunk, four times with different pauses. Twice the committed blob was the raw PNG (`git lfs ls-files` empty, and the checkout showed the file as modified after a `touch`). Twice it was an LFS pointer with its object. The outcome depends on whether git's racy-timestamp check fires, so binary hunks are not a safe path. Chosen: the patch carries no image and no embed. The screenshot set is named and deduplicated (four files: the R4.4 desktop with a qube window, the initial-setup choices, the initial-setup error dialog, and the Domains Widget error dialog, which the lab stored twice under two names and which is shipped once). `render_md.py --check` runs on a clean checkout with only docs.patch applied.
2. Dropping the source-audit log leaves claims without raw evidence. Accepted. Five public check logs cover the seven facts: the setup task order, the weekly-key entry in `qubes-release-configs`, the five shebang-rewrite hashes, the clone heads and the "unchanged on main" check for all 21 files, the zero diff of `vif-route-qubes`, the `main` source for #712, and the repository definitions on `main` with the HTTP 404 for `r4.4/`.
3. Format of out-of-inventory issue references. Accepted: plain form, no URL, in pages and logs. `check_index.py` runs on the patched checkout before every council round.
4. Target paths and per-page rules. Accepted. Paths are in the decision record. Every new page ends with a `Models used:` line taken from the transcripts (I counted assistant turns per model in both earlier transcripts and in mine). No internal ID, host name or lab qube name appears in any page. Each proof README states the KSM state in a sentence that also states the timing and memory scope. The dom0-key record gives the four security grounds. The two `bug:low` pages say why they are not security issues.
5. Evidence tiers of the 19, and three facts missing from Decision 5. Accepted. The split is 17 reproduced in full, 1 with its conditions confirmed but the failing boot not re-run (#255), 1 that could not run on this system (#712, with the `main` source shown). The three facts are stated as facts next to their logs: the Debian template is affected too, the restore check of #545 completed only in the re-check, and the flow-offload table is not new in R4.4. The capture's provenance (one file, stored under two names, clock 15:27) is stated. The 13 PRs opened on 12 to 14 December are listed under "not covered".

Non-blocking:

- Parent READMEs with stale "not tested" notes. Accepted: both are named in SUMMARY.md as follow-ups for the documentation pass.
- Table duplication and width. Accepted: no regression table on the notes page. The README table uses short link text.
- Hosting folder for the shared re-check logs, excluded files, path scrubbing, line ranges. Accepted except one part. The re-check logs live once, in the install folder under `recheck/`, and other pages link line ranges computed after scrubbing. The installer script with the lab password was never in the tree. Rejected: scrubbing `/srv/...` and `/root/completion-20261212/...` paths. The brief lists what to scrub (host names, addresses, instance IDs, internal run names) and says to keep the lines otherwise as they are. The tracker's own publishing tool has no path rule, and its proof folders already hold such paths (1,846 occurrences of the run directory). A path names no host.
- Clean items and glossary terms. Accepted: the clean checks are enumerated, and the prose uses qube, disposable, disposable template, template and dom0. The capture with a lab name in its title is not published.
- Linguistic notes on PLAN.md. Accepted for the pages: no "verbatim", at most two code names per sentence, one parenthetical per sentence, the actor named when a sentence explains a mechanism.
