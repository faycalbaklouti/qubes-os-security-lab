# Round 2 (prose, on docs.patch): answers to every point

Author: Claude Fable 5.2 (route anthropic/claude-fable-5-2, later ai-gateway-anthropic/claude-fable-5-2). Result of the round: blocking, 15 blocking points from 3 valid critiques. All are accepted. The pages were revised and round 3 runs on the new docs.patch.

## openai/gpt-6.3-astra

Blocking

1. Advisory 03 and the probes proof overstate which calls tell names apart. Accepted. Both first paragraphs now say that the exit code can depend on whether the target name exists, and that the result depends on the caller and the service. The tables have a "The hub" column with "not probed" for the hub's clock call, and the second table of the proof names the targets in each row.
2. Unverified self-check in advisory 03. Accepted. The paste-ready commands are gone. The page says that the logs keep results and not command lines, describes what the test did, names the Whonix exception, and points to the two `qmcp` lines (`qmcp version`, the `policy file:` line of `qmcp check`), which are in the install logs.
3. Advisory 01 described the tested change as unconditional. Accepted. Advisory, proof and notes say "in normal mode, the only mode tested" (the diff refuses only when `_hub_mode()` is false).
4. Advisory 02 gave both demonstrations to both systems. Accepted: "Both showed a change to a test image in the dom0 user's home directory, and the second also to a menu icon of a qube outside AI space."
5. Release coverage inferred from an open PR. Accepted. The page names the tested package (`qubes-desktop-linux-common-4.3.1-1.fc41`), says other versions were not tested, and calls the Qubes OS change proposed.
6. "284 tests" without a published source. Accepted. The number is removed; the row says the window tests are part of the unit tests whose logs are published.
7. Test suites described as if only production code changed. Accepted. The notes page and the audit-runs README say that the first patch set also replaces the dummy values of three tests, adds policy cases and changes two existing policy checks, and that the two passing runs do not check the same assertions. The first pass's pytest logs are described as different selections, with their passed, failed and skipped counts, and no longer appear under corrected claims.
8. Hidden-project stop and gateway effects overstated. Accepted. "The log of the first system shows the anonymity gate stopping the hidden project in the same step. The log of the second system ends before that message." For the gateway: the source suggests that a caller could see whether it runs and occupy client slots; neither run tested that.
9. Quoted promises without links. Accepted. Each quoted guarantee links its passage at the audited commit: the policy file (lead firewall), the README (caveat, firewall of a lead, example setup, visible anonymous project, invisibility, name channels, hidden projects, journal), the changelog, and the code (feature keys, refusal message, docstring of the check). The design file of the project is not linked, because its file name is a model name and the checker's model-name rule fails on it; the same statements are in the README, the policy file and the code, which the pages now quote instead. Proofs and notes point to the advisories for these references.

Non-blocking

- Keep the structure, ratings and links to the Qubes OS side. Kept.
- Excerpt example once in the shared proof. Done there. It is also once in each finding's README, because another critic asked for that and each proof folder has to stand alone.
- Openings bury the limits. Accepted: each advisory opens with attacker, effect, what the agent controls, boundary, precondition and result; mechanism moved below.
- "Controls the services". Accepted: "The agent controls the requests that the hub sends to dom0."
- "Can't guess" and "every 1.2.0 install". Accepted: "makes guessing impractical"; applicability is the default policy file of 1.2.0.
- Clearnet sentence beyond the evidence. Accepted: "The test checked the tags. It did not test a connection." The reasoning now reads: the clone sits behind the anonymizing net qube, and qubes-mcp gives the hub no way to change that net qube or its upstream.
- Whitespace-only case. Accepted: "With it the service refused the tested path values and accepted an ordinary menu entry."
- Template README opening. Accepted: it leads with the result, then the two systems.
- Internal vocabulary. Accepted: "marked as blocked and stopped", "takes out of the guarded state", "the gate skips the clone". Literal tag names stay in the proofs.
- Headings. Accepted: "Regression checks"; the corrected-claims table became a list.
- Awkward sentences. Accepted: "Each finding's proof folder links its excerpts to these logs."
- "Three results" and the self-target. Accepted, see blocking point 1.
- Provenance claims. Accepted: "the run logs that the audit kept"; the substitutions are described once, in the audit-runs README under "What the copy step changed", and the five proof READMEs link there.
- Warnings and backups. Accepted: the check after the first patch set ended GREEN with warnings (one and three), and the uninstaller kept its rollback backups (four and five).
- "Not reported yet". Accepted: "This tracker has no record of a report to the project."

## anthropic/claude-opus-5-5

Blocking

1. Re-tint bound too wide. Accepted. Advisory 02 and the notes page scope the claim to the two tested path shapes and say that a single `../` was not tried, with the pointer to advisory 21.
2. "284". Accepted, as above.

Non-blocking

- Hub self-probe in the table. Accepted ("not probed").
- Finding and advisory numbers. Accepted: one sentence under the findings table.
- "The five tested changes". Accepted: "all five test changes of this audit applied", with the link to the audit-runs folder, which calls them the first patch set.
- "Anonymous mode". Accepted: explained as the install-wide setting, with what the runs used.
- The sed command. Accepted: one working example per README (each was run).
- "Of" chains. Accepted for qubes, people and the project ("the clone's firewall", "the lead's net qube", "the project's README", "the hub's clone tool"); "of" stays on programs and files.
- S6 in advisory 01, T1 in the template README, W7 in advisory 03. Accepted.
- Placeholder and stdin in advisory 03. Moot: the commands were removed (blocking point 2 of the first critic).
- "Run commands as root" is a policy fact. Accepted: linked to the policy rule.
- The page's file name carries the internal audit ID. Kept, because the brief fixes the path; raised in SUMMARY.md for the orchestrator.
- The WARN on the model line. Answered in SUMMARY.md.

## ai-gateway/gemini/gemini-4-neon

Blocking

1. "284". Accepted, as above.
2. Two-system coverage in advisory 02. Accepted, as above.
3. Self-check and fix check in advisory 03. Accepted. No paste-ready probe; the Whonix exception is stated; "How to check a fix" names every row of the table (clock service from a lead, clock service from the hub, notification service from each caller), says that the first change passed one and failed the others, and describes the handshake-then-close probe with the note that its invocation was not kept.
4. Evidence tiers of the memory and CPU observation. Accepted: the memory value was run live; the missing limit for the CPU count is read from the code and was not run.

Non-blocking

- Repository, tag and commit on each advisory and the folder README; commit link for sdwdate-gui. Accepted.
- Log names and spliced lines. Accepted: names are explained where they appear, omitted lines are marked `[...]` or the blocks are split, and the `7.` line is explained.
- Three ways a fix can show. Accepted.
- Hidden leads in the `qvm-ls` list, placeholders. Accepted (`<CLONE>`; the hub name placeholder went with the commands).
- "The five tested changes" unlinked. Accepted, as above.
- Three changed tests of the menu change. Accepted, in advisory 02 and its proof.
- Reach of the notification probe, stopped and held qubes, `dom0`. Accepted: the summary sentence under the table, and two parser details in advisory 03 and in the proof.
- Second system's extra run; normal-use checks with the complete change. Accepted, in "How" and "Not covered".
- `rpm -V` baseline of both systems; `mcp-control`, `ai-alpha-lead`, `fedora-44-xfce`. Accepted.
- T1 in the template README, W12 on the notes page, W1 "controls". Accepted.
- S6 and the semicolon. Accepted.
- S2, S3, W3, W7, S7 list. Accepted for every sentence named; the remaining low-level prompts of the checker are passives and subjects where the object is the topic, which D0 allows.
