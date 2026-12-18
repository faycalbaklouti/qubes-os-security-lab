# Responses to plan round 1 (critic GPT 6.3 Astra), author Claude Opus 5.5

BLOCKING 1, run H doesn't tell a failed write from a failed connection: accepted, fixed in the plan. After the package swap restarts qubesd, `_qdb_connection` is None for every qube, so a stopped daemon would hit the connect path and give `AttributeError` (scratch arm 5). Run H now opens the connection first: `qvm-features <q2> service.<probe> 1` makes qubes/ext/services.py:171 write `/qubes-service/<probe>` into the running qube's QubesDB, checked with `qubesdb-read -d <q2>`, then the feature is removed. The posted package's journal must show the `DisconnectedError` traceback at the write, and the new package's warning the same error. Each client's vif, a ping to net-b, the exit status and the default in qubesd and qubes.xml are recorded before and after.

BLOCKING 2, the shared net qube case: accepted. Run H2 (both packages) stops the daemon of the shared new net qube after opening its connection the same way, and records the same fields for all three clients. The trade-off sentence in option A now says that later running qubes can lose connectivity although the new default is saved. Option E (connected-ips before the detach, fail-open) is recorded as an input to ben's open question, and the held item's notes carry H2's result instead of assuming the saved default makes it acceptable.

NON-BLOCKING:
- A against B, function-local import with the annotation, `qubesdb.Error` once, no `DisconnectedError` entry, no extra libvirt handler: accepted, written into option A.
- C left alone: accepted (unchanged).
- D separate, confirmed on unmodified main before saying "also on main": accepted. The scratch arms will run on main with the helper defined in the scratch file; the note's wording waits for that result.
- Test with `QubesVM` autospec, both libvirt cases kept, only test-dvm attached after a detach or QubesDB failure, the single-warning assertion kept: accepted, written into commit 3.
- Three arms, main comparison, CI lint, regression run, exact release source and patch set of both rpms, 4.3 build distinct from the development branch, restoration check: accepted, in the Verification section.
- Commit split, each commit tested on its own, held at maintainer priority with no push or comment: accepted.
- S1/T1/W11 first sentence: accepted, the plan now opens with the effect.
- W7/S6 commit-body sentence: accepted, the body takes "If libvirt cannot attach a qube or a QubesDB write fails, the loop stops before the Admin API saves the new default."
- W4/T7 "each ends detached and logged": accepted, replaced by the sentence about running qubes losing connectivity.
- W8/T6 estimates and the line cite: accepted, estimates dropped; the precedent is net.py:345-353 on the posted tree ("Attaching network" at 345, "Cannot attach network" at 353).

Choice: A, with D as a tracker note and E for ben's decision.
