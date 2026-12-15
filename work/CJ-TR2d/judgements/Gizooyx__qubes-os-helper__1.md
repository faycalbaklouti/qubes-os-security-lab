# Gizooyx/qubes-os-helper#1 (judge: CJ-TR2d, 12 Dec ~12:25 UTC)

Live body read just before the edit (updated 04:27Z, no comments, no reactions). The issue is short and clear: the point
is in the first line, the four items are specific. Only the last sentence was stale: "not tested on a live dom0" and
"Opening a PR with the fix" read as if nothing was ever run live, while #2 now has a bare-metal 4.3.2 dom0 run.

Applied the planned change with one adjustment: dropped the "`..`" case from the sentence, because `remote_name='..'`
is not one of the issue's four items and would raise a question the issue doesn't answer. The sentence names only
what #2 shows live for items in this issue (FIFO, hardlink, formula names) and keeps the pytest scope for the rest.
No proof link added: #2 already carries it, and the issue links #2.

Edit: one PATCH at 12:25:26Z, 1081 -> 1149 chars, disclosure line last.
