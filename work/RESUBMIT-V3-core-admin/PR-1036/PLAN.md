# Plan: QubesOS/qubes-core-admin#1036 after shape round 1 ("shrink")

Written by Claude Opus 5.5, 16 Dec 2026, before any code change. Item RESUBMIT-V3-core-admin-PR-1036-rework.

## Problem

A temporary firewall rule stays in the net qube's QubesDB after a suspend, because its expiry timer runs on the event loop's clock, which stops during sleep. The fix saves, at `internal.SuspendPost` and before any qube resumes, the firewall of every qube that has a rule with an end time (`Firewall.save()` drops expired rules and re-arms the timer). Shape round 1 (GPT 6.3 Astra) asked to move that save out of its own loop into the existing resume loop, because the new loop repeats that loop's `AdminVM`/`LocalVM` filters.

## Options

A. Keep the separate step (the shipped code of the live proof): a commented block that walks `self.app.domains` with the two filters and saves, placed before "first resume/unpause VMs". 15 non-test lines.
- For: it follows the form of both functions, which keep one block per concern, in order, each with a "first"/"then" comment. Maintainer-merged examples are Ben Grande's preload step (its own loop at lines 304-306 and 464-465), Ali Mirjamali's previously-paused bookkeeping (its own pass over `self.app.domains`, lines 308-315, merged by marmarek), then the notify, suspend and resume loops (https://github.com/QubesOS/qubes-core-admin/blob/e4f81ba169bc5cd467c26ab9cf7f2970497a07af/qubes/api/internal.py#L299-L470). "Before any qube resumes" is visible from the code's order, and the block is exactly what the published live proof ran (three arms with S3, `proofs/QubesOS__qubes-core-admin__expire-on-resume`, tracker a66993cb).
- Against: the two filter lines appear a fifth time (4 on the base), and `self.app.domains` gets one more pass (C3.7 says to extend an existing loop; the repository guide's Avoid list cites marmarek on our #999 against extra passes).

B. Move the `try` block into the resume loop, after the two filters and before the `previously_paused` check. About 10 non-test lines.
- For: one loop, no repeated filter lines, and the same calls. `asyncio.create_task()` runs nothing before the `await` after the loop, and each qube's save comes before its own resume.
- Against: the firewall step sits under the comment "first resume/unpause VMs", and its guarantee for other qubes (the net qube) depends on there being no `await` inside that loop, which only a comment can say. `qubes/api/internal.py` changes, so the published live proof no longer covers the shipped code. A new live run needs S3 on a private nested lab, because suspending a shared lab freezes other lanes' qubes. Today aws3 and aws4 don't answer ssh, and e2e1 reports `CAPACITY WAIT` for a lab of the size the earlier run used.

C. A helper that yields the local non-admin domains, used by every loop of both functions: a refactor of maintainer code beyond the bug (C1.4, C3.2). Rejected.

## Maintainers' preference, with evidence

- For one place per filter: marmarek on QubesOS/qubes-core-admin#999 objected to iterating three times over the rules and to code that duplicates `save()` (https://github.com/QubesOS/qubes-core-admin/pull/999). That was about passes over the same rules to compute the same thing inside `Firewall`.
- For a step per concern: the merged history of these two functions. A new concern was added as its own block (2d553d45, Ali Mirjamali; 78aacd1f, Ben Grande), and a new condition shared by all steps was added to every loop (ec5e1b24, marmarek, "Skip RemoteVM when suspending the system"). That last one is the exact pattern behind the "fifth copy" of the filter lines.

## Choice (before the round)

A: it is the form this function's maintainers use for a new concern, and it ships the code that was proven end to end. B saves 5 lines, has no behaviour gain, and would ship code without the live run until a lab is available. The answer to the round-1 point is recorded in its RESPONSES.md. If this round names maintainer evidence for B that I have missed, B is written and the patched arm is run again once a private lab has room.
