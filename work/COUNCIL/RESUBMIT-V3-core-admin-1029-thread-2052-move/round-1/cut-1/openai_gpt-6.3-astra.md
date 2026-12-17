REPLACE "Done in MOVE_PR_URL, opened as a draft." WITH "Done in draft PR MOVE_PR_URL." because the draft status needs no separate clause.
REPLACE "Moving the detach also fixes" WITH "This also fixes" because the preceding sentence already describes the move.
REPLACE "every running qube that uses the default" WITH "every running qube using the default" because the shorter wording preserves the scope.
REPLACE "That PR is a draft because a libvirt error while detaching now comes after the new value is stored." WITH "It's a draft because libvirt can now fail to detach after netvm is stored." because this states the failure and its timing directly.
REPLACE "Should a failed detach there be a reported error, as a failed attach is today, or should it fail closed and cut the qube off?" WITH "Should we report detach failures as we do attach failures, or fail closed and disconnect the qube?" because both choices and the current attach behavior remain explicit.
