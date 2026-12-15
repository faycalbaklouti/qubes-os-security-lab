# Plan: security reports for slchris/qubes-salt-config and slchris/qubes-air

## Problem

Both Qubes Air policies let an allowed local qube call the relay's transport service directly, which skips the dom0 prompt and the per-target rules for RemoteVMs: `qubesair.GrpcProxy` in qubes-salt-config (`grpc-policy.sls:160-162`, sec:mid, shown end to end with the v0.2.3 binaries) and `qubesair.SSHProxy` in qubes-air (`30-qubes-air.policy:68`, sec:low, shown up to the relay's SSH transport). Nothing is reported in either repository, and the queued drafts predate the cross-family review, which lowered the SSH one to low and removed three claims. Facts and their placement: `FACTS.md`.

## Decisions

1. Channel.
   - A (chosen): public GitHub issues. Neither repository has a SECURITY.md, and private vulnerability reporting is off in both (API `enabled: false`). The maintainer handles security findings in the open in qubes-air (PR #67 "security: close webhook credential, SSRF and ack findings").
   - B: wait for a private channel. None exists and none is announced.
2. Number of items and where they go.
   - A (chosen): two issues, each in the repository where its fix lands. The qubes-salt-config issue carries the explanation of the cause. The qubes-air issue is short, has its own grounds and example, and links the first for the cause. The fixes are independent: three lines in the current gRPC policy, and one line (or the whole legacy transport) in the SSH policy, whose fate the maintainer has left open (`docs/security-controls.md:641`, "delete or harden"). They also differ in priority and in how far the test went, which one text would have to keep apart sentence by sentence.
   - B: one issue in qubes-air naming both files, tagged sec:mid. One notification. But the sec:mid finding would be filed away from the repository that has the bug, and one thread would carry two fixes with different status.
   - C: both issues in qubes-air, where the maintainer keeps his issues. qubes-salt-config has had no issue so far (92 PRs), but issues are enabled there.
   - Evidence for A: the maintainer splits one review into one issue per work item with cross-references (qubes-air #114 to #120 all come from one performance review and name their dependencies), and he pairs changes across the two repositories as companion items that link each other (qubes-air #90 and qubes-salt-config #3).
   - Order: the qubes-salt-config issue first; the judge then puts its URL into the qubes-air issue.
3. Issue or PR.
   - A (chosen): issue first, PR offered. Removing the allow lines was tested as a policy change, and the qubes-salt-config suite passes 141/141 without them. No patch is ready to send: a PR would be written fresh, with a test that the rendered policy holds no per-caller `qubesair.GrpcProxy` allow, and tested again. For the SSH policy the maintainer first has to decide between deleting and hardening the transport.
   - B: PRs now. The gRPC one is three deleted lines, but both policies document the two-layer assumption in comments and a design note, which the maintainer should confirm is wrong before code changes.
4. Shape.
   - A (chosen): plain paragraphs, no headings, English. (1) What a caller can do, no file names. (2) `Security grounds:` attacker, boundary in the project's words, precondition with the defaults that limit it, `Shown:`. (3) One example: the direct call and its output, then the refusal without the allow lines (at most six lines). (4) Cause: dom0 asks the policy once and runs the rewritten call on the relay, with the qrexec lines and the maintainer's own sentence from `policy.sls:8-10`. (5) Fix direction, what was tested, the limit of the test, the PR offer. (6) One fold with the before and after trace; proof link. (7) `Models used: ...` last.
   - B: the headings of the maintainer's own qubes-air issues (Context, Description, Suggested remediation, Acceptance criteria, Notes). Those are work items he writes for himself; acceptance criteria written by a reporter would prescribe his process.
   - Language: the repositories mix Chinese (qubes-air docs and policy comments) and English (PR texts, issues, qubes-salt-config). Issues and PR texts are in English, so the reports are too; quotes from Chinese comments are translated and marked as such.
5. Titles: the symptom as the operator sees it, naming the caller, ending `[sec:mid]` and `[sec:low]`.
6. Claims held back, from the review: nothing about `qubesair.UnlockData` or `qubesair.RekeyData` running (the agent refuses them); no `qubesair.ConnectTCP` sentence (intended design); no "zone tags"; for the desktop, "reached the agent's desktop socket", with a test listener in place of Xpra; for SSH, "reached the relay's SSH transport", with a stub in place of `ssh`. The hardening remarks about the SSHProxy script stay out (not security).
7. Evidence: one proof folder for both issues (one run covers both), built from the verifier's scrubbed bare-metal log, with role names and without the earlier patches.

## Trade-offs

Two issues cost a second notification and repeat four sentences of grounds; they let each fix be closed where it lands, and keep the stronger claim free of the weaker one's caveats. Issue-first delays a three-line fix by one round trip; it lets the maintainer correct the design note himself.

## What the maintainer would prefer, and why

Two items that link each other, one per repository: that is how he files his own cross-repository work (#90 and #3) and how he splits a review (#114 to #120). Plain prose in English, as in his PR texts.

## Choice

1A, 2A, 3A, 4A, titles as in 5, corrections 6, evidence 7.
