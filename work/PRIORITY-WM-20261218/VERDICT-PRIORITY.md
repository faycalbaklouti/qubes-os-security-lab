Model: Gemini 4 Neon (ai-gateway/gemini/gemini-4-neon, reasoning xhigh)

FINDING: WM-01
KIND: bug
PRIORITY: low
ROUTE: 3
Sharing one _NET_WM_USER_TIME_WINDOW per qube in qubes-gui-daemon (0931476) breaks xfwm4 focus stealing prevention on later windows and after any close (5/5 each, 1/1 keystroke captured, 0/13 controls). But it crosses no isolation boundary that Qubes OS promises, because default Qubes focuses every new qube window by design (#9822, #9767). In xfwm4 PR #20, HW42 explicitly called focus stealing prevention a convenience feature rather than a security feature, so this is a bug rather than a security vulnerability. Priority is low because default Qubes installs are unaffected (2/2 stock baseline) and only users who enable that opt-in xfwm4 toggle hit it. Since non-security upstream submissions are paused and no maintainer asked us for a patch or comment on stalled issue #9767, this stays in our tracker.

FINDING: WM-02
KIND: bug
PRIORITY: low
ROUTE: 3
Because qubes-gui-daemon sets _NET_WM_USER_TIME only on dom0 input, a never-clicked qube has no timestamp and xfwm4 skips focus stealing prevention even against dom0 (5/5 vs 0/5 once clicked). Like WM-01, this crosses no promised Qubes security boundary: default Qubes focuses new qube windows by design (#9822, #9767) and HW42 framed xfwm4's toggle as a convenience feature (xfwm4 PR #20). It is also an unresolved UX design gap, because setting an initial _NET_WM_USER_TIME at daemon start would push apps launched from the dom0 App Menu behind active windows. Priority is low because stock installs have focus stealing prevention off, and any link to #8672 remains an untested inference. With non-security upstream submissions paused and no agreed fix shape that preserves App Menu launches, WM-02 belongs in our tracker rather than a speculative PR or a comment on #9767.

TOGETHER: Yes, keep WM-01 and WM-02 together in one tracker entry (and in one design if upstream work later resumes), because both come from qubes-gui-daemon's _NET_WM_USER_TIME handling and any per-window fix for WM-01 must also choose the initial timestamp behavior exposed by WM-02.
