# PR-24 decision: rewrite (smaller), one commit, new body

PR: https://github.com/QubesOS/qubes-notification-proxy/pull/24, head `ba5b801d01a25a20a3f5370d48ffc30c6a1931dd` (read 16 Dec 2026 from the
GitHub snapshot taken 01:58Z and by `git fetch origin pull/24/head`), base `main` at `b8c3dd971f21` (unchanged since 10 Nov).
State: open, no review, no comment, no label. Nobody asked for a change, so no reply.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T02:40Z
guide read: qubes-notification-proxy 2026-12-16T02:40Z (code skill references/repos/qubes-notification-proxy.md)

## Owner note (C1.2)

1. Owner: the reply loop in `client_server()` (`src/bin/notification-proxy-client.rs`), which holds the map from call sequence
   number to the waiting D-Bus method's oneshot sender (`server.lock().await.map`). Each `ReplyMessage` arm takes its sender out of
   that map and answers it. The `UnknownError` arm was `todo!()`, so the whole agent panicked.
2. Existing code that already does the job: the `DBusError` arm (remove the sender, `send(Err(...))`) and the conversion in
   `Server::notify()` (line 218), which turns every `Err((_name, message))` into `zbus::fdo::Error::Failed(message or "failed")`.
3. Siblings: `Id` and `DBusError` answer one call the same way; `ServerRestart` answers every pending call with
   `Err(("Server died", None))` and leaves the loop. The server sends `UnknownError` for any `zbus` error that is not a D-Bus
   method error (`notification-proxy-server.rs:163-171`): its own checks (the category check returns
   `zbus::Error::MissingParameter("Invalid category")`, `src/lib.rs:683-701`) and non-method failures of the call to the real
   notification daemon (`src/lib.rs:747-759`).
4. Places this patch changes: that one match arm.

Duplication count (C3.7): "`.map.remove(&sequence).expect(...).send(...)` reply arms": 2 on base (`Id`, `DBusError`), 3 on head.
The third arm follows the file's existing idiom; folding the three into a helper would be a refactor of code the bug doesn't need.

## Why rewrite

The PR's arm sent `("org.freedesktop.DBus.Error.Failed", Some("Notification rejected by dom0"))`. The shape round (round 1,
GPT 6.3 Astra, `shrink`) pointed out, and the code confirms, that `Server::notify()` drops the name, and that `UnknownError` also
covers failures that are not a rejection by dom0, so the message claimed a cause the client cannot know. The arm now sends
`Err((String::new(), None))`: the caller gets `org.freedesktop.DBus.Error.Failed` with the message `failed`, through the existing
conversion. `git diff --shortstat` against `main`: PR head 11 insertions, 1 deletion; revision 8 insertions, 1 deletion.

Tests: the repository's unit tests live in `src/lib.rs` and cover only the server's validation; the client binary has no test
module or fixture. A test for this arm would need a new harness around the qrexec loop (C3.2, C4.3), so the PR stays one commit
with no test commit; the standard "tests in their own commits" has nothing to split. `cargo test` (8 passed) on `main` and on the
commit; the behaviour is checked end to end on bare metal.

## Who wrote the code

The PR commit (9 Dec, with a `Co-authored-by: sisyphus-dev-ai` trailer) has no lane transcript on aws2. The attribution record
(lab host `RESUBMIT-ATTRIB/attribution.json`) gives it to Claude Opus 5.5 in the OpenCode session "Prepare & CI-verify all
remaining QubesOS PR branches on aws" (ses_da129a3ddffegzxfKTUxPNwvpC). This lane wrote the arm again by hand on a fresh branch
from `main` (Claude Opus 5.5, 16 Dec), first identical to the PR (tree b6d90005), then reduced after shape round 1.

## What changes on the branch

- Commit `c2bb0bf04f4af8d61f3111113d2645bddf5cfcc7`, tree `259f669e78fe761f9aff01808541f0b0db41f881`, parent `b8c3dd971f21`;
  shape round 2 (GPT 6.3 Astra): `ship` on that tree.
- Commit message: no `Co-authored-by` trailer (user, 14 Dec); no `client:` prefix, since this repository's subjects don't use
  component prefixes (guide section 5; style-check WARN `prefix` on the old subject); one passive sentence names the actor.
- Title: `Return an error instead of exiting on UnknownError [bug:low]` (commit subject plus the existing tag).
- Body: rewritten by prose_writer.py from FACTS.md. End-to-end proof re-run on the new tree (the D-Bus message changed).

Kind: `pr-revision`.

## Plan council and order of the rounds (answer to the pre-judge's hold, 16 Dec ~05:00Z)

The pre-judge held the item because there was no PLAN.md and no plan round. The real order was: code written, shape rounds 1
and 2 (02:49-02:53Z), then PLAN.md and the plan council (from ~05:00Z), then shape round 3 on the same tree, then the body
written again.

- `PLAN.md`: options A (keep the PR head's made-up message), B (answer the call with a plain error; the current tree), C (server
  sends `DBusError`), D (accept `x-vendor.` categories), E (helper for the three reply arms), with the trade-offs of each and
  the maintainers' preference with evidence (the `Id` and `DBusError` arms in Demi's `be249891`; `ServerRestart`'s generic
  `Err(("Server died".to_string(), None))` reaching callers as `Failed: failed` through :218).
- Plan council (`COUNCIL/RESUBMIT-V3-notification-proxy-PR-24-plan/`, GPT 6.3 Astra each round): every round chose B. Round 1
  blocked on order, test assertions and text structure. Round 2 blocked on a behaviour check of `main`, the folds, a visible
  overstatement, the disclosure and the order of text and review. Round 3 blocked on separate folds per run and the
  screenshots in the spoiler. Every point is answered in each round's RESPONSES.md, and all of round 3's points were accepted
  and applied. Because round 3 is the last round, the plan record ends `blocking`: a confirming round 4 needs the
  orchestrator's GRANT-ROUND-4.
- New proof from round 2: `main` (`b8c3dd97`) and the commit as source, with the real client under `dbus-run-session` and a
  stand-in server answering `UnknownError` (proof page `revision-2026-12-16/main-repro/`). `main` panics at :334 and exits,
  and the next call gets `ServiceUnknown`. With the commit, the call gets `Failed: failed`, the client keeps running, and the
  next call returns `(uint32 102,)`.
- Shape round 3 (`COUNCIL/RESUBMIT-V3-notification-proxy-PR-24/round-3/`, GPT 6.3 Astra): `ship`, no blocking points, tree
  `259f669e78fe761f9aff01808541f0b0db41f881` (TREE recorded). The code and commit are unchanged; `git diff --shortstat`
  stays 8+/1-.
- Body: written again by prose_writer.py from the new FACTS.md after shape round 3 (the writer ran on Claude Fable 5.1), then
  prose round 2 (`COUNCIL/RESUBMIT-V3-notification-proxy-PR-24-body/round-2/`).
