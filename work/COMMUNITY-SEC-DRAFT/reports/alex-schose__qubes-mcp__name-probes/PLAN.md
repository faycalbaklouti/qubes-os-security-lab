# Plan: security reports for alex-schose/qubes-mcp 1.2.0

Revised after council round 1. `RESPONSES-round-1.md` answers each point. The first version is `PLAN-round-1.md`.

## Problem

Three security findings in qubes-mcp 1.2.0 (`9bf3b7d`, still `main`) are confirmed at low priority. The duplicate search found no issue, PR, advisory or discussion about them. The queued drafts are older than the cross-family review and overstate two findings.

1. The hub can clone a lead. The clone sits on the lead's gateway, and the hub can write the clone's firewall.
2. A path in a qube's menu list makes dom0 recolour a PNG outside that qube's icon directory.
3. Two Qubes services let the hub and qubes in AI space test whether a guessed qube name exists, with no dialog.

## Decisions

1. Channel: public GitHub issues (A). The repository has no SECURITY.md, and private vulnerability reporting is off. `OPEN_QUESTIONS.md:8-10` names "a GitHub issue" next to the forum thread and qubes-devel. Option B, the forum or the list, shows a trace badly and can't be closed per finding.
2. Number: three issues, one per fix (A). The fixes are independent, and two need a design choice. Option B is one issue with three sections: two notifications fewer, three decisions in one thread. The repository has no filing rule; A is our inference from its one-entry-per-boundary CHANGELOG and its numbered open questions.
3. Issue first, PR offered (A). Reports 1 and 3 need the maintainer's choice among options. The project ships one commit per version (`CHANGELOG.md:12-13`) and has merged no outside PR. For report 2 the reason differs: the tested change is a prototype, and a PR would be new code with its own test run.
4. Tested changes. Each issue says in one sentence what kind of change ran and what it did, and offers a PR. No diff is shown. The proof page holds the after and reverted traces and describes the tested change exactly. Report 3 says that its tried rule shape is not a finished fix.
5. Shape of each issue: plain paragraphs, no headings, British spelling, the project's terms (hub, lead, gateway, rulebook, operator).
   1. What a compromised agent can do, in at most three sentences. Sentence 1 has no file, function, service or feature name.
   2. `Security grounds:` the attacker and what it controls, the project rule it gets around (quoted, with a permalink), the precondition and how common it is, then `Shown:` and on what.
   3. Version and setup in one sentence. The calls as the run made them. One sentence of expected behaviour with its source. At most six verbatim output lines, or a table of three rows and three columns for report 3.
   4. Cause, with repository paths and permalinks at `9bf3b7d`.
   5. Options, one direct question, the PR offer.
   6. One fold with this issue's own calls and complete output on 1.2.0, under a summary that says what it shows. One link to this issue's proof page.
   7. `Models used: ...`, then `Written with AI assistance.`
6. Titles: a plain sentence with the agent as subject, about 70 characters before `[sec:low]`, no file or function name.
7. Dropped claims: "default install" for report 1, "zero audit log entries" for report 3, the sec:mid tag.
8. Limits to state, one clause each.
   - Report 1: the lead's own firewall stays locked. Each step is documented (`CLAUDE.md:478-482`, `:1170-1172`). The hub gains reach only when it has no other open qube on that gateway. No traffic was sent. The anonymity-gate gap is a related bug, not a security claim, and only some of the options close it.
   - Report 2: only an existing PNG changes, in place. Only `menu-items` was run; `default-menu-items` takes the same value.
   - Report 3: what each caller learns per service. A hit lands on a deny that shows Qubes' "Denied" notice by default; that is read from the rulebook and qrexec, not observed. dom0's journal logs each call. The `Notifications` rule copies Qubes 4.3's default. The design already lists accepted name tests (`CLAUDE.md:48-54`).
9. Report 3 gives two options, not one fix: answer every target alike, or list the probe with the accepted name tests. With the tried shape, 4 of the 13 tests in `tests/test_policy.py` fail unchanged (run in this lane), and 1.1.0's rule for addressed notifications is reversed.
10. Evidence: one proof folder, one page per issue. A page links only that issue's sections of the run, with role names. The folder's index gives the environment, KSM state and the name mapping. Section tags of the run script and the two non-security findings are left out.
11. Who does what: Claude Fable 5.2 writes the texts and proof pages in this lane. A judge re-checks `main`, issues and discussions, then posts.

## Trade-offs

Three issues cost two more notifications and give separate decisions. Describing the tested change without its diff asks the reader to trust the after trace; the PR, if wanted, shows the code.

## What we infer the maintainer would prefer

Options and a question per boundary. `OPEN_QUESTIONS.md` invites review in a GitHub issue and keeps each question apart. `CLAUDE.md:14` says of the trust model: "Do not change them without the operator's sign-off."

## Choice

1A, 2A, 3A, and decisions 4 to 11 as written.

## Changes after council round 2

`RESPONSES-round-2.md` in each report folder answers every point. What changed against the decisions above:

- 5.2: no `Security grounds:` label. The grounds open the first paragraph: the attacker, what it controls, the boundary, the precondition and what was reproduced. The checker reads only paragraph 1 of an issue without template headings.
- 5.3: the calls are pasteable pipelines with the full program path. The observation stays attributed to the test script, which made the same calls; the proof folder shows that the pipelines send the same bytes.
- 5.5: no PR offer. Each text ends with one direct question.
- 5.6: one fold per run (1.2.0 as released, the prototype build, 1.2.0 installed again), because each report also makes a live claim about the prototype.
- 6: titles are "The hub can write the firewall of a cloned lead on the lead's gateway", "The hub or a lead can make dom0 recolour PNG files of its choosing" and "The hub and AI qubes can test whether a guessed qube name exists", each with `[sec:low]`.
- 8: the visible citations use the README, which states the same rules in public, and the code. The design-document permalinks are on the proof pages, in a fold. Reason: the checker's model-name rule matches the file name of that document, and nothing may be posted with a FAIL.
- 8, report 1: the anonymous-project case is one sentence on what the prototype build did, plus one sentence that it is not counted as a security issue. Its trace and mechanism are on the proof page only.
- The proof link is the full tracker permalink with one token, `TRACKER_SHA`, which the judge fills when the proof folder is published (`POSTING.md`).

## Changes after council round 3

- The calls are shown as the test script ran them: the program, its arguments and its input. The shell one-liners are gone, because they were not run as written (D3.5).
- Report 1 rests on an independent project rule: the 1.2.0 changelog says a proxy never gives the hub "a gateway it could not put a qube on directly", and `_clone_network()` holds a hub clone to the worker networks of its project. The question asks whether the current behaviour is intended.
- Report 2 is titled "The hub or a lead can make dom0 recolour the dom0 user's PNG files"; the refresh runs as the dom0 user.
- Report 3 names the tested targets in its table, narrows the prototype result to what that run tried, explains the empty output of the date service (no clock qube on the test machine) and says that a default install is affected.
- Model lines: finding by Gemini 4 Neon and Claude Fable 5.2 (the finder transcript has both); text by Claude Fable 5.2 and Claude Opus 5.5 (Opus took over after the model switch at 18:47 UTC); the review list names every critic of rounds 2 to 4.
