# QubesOS/qubes-core-admin#1022: decision

Decision: **keep the code and the test, split into the fix and a tests commit, title to the fix subject** (kind `pr-revision`). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026.

## The PR today

Head c15d3ca2, one commit (+13 -1): one production line and a 12-line test by Claude Opus 5.5 (lane EXP-U5-ver), with a `Co-authored-by` trailer and a message that claimed more than was shown. No comment by a person.

## The code

Owner: `QubesMgmtEventsDispatcher.vm_handler`, which already drops `domain-is-fully-usable` by name (marmarek's 354aa14c); the fix adds `features-request` there. The held rework (lane RESUBMIT-CODE-core-admin-w2c, c1cf21dd, the same tree) only rewrote the message (Claude Fable 5.2). This is what I would write.

| Commit | What |
|---|---|
| 15f36f09 `api/admin: do not send features-request on admin.Events` | `qubes/api/admin.py` |
| 4169ccc3 `tests: check that admin.Events skips features-request` | `qubes/tests/api_admin.py` (needs the fix) |

Tree 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265. `git diff --shortstat`: both 2 files changed, 13 insertions(+), 1 deletion(-).

## Kind, title, reply

`[bug:mid]` kept (availability only). Title `api/admin: do not send features-request on admin.Events [bug:mid]` (the fix subject; the old one wrote "don't"). No reply: nobody asked.
