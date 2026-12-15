# QubesOS/qubes-core-admin#1022: decision

Decision: **keep the code and the test, replace the commit for its message.** The tree stays
6b71803c. One force-push.

Read on 14 Dec 2026 (13:52 and 20:02 UTC): head c15d3ca2 on base d6f47cb4, one commit, `2 files
changed, 13 insertions(+), 1 deletion(-)`. No review, no inline comment, no comment by a person
(one Codecov comment). No qubes-issues ticket exists for it. Main a9419362 (14 Dec) still sends the
event, and the branch merges cleanly there. release4.3 is affected too, and the commit applies there.

## Why the code stays

- Owner: `QubesMgmtEventsDispatcher.vm_handler` (`qubes/api/admin.py:70`). It alone decides which
  qube events `admin.Events` sends, and it already drops internal events by name. The PR adds
  `"features-request"` to the tuple that holds `"domain-is-fully-usable"`: 1 non-test line. This is
  what I would write.
- Precedent: Marek's 354aa14c, "api/admin: don't send internal events in admin.Events", added that
  list. `features-request` is documented as an event for extensions (`doc/qubes-features.rst`).
- Test, 12 lines: `test_278_events_skip_features_request` calls `vm_handler` with a
  `features-request` and then with a normal event, and checks that only the normal one is sent. It
  fails with the base code.
- Alternatives dropped: a client-side fix (leaves data a qube controls in every listener's stream
  and is another repository), and sending the event without its argument (keeps an event nobody
  consumes).

## What changed, and why

Only the commit message. The 12 Dec commit carried `Co-authored-by: sisyphus-dev-ai`, which we no
longer add, and its text said more than was shown ("ends qvm-start-daemon and other qubesadmin
event listeners"). The new message names `qvm-start-daemon`, says that qubesd builds the argument
from what the qube writes to its QubesDB, and says why the listener doesn't recover.

## Kind

The shown effect is that a dom0 service stops (qubes started afterwards get no GUI daemon until the
user logs in again). That is availability only, so the title tag stays `bug`.

## Size

Before and after: `2 files changed, 13 insertions(+), 1 deletion(-)` (the same tree).

## Council

Plan round, two patch rounds and the shape round: see RESPONSES.md of each round and SUMMARY.md of
the lane.
