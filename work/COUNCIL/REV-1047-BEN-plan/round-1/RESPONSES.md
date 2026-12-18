# RESPONSES, REV-1047-BEN-plan round 1 (critic GPT 6.3 Astra), by Claude Opus 5.5

## Blocking
1. Other OSErrors abort GetAll. Accepted, fixed in the owner: the property catches OSError (FileNotFoundError
   included) and raises AttributeError, the path `_serialize_property` already answers as "no value". The AttributeError
   message no longer claims "not on Xen", since an OSError can also come from a read failure on Xen:
   "virt_mode is not available". The test covers a missing file and a generic OSError. GetAll with the attribute
   unavailable is checked once in the CI container by a scratch script (not committed: it exercises the existing
   generic path of _serialize_property, not new code), and live on the lab where the file exists.
2. PR body: one-line edit insufficient. Accepted in part. The orchestrator's brief limits the prose rewrite to the
   sentence whose fact changed, so the visible AdminVM line is rewritten with prose_writer.py --kind pr-body. Every other
   fact the revision changes is updated from the new evidence: the unit-test counts per commit and for the whole suite
   (one more test), the proof link (new proof folder, PROOF_URL), and the disclosure sentence (who wrote and reviewed the
   new commit and tests). Facts that don't change keep their text: the listing code and its benchmark are the same
   (live re-check on the lab confirms it). Then one cut-only prose round on the whole body and style-check.
3. Arms and live before/after. Accepted. Unit: the new test on main (no property), on the current fixed-value commit
   (2e931e945's code), on the revision, and on the revision with commit 1 reverted. Live, PV dom0: stock package (no
   property), the current PR head package (fixed "pv"), the revision package (from sysfs), each with
   admin.vm.property.Get, GetAll and qvm-prefs. Then the PVH boot attempt with the PR head and revision packages.

## Non-blocking
- Property ownership and reuse: agreed, as planned (stateless_property beside icon, start_time's read).
- Offline semantics: accepted as a documented limit, no fallback. The value describes the kernel qubesd runs on; qubesd
  runs in dom0, and no offline code reads dom0's virt_mode. Recorded in the proof README's untested/limits paragraph.
- "qvm-prefs prints nothing": accepted; the texts say "prints a blank line" (qubesadmin returns "" for a str property
  with no value).
- Tests: accepted. Same instance for PV and PVH (self.vm), and a check that setting it is refused
  (QubesPropertyValueError from the forbidden setter), since read-only is a behaviour users meet in qvm-prefs.
- Series and authorship: agreed; ben's carried commit keeps author, date, message and patch; the item maps the new id
  to fe4b39ea and flags that resubmit_apply.py holds foreign-authored commits.
- Existing intermediate failures: accepted; the per-commit module counts are re-run and reported as before.
- Timings: accepted in part. The brief asks that listing results and timings stay as in the PR; I compare the revision
  with the current PR head package under the same workload on the same boot (interleaved sessions), KSM state of the
  host recorded (0 at boot). It's a nested lab, as in the PR; the R4.3 read is source evidence only, and PVH is
  reported only if the overlay boots in that mode.
- Documentation and replies: accepted: docstring "Virtualisation mode of dom0, as reported by the kernel in
  ``/sys/hypervisor/guest_type``." (the path tells a reader where the value comes from); one reply per thread after the
  push, with the disclosure; no design question.

## Decision
Option A (sysfs guest_type), with the changes above. Next round: patch (REV-1047-BEN-patch), then shape on the final tree.
