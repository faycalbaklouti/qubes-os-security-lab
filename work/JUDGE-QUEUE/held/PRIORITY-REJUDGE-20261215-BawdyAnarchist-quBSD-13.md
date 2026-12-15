# PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13 held: quBSD main moved past 54b18b3

Judge: task st_01a27a27 on Claude Opus 5.5 (anthropic/claude-opus-5-5), 2026-12-15 about 15:22 UTC. The title was not changed.

The orchestrator's brief lists "quBSD main still 54b18b3" as a precondition, and it fails: main is 74b100024302
(2026-12-15 14:34:49 UTC), 3 commits ahead of 54b18b3e43da:
- 60ac0f37c9bf (14 Dec 15:38 UTC) "Tighten up assertions": usr/local/lib/qubsd/assert.sh +2 -2
- 8ba3a9217ffe (15 Dec 14:33 UTC) and 74b100024302 (15 Dec 14:34 UTC) "Housekeeping. Remove the old qubsd libs (qubsd_dump)
  and consolidate the old messaging scripts to a staging directory": qubsd_dump.sh and 0bsdvm/0control template files removed
  (including 0control/rw/etc/master.passwd.local), message scripts renamed into usr/local/lib/qubsd/messages/staged/.

Every other check passes, and on substance the new title still holds:
- #13 is open; the live title and body match old_title_sha256 and old_body_sha256; our 12 Dec comment is the only comment.
- #14 is open and unmerged, with no comment, review or review comment.
- None of the 3 commits touches c_code/xephyr-xclip.c. On 74b100024302, lines 771 and 773 still read "g_clip.ctrl_dn = 1;" and
  "g_clip.shift_dn = 1;" in the XI_RawKeyRelease branch, so item 3 (the paste gate) is still open.
- The planned title file (sha256 ab0fdb41...) equals new_title and the round-5 council input (RESULT: clean).

To release: the orchestrator confirms that the moved main doesn't change the verdict (nothing above touches item 3 or the
xephyr-xclip build and bindings), then a judge PATCHes only the title to the planned file after the same live checks.
