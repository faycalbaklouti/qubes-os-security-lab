# Round 1 (plan): answers to every point

Author: anthropic/claude-fable-5-2. Result of the round: blocking, 10 blocking points from 3 valid critiques. Every point is answered below; the decision is recorded at the end of PLAN.md.

## anthropic/claude-opus-5-5

Blocking

1. "No configuration-only workaround was tested" is false for finding 04. Accepted. The page for 04 says: the policy change in the proof folder was tested live on one system and closed all three probes; it is a test artifact; four cases in the project's own policy tests fail with it (stated from my own finished unittest log, or from a reading of the test file if that run does not finish); so the page does not offer it as a workaround. The sentence about no tested configuration-only workaround stays only on the 01a and 02 pages.

Non-blocking

- 01a claims reach without a packet. Wording accepted: title and first paragraph state the observation (the hub opened the firewall of a clone that sits on the lead's net qube). A new live run is rejected for this lane: it needs a live qubes-mcp install with a project on a shared bare-metal system, the review already found that the missing packet changes the wording and not the verdict, and this lane publishes existing results. The open point goes into SUMMARY.md for a verification lane, and the page states it under "not tested".
- Exposure-reducing setups under the workaround heading. Accepted: they move to the precondition and limits paragraph, marked as read from the code. The workaround section holds only what was run.
- Patches must not read as the fix. Accepted: the folder is `patch-tested/`, the README says the change is unreviewed and was written for the test, and the fix-state lines link no patch as a fix. The first diff for 04 is marked as incomplete beside the file. Author: the transcripts of the first audit pass are no longer on the lane host, so the author comes from the review that read them ("every patch") and from the note of the first pass itself; SUMMARY.md says that this is the source.
- Finding 02 repeats tracker material. Accepted: the page explains only the qubes-mcp part and links advisory 21, qubes-issues#11324, qubes-desktop-linux-common#84 and its existing proof folder.
- The new folder splits community material. Accepted: its README points to the earlier community pages in folder 02 and under `docs/`.
- Excerpts must be checkable against the full log. Accepted in part. Each excerpt keeps the header lines of its own run log, and the README gives the source file and line ranges with one `sed | cmp` command that reproduces the excerpt. The complete-logs folder gets a `SHA256SUMS` file. Environment lines are not inserted into excerpts, because the run logs don't contain them and an excerpt must not hold lines its source lacks; the environment file is linked.
- The name mapping must not print the original names. Accepted: the READMEs describe roles only.
- New test logs need model and host. Accepted: SUMMARY.md and the `Models used:` line say "tests by", the README names the machine kind and its KSM state, and the four failing cases are visible on the 04 pages.
- Queue items still say sec:mid. Accepted: one line in SUMMARY.md.
- One correction sentence per advisory, the full table only on the notes page. Accepted.
- The 01a advisory links 01b. Accepted.
- An impact sentence that names who is hurt. Accepted.
- "Am I affected?" commands. Accepted in part: read-only commands only. Each page separates commands whose output is in the test logs from commands read from the project's command reference, because this lane has no live qubes-mcp system to run them on.
- Evidence level per row on the notes page. Accepted.
- Internal role words, plan tense, percentages. Accepted for the pages: "the first audit pass", "a second pass on another system", "a review by a second model family"; no percentages; model names only in the `Models used:` line.

## openai/gpt-6.3-astra

Blocking

1. Decisions 5 and 8 overstate the verification of 04. Accepted: the first patch set (two systems, nine normal-use checks) and the complete probe change (one system, the probes and `qmcp check` only) are reported separately, each with its own unit-test result.
2. Scripts and the redaction rule. Accepted in part. The harness scripts are published with role names. The scripts that drove the live runs were not kept in the records of either pass, so they cannot be published; every proof README says so and gives the calls by service name. No README maps a role back to an original name. Every published file is scanned mechanically, and patches are published as plain diffs without mail headers.
3. Unrestricted upstream claim. Accepted: "On 14 December 2026 the qubes-mcp repository had no issue or pull request about this", checked again before handoff. The 02 page links the related Qubes issue and PR and says how their scope differs.

Non-blocking

- Wording for the downgraded half of 01, stated once. Accepted.
- Link each excerpt to its complete run; decisive lines visible; reuse existing folders. Accepted: the existing proof folder for qubes-desktop-linux-common#84 is linked, not copied.
- Advisory numbers, six verdict rows, four observations outside the count. Accepted; numbers are checked again at handoff.
- Effect before quotation; link the documented guarantee. Accepted.
- Tested measures apart from source-review conclusions. Accepted.
- Label the changes as experimental with author and limits. Accepted (author in the `Models used:` line).
- "Checks that found no further problem"; stand-in apart from the real-gateway check; the sample is not exhaustive. Accepted.
- Roles, not percentages; disclosure last. Accepted.
- Final documentation checks. Accepted: render on desktop and phone, link and anchor check, style check on every page, comparison with the raw logs, council round on the combined diff, secret scan.

## ai-gateway/gemini/gemini-4-neon

Blocking

1. Decision 5 overstates live coverage for 04. Accepted, as in the first point above for the other critic.
2. Model names in body text and Gemini-written commit messages. Accepted: only plain diffs are published, no page names a model outside the `Models used:` line, and the first 04 diff is marked as superseded.
3. Scrub rules. Accepted except for `boot_id`. The copy script already maps every identifier the point lists; decision 7 now names them, the script scans every published file with the checker's own internal-name rules, and the policy matrix is parsed as JSON after mapping. `boot_id` stays: published proofs in the tracker carry `boot_id=` lines, the brief's scrub list is host names, addresses, instance IDs and lane names, and the two different values are what shows a reader that the two runs were on different systems.
4. Unit-test logs claimed before they exist; two caveats for 04 and one for 03. Accepted: results are reported only from finished logs, with the display-less GTK errors named. Decision 8 gains the two qualifications for 04 (dom0's journal keeps every qrexec call; the `qubes.Notifications` rule is Qubes OS 4.3's own default) and the caveat for 03 (no log exists of the check on a real Whonix gateway).
5. Models line, lane labels, KSM rule. Accepted: the line lists finding, verification, tested patch, review, tests, text and text review with every model; no lane ID or model name in body text; the KSM sentence names memory deduplication and each page passes the checker.
6. Missing structure. Accepted: the plan lists every path; 01a and 01b share one proof folder and the 01a advisory names 01b as a related gap; the 04 folder puts the complete diff and the policy-parser logs first; the notes page has six verdict rows; the READMEs say that no live runner script was kept; the 02 advisory links the Qubes issue and PR.

Non-blocking

- Two host labels and the `rpm -V` lines of the second system. Accepted in part: the folders are `host-a` and `host-b`; only the first log has a host-name line, which takes the tracker's `<lab-host>` form. The README explains the pre-existing `rpm -V` lines.
- Folder README conventions. Accepted: not-a-QSB note, confidentiality link, short table.
- Title and lead rules. Accepted.
- Check pipeline. Accepted.
- Wording of the plan itself. Accepted for the pages (American spelling, "Qubes OS", short sentences, no possessive on programs). The plan stays an internal note apart from its decision section.
