# PLAN: REV-1047-BEN-R2 (ben-grande's "Cache the result." on QubesOS/qubes-core-admin#1047)

## Problem
ben's review 6421327904 (19 Dec 03:41 UTC) has one inline comment, r4985994086, on commit 43402fef
"vm/adminvm: add the virt_mode property": "Cache the result." That commit reads
`/sys/hypervisor/guest_type` on every access of dom0's `virt_mode`. dom0's mode can change only with a
reboot, which also restarts qubesd, so reading it once per qubesd process still follows the real mode.

Asked for: cache the value. Not asked for: anything else (source, empty-string fallback, the ten later
commits, the body beyond the one sentence that says "on each access").

## Options
1. Instance attribute set on the first successful read, as `AdminVM.start_time` does with
   `self._start_time` (`/proc/uptime`; added by ben in fd67d2f6 "Add start_time to AdminVM"):
   `self._virt_mode = None` in `__init__` beside `self._start_time = None`; the property returns it when
   set, otherwise reads the file and stores the value. An OSError returns "" and stores nothing, as
   `start_time` stores nothing when its read raises.
   + Same class, same kind of property (stateless, local file), written by the reviewer; +4 lines.
   + One AdminVM per qubesd process, so one read per process; each test gets a fresh AdminVM, so no
     cache leaks between tests and no test touches a private cache.
2. `@functools.cache` on a module-level or `@staticmethod` reader, as ben's b02b513c (`get_entry_point_one`)
   and `qubes/events.py` do. Exceptions are not cached, so a failed read is retried.
   - Adds a helper with one caller (C3.2) and a process-global cache that tests must clear through a
     private name, or PV/PVH subtests leak into each other and into later tests.
   - `functools.cache` on a plain method trips pylint W1518 (self kept alive).
3. `functools.cached_property`: not usable with `qubes.stateless_property` (that wraps the getter in its
   own descriptor, read-only, typed from the annotation), and it would cache "" after a failed read.

## Choice
Option 1. It is the reviewer's own pattern in the same class for the same kind of value. A failed read is
not cached (start_time doesn't cache a failure either), and the property keeps returning "" then, as now.
The property stays read-only (stateless_property).

## Series
Rewrite only commit 1 (code) and commit 2 (tests: the file is read once over several accesses; PV and
PVH kept, each on its own fresh dom0 because the value is now cached; read errors give "" and are not
cached; assignment refused). The ten later commits keep their patches, authors, dates and messages
(re-parented only); ben's "Cache libvirt device nodes" stays as his fe4b39ea from #855.
Commit 1 message gains one sentence: the mode changes only with a reboot, which restarts qubesd.

## Checks
CI container: adminvm and device modules at each commit, the new tests' arms (main, PR head, revision,
code reverted), black/pylint/mypy. Live R4.4 overlay (superseded by the installed-RPM before/after check, see the plan round 1 decision): `qvm-prefs dom0 virt_mode` and the listing outputs
as before. Shape review on the final tree. Body: only the "on each access" sentence rewritten.
Reply: one or two sentences, what is cached and why it still follows a change of mode.

## Decision after plan round 1
Option 1 (instance attribute as start_time). Critic GPT 6.3 Astra agreed; blocking points accepted (live before/after on installed RPMs, body spoiler and disclosure refreshed). See council REV-1047-BEN-R2-plan/round-1/RESPONSES.md.


## Hold fix, 19 Dec (pre-judge round 1 on REV-1047-BEN-R2-pr1047-revision), plan round 2
Problem: council-logs/prose-writer-body.log and prose-writer-reply.log both say "model=claude-fable-5-1", so Claude
Fable 5.1 drafted the two new body sentences and the reply. The body's disclosure, both items' models records,
SUMMARY.md (lines 97 and 121) and the proof README's closing line credit only Claude Opus 5.5, or leave the text steps out.
The rest of the body is Opus 5.5's: the 18 Dec SUMMARY.md credits "Claude Opus 5.5 via prose_writer.py (MODEL.txt
claude-opus-5-5)" with its pieces. This lane's transcript is all claude-opus-5-5, so the code credits are right.
Change (credits only; code, tree 2cd66334 and bundle unchanged):
- body disclosure: "Claude Opus 5.5 wrote this text; ... and cut this text" -> "Claude Fable 5.1 drafted two sentences of
  this text and Claude Opus 5.5 wrote the rest; ... and edited this text".
- reply disclosure: "reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra" -> "reply drafted by Claude Fable 5.1
  and edited by GPT 6.3 Astra".
- proof README closing line: add that Claude Fable 5.1 drafted the two new PR text sentences and the reply, Claude Opus
  5.5 wrote the rest of the PR text, and GPT 6.3 Astra edited the PR description and the reply. The page was published at aa2b1991, so the body's link
  to it goes back to PROOF_URL and the item's "proof" goes back to the folder path for the publisher to republish.
- SUMMARY.md and both items' models records: the same credits, one key per step; new sha256 values.
Review: cut-only rounds by GPT 6.3 Astra on the corrected body (prose, with its title), the corrected reply (reply) and
the corrected proof README (prose), each with the writer logs as context; style-check --kind pr-body, --kind reply and --kind issue (proof README), 0 FAIL; then requeue in place.
Rejected: re-running the writer to get an all-Opus text (the texts are reviewed and correct; only the credit is wrong).

Plan rounds 1-3 (COUNCIL/REV-1047-BEN-R2-holdfix-plan): round 3 clean. Text rounds clean with 0 cuts: holdfix-body,
holdfix-reply, holdfix-readme (round 1 each).
