# Responses, plan round 2 (critic GPT 6.3 Astra, verdict blocks submission); author Claude Opus 5.5

Option B confirmed by the critic. Code unchanged (tree 259f669e).

## BLOCKING

1. No behavioural reproduction on the PR base. Accepted and done. The real client was built from `main` (`b8c3dd97`) and
   from the commit and run under `dbus-run-session` in a fedora:41 container. A stand-in server answers the first Notify with
   `UnknownError` and the next with an ID. `main`: `NoReply`, panic at :334 `not yet implemented`, client exits, and the next
   call fails with `ServiceUnknown`. Commit: `Failed: failed`, the same PID keeps running, and the next call returns
   `(uint32 102,)`. Files: proof page `revision-2026-12-16/main-repro/` (script, commands, full log); the proof README has a new
   section with these lines. PLAN.md "Tests" lists it.
2. One fold omits commands and regression evidence. Partly accepted. The fold's blocks now each start with their command, and
   the patched block shows PID and restart count before and after. Separate folds for reverted, normal use and `cargo test`:
   rejected. The user's standard of 15 Dec is "Decisive lines only": the testing fold holds three to five sentences and the few
   lines that show before and after, and the full logs stay on the proof page. marmarek asked for concise descriptions in the
   status room the same day. The reverted arm, normal use, the `main` source check and `cargo test` are on the linked page.
3. Overstated visible sentence ("dropping all pending notifications"). Accepted: PLAN.md "Text" now says pending calls lose
   their replies and new notifications can fail until systemd restarts the agent. The body is written again (point 5).
4. Environments in the disclosure. Accepted: the disclosure is now "Written with AI assistance: AI found the bug, wrote the patch
   and description, and ran the tests, and nothing was checked by hand." It names no environments and uses no semicolon.
5. Prose kept from before the final shape review. Accepted: after code council round 3 (shape, tree 259f669e), prose_writer.py
   writes the body again from the updated FACTS.md and the final diff, followed by one cut-only prose round. The proof page's
   model record is updated after that round, and the order is recorded in DECISION.md.

## NON-BLOCKING

1. Reject A. Agreed.
2. `ServerRestart` is precedent only for the generic error. Accepted and corrected in PLAN.md.
3. Reject C and D. Agreed.
4. One fix commit, no new harness in the repository. Agreed. The stand-in server is proof material on our page, not a test
   added to the repository.
5. 0.5 s is an observation. Accepted in PLAN.md. Caveats kept.
6. Screenshots in the spoiler. Rejected for the body: the testing fold is limited to sentences and decisive lines (user,
   15 Dec). The screenshots are on the proof page. KSM state was added to the proof page, and the internal qube name was
   removed from its prose.
7. to 9. Lead and wording. Accepted in PLAN.md "Text" item 1.
10. Title, priority, issue line. Agreed; unchanged.
11. Final shape verdict on the full tree hash. Agreed: round 3 records `TREE`.
