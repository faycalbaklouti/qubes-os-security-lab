# RESUBMIT-V3-notification-proxy: summary (16 Dec 2026)

Writer: Claude Opus 5.5 (the writer gate found Fable unavailable at start, `family.note`).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T02:40Z
guide read: qubes-notification-proxy 2026-12-16T02:40Z

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#24](https://github.com/QubesOS/qubes-notification-proxy/pull/24) [bug:low] | rewrite (smaller): the arm no longer makes up the message "Notification rejected by dom0" | 1 (`c2bb0bf0`, tree `259f669e`), replaces `ba5b801d`; no test commit, because the client binary has no test module | 11+/1- -> 8+/1- | `cargo test` 8 passed on main and commit; `-D warnings` release build; bare-metal stock/patched/reverted run; `dbus-run-session` source check of main and commit | `proof-for-publish/QubesOS__qubes-notification-proxy__24/` (new `revision-2026-12-16/`, `main-repro/`) | `JUDGE-QUEUE/items/RESUBMIT-V3-notification-proxy-PR-24.json` (pr-revision, updated 05:15Z) |

## Answer to the pre-judge's hold (16 Dec, 04:50-05:16Z)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T04:50Z

- Hold: no PLAN.md and no plan round. Done: `PR-24/PLAN.md` lists options A-E with their trade-offs and the maintainers'
  preference with evidence. The plan council `COUNCIL/RESUBMIT-V3-notification-proxy-PR-24-plan/` ran rounds 1-3 with
  GPT 6.3 Astra, and every round chose option B, the current tree.
- Plan round 3 ended `blocking` on two presentation points: one plain fold per run, and the screenshots in the testing
  spoiler. Both were accepted and applied. Round 3 is the council cap, so a confirming plan round 4 needs the orchestrator's
  GRANT-ROUND-4; this is noted in the queue item.
- New proof asked for in plan round 2: the real client built from `main` and from the commit, run under `dbus-run-session`
  with a stand-in server that answers `UnknownError`. On `main`: panic at :334, the client exits, and the next call gets
  `ServiceUnknown`. With the commit: `Failed: failed`, the client keeps running, and the next call returns an ID.
- Shape round 3 after the plan: `ship`, tree `259f669e` unchanged; the code, commit and bundle did not change.
- Body written again by prose_writer.py (Claude Fable 5.1) from the new FACTS.md. Prose rounds 2 and 3 (GPT 6.3 Astra) were
  clean, and body.md is round 3's cut text. Between the rounds I joined two sentences so the testing fold has five sentences.
  The title is unchanged and was in both prose rounds.
- style-check: body 0 FAIL, 0 WARN. Proof README (`--kind issue`) 0 FAIL, 18 WARN: long sentences in the version and file
  lists, the verbatim log lines of the new source-check section, and the one-line model list. I removed a sentence about the
  KSM state that raised FAIL `internal`; the raw run log still records it.
- The memory note about this PR (from an earlier session) described the old tree; it is corrected.

## PR #24

- Duplicates: none. Our only notification-proxy items are this PR and qubes-issues#11355, which it fixes. No earlier rework
  of this PR was in the queue, done or held.
- State read: open, no review, no comment, no label, head `ba5b801d`. No reply needed.
- Decision and owner note: `PR-24/DECISION.md`. Shape round 1 (GPT 6.3 Astra) said `shrink`. `Server::notify()` drops the
  error name, and `UnknownError` covers failures that aren't a rejection by dom0, so the message was removed. Round 2 said `ship`
  on tree `259f669e78fe761f9aff01808541f0b0db41f881`.
- End-to-end test: perf2bm (bare-metal Qubes OS 4.3.2, KSM off in dom0, dom0 unchanged), 16 Dec 02:59-03:01 UTC, under
  `LOCK.display`. The throwaway `e2e-rv3n24` and `e2e-rv3n24-tpl` were removed ("0 left"). Stock and reverted agents: `NoReply`,
  a panic and a restart, and the next notification is not shown. Patched agent: `Failed: failed`, same PID, next notification
  shown. The screenshots were checked by eye.
- RPM: commit cherry-picked onto `v1.1.2-r4.3` (clean), fc44 build on aws with the 12 Dec script; lab build dir `build/`.

## style-check

- commit-msg: 0 FAIL, 0 WARN (the old `client:` subject raised WARN `prefix`, so the prefix was dropped).
- shape: 0 FAIL, 0 WARN.
- pr-body: 0 FAIL, 1 WARN `lead: the first sentence names code`. Kept: the reader is the package maintainer. This
  repository's own single-commit PR bodies are their commit messages, and they name the code the same way (ex1-ex3, guide §6).
- proof README (`--kind issue`): 0 FAIL, 12 WARN. Most are long or identifier-dense sentences in the file and version lists,
  and the semicolons in the one-line per-step model list, which must stay on one line. The `models-line` WARN says the list
  belongs on the proof page, and this is the proof page. The disclosure sentence is long because it names each step.

## Models used (from this lane's transcript; no refusal fallback answered)

| step | model |
|---|---|
| finding | an earlier AI audit session, model not recorded (RESUBMIT-ATTRIB) |
| first head `ba5b801d` | Claude Opus 5.5 (RESUBMIT-ATTRIB, session ses_da129a3ddffegzxfKTUxPNwvpC) |
| revision code and commit message | Claude Opus 5.5 (this lane) |
| shape review | GPT 6.3 Astra (rounds 1 and 2) |
| build, tests, bare-metal run, proof README | Claude Opus 5.5 (this lane) |
| PR body (16 Dec, after the hold) | Claude Fable 5.1 via prose_writer.py (clean context); cuts and reader test by GPT 6.3 Astra (prose rounds 2 and 3); one joined sentence and the disclosure sentence by Claude Opus 5.5 (this lane) |
| plan and plan responses | Claude Opus 5.5 (this lane); critic GPT 6.3 Astra (plan rounds 1-3) |
| source check of main and commit | Claude Opus 5.5 (this lane) |
| shape review after the plan | GPT 6.3 Astra (round 3) |
| DECISION, FACTS, push.md, queue item | Claude Opus 5.5 (this lane) |

## Hold round 2 answered (2026-12-16)

Plan round 3 accepted by the orchestrator (ORCHESTRATOR-DECISIONS.md). RESPONSES.md added for prose rounds 2 and 3. body.md unchanged (= cut-body-r3.md; the lab copy carries only the publisher permalink replacements). Round 3 reader quote kept: it names which replies the new arm handles. Item requeued in place; tree 259f669e unchanged.
