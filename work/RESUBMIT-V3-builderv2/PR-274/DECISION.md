# QubesOS/qubes-builderv2#274: decision

Decision: **stop, duplicate of https://github.com/QubesOS/qubes-builderv2/pull/276.** Nothing is queued for #274: no revision, no body edit, no bundle.

Written by Claude Opus 5.5 (lane RESUBMIT-V3-builderv2, 16 Dec 2026, about 03:00 UTC).

## Why

fepitre, a maintainer, opened QubesOS/qubes-builderv2#276 "Executors copy out entries" on 15 Dec 2026 at 14:14 UTC (state open, head `164abdc9`, read anonymously at 02:5x UTC on 16 Dec). Its body ends "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/274", and its first commit, `9716b59` "executors: reject extra entries on qubes copy-out", says "Supersedes QubesOS/qubes-builderv2#274".

#276 fixes the same problem in the same place. Its `QubesExecutor.copy_out()` unpacks into `tempfile.TemporaryDirectory(dir=dst, prefix=".copy-out-")`, fails with `Failed to copy-out: expected only '<name>', got [...]` unless the staging directory holds only the requested name, and then renames the entry into place. Its second commit, `164abdc`, also changes the container executor (replace instead of merge, symlink checks), which our first version of #274 did as well.

The lane rule for this case: "If ours, or anyone's open PR, already covers it, stop that item: write `duplicate of <link>` in your SUMMARY.md and do not clone, edit or queue anything for it." The same happened to #273, which fepitre's #275 supersedes.

## State of #274 when it stopped

- Open, head `dc43204f47f6e94535057a897007963252c76d66` (`git ls-remote`, 16 Dec 02:38 UTC), no review or comment by a person.
- The earlier run of this lane had prepared a three-commit split of the 15 Dec rework (tree `e3435757`) and run plan round 1 (blocking, answered). That work isn't used. Its analysis is in `DECISION-before-276.md`.

## For the orchestrator

#274 stays open as it is. Closing it, or leaving that to fepitre when #276 is merged, is the orchestrator's decision; nothing was queued for it. One small difference between #276 and our rework is in `TRACKER-NOTES.md`. It is minor, so under the rule on others' code it stays in the tracker.
