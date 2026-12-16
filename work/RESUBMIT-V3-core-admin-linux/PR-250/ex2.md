Fix interrupting update

When SIGINT is sent during last qube in a given group (admin,
template/standalone, derived), given group isn't really interrupted, so
none of the returned update status is FinalStatus.CANCELLED. This meant
that update cancel request was canceled in practice and the update
proceeded to the next group uninterrupted. And also that overall exit
code didn't inform about the cancellation request.

Fix this by returning EXIT.SIGINT if SIGINT was received, instead of
checking if any update was actually cancelled.  And then check for the
EXIT.SIGINT status between update groups.

Fixes QubesOS/qubes-issues#10900
