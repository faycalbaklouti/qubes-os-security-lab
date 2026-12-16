# RESUBMIT-V3-notification-proxy: summary (16 Dec 2026)

Writer: Claude Opus 5.5 (the writer gate found Fable unavailable at start, `family.note`).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T02:40Z
guide read: qubes-notification-proxy 2026-12-16T02:40Z

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#24](https://github.com/QubesOS/qubes-notification-proxy/pull/24) [bug:low] | rewrite (smaller): the arm no longer makes up the message "Notification rejected by dom0" | 1 (`c2bb0bf0`, tree `259f669e`), replaces `ba5b801d`; no test commit, because the client binary has no test module | 11+/1- -> 8+/1- | `cargo test` 8 passed on main and commit; `-D warnings` release build; bare-metal stock/patched/reverted run | `proof-for-publish/QubesOS__qubes-notification-proxy__24/` (new `revision-2026-12-16/`) | `JUDGE-QUEUE/items/RESUBMIT-V3-notification-proxy-PR-24.json` (pr-revision) |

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
| PR body | Claude Opus 5.5 via prose_writer.py (clean context); cuts and reader test by GPT 6.3 Astra; one restored untested-scope phrase and the disclosure sentence by Claude Opus 5.5 (this lane) |
| DECISION, FACTS, push.md, queue item | Claude Opus 5.5 (this lane) |
