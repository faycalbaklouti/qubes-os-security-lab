# Plan: security reports for alex-schose/qubes-mcp 1.2.0

## Problem

A review of qubes-mcp 1.2.0 (`9bf3b7d`, still `main`) confirmed three security findings, each at low priority: the hub's clone of a lead sits on the lead's gateway with a firewall the hub can write; a `menu-items` value with a path makes dom0 re-tint PNGs outside the qube; `qubes.GetDate` and `qubes.Notifications` tell AI space and the hub which qube names exist. Nothing is reported upstream (0 issues, 1 closed docs PR, 0 advisories), and the queued drafts predate the cross-family review, which lowered the first finding to low and corrected claims in the first and third. Facts and their placement: `FACTS.md`.

## Decisions

1. Channel.
   - A (chosen): public GitHub issues. The repository has no SECURITY.md and private vulnerability reporting is off (API `enabled: false`). `OPEN_QUESTIONS.md` says to discuss "in the qubes-devel design review, the Qubes forum thread, or a GitHub issue", and the README asks for review "from people who know qrexec policy and the Admin API".
   - B: forum thread 41387 or qubes-devel. We have no account in either, and a finding with a trace reads better in an issue.
2. Number of items.
   - A (chosen): three issues, one per fix. The fixes are independent (the clone path, the feature check, the rulebook), and the first and third each need a design choice that the maintainer may answer differently. The project already writes one entry per boundary (CHANGELOG, `OPEN_QUESTIONS.md` items 1-11).
   - B: one issue with three sections. One notification, but three unrelated decisions in one thread and no way to close them one at a time.
   - The anonymity-gate gap of the first finding is not a security claim; it gets one sentence in the first issue because the same fix closes it.
3. Issue or PR.
   - A (chosen): issue first, PR offered. The trust model is "load-bearing. Do not change them without the operator's sign-off" (`CLAUDE.md`, Trust model), and two of the three fixes have more than one reasonable shape. The tested prototypes were written by another model; a PR would be written fresh and tested again.
   - B: open PRs now. Faster for the `menu-items` check, but it decides the design for the maintainer in the other two.
4. Shape of each issue (plain paragraphs, no headings, the project's terms: hub, lead, gateway, rulebook, operator, badge).
   1. What happens, in one or two sentences, with no file or function name.
   2. `Security grounds:` attacker and what they control, the boundary in the project's own words (quoted with `file:line`), the precondition and how common it is, then `Shown:` what the run on Qubes OS 4.3.2 showed.
   3. One example: at most six verbatim lines of the before run (a three-row table for the name probes).
   4. Cause in one or two sentences, with `file:line` at `9bf3b7d`.
   5. Fix direction, what was tested before, after and reverted, and the offer of a PR. The one limit of the claim.
   6. One fold with the observed before trace; a link to the proof page of that issue.
   7. `Models used: ...` last. No further disclosure line: the project has no AI-disclosure rule, and the model line says who wrote what.
   - B for shape: the CHANGELOG's form (a bold lead sentence and one long paragraph). It matches the project's prose but hides the example and the request.
5. Titles: the symptom as the hub or lead sees it, naming the attacker, ending `[sec:low]`.
6. Claims held back, from the review: for the clone, no "default install" (state the precondition), the boundary is the lead's firewall (A8) and not birth egress, and no traffic was sent through the gateway. For the probes, no "zero audit log entries", the "Denied" notice on a hit (from the rulebook, not observed), and that the `Notifications` half copies Qubes 4.3's default rule.
7. Evidence: one proof folder with one page per issue, built from the verifier's bare-metal traces with role names. The prototype patches are not published; each page describes the tested change in words.

## Trade-offs

Three issues cost the maintainer three notifications instead of one; they buy separate decisions and separate closing. Issue-first delays the `menu-items` fix by one round trip; it keeps the maintainer in charge of the trust model. Leaving the prototype patches out means the maintainer cannot read the exact tested diff; the description of the change and the after trace carry the result, and the PR, if wanted, shows the code.

## What the maintainer would prefer, and why

Three short issues, issue first. Evidence: `OPEN_QUESTIONS.md` offers "a GitHub issue" for review input; the trust model reserves boundary changes for the operator's sign-off; the CHANGELOG handles each boundary break as its own entry with its own reasoning (0.9.9 existence oracle, egress retarget).

## Choice

1A, 2A, 3A, shape 4 as listed, titles as in 5, corrections 6, evidence 7.
