# QubesOS/qubes-core-admin#1021: facts for the PR text

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6) on 16 Dec 2026 from the final branch, the published
proof page of 14 Dec (same tree) and this lane's unit runs. Proof:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/82aa452b54c2b88e99960f955bc9668c1ccbdc9f/proofs/QubesOS__qubes-core-admin__1021/README.md

## The change

- Symptom: a qube can write to a required block device that its backend qube reports as read-only.
- Who and when: a qube with a required assignment (qvm-block assign --required) for a device of another qube,
  when the backend reports the device read-only (QubesDB mode=r) and the assignment doesn't say
  read-only=yes. Dynamic attach isn't affected: it makes such a device read-only and refuses read-only=no.
- What the write reaches: on a loop device made read-only with blockdev --setro, the write from the frontend
  qube lands in the backing file.
- Cause: dynamic attach applies the device's mode in pre_attachment_internal(). A required device skips that
  function: xen.xml renders it into the libvirt config at qube start with the options of its assignment.
- Fix: where xen.xml renders required block devices, a device in mode r gets read-only=yes in a copy of the
  options. The stored assignment doesn't change. Three template lines.
- Why there and not in devices/block.xml: qubesd renders block.xml on detach too, so a check there changes
  detach.
- Limit (visible): at qube start, the device is attached read-only even if the assignment says read-only=no;
  dynamic attach refuses that combination with an error, but refusing to start the qube would change more than
  the bug.
- Commits: the fix, then "tests: check required read-only block devices" (test_617 in TC_90_QubesVM: three
  required devices, mode r, mode r with read-only=no, mode w; it also checks the stored options).
- release4.3 has the same bug.

## Verification (for the Testing and verification fold; every claim is on the proof page)

- 14 Dec 2026, Qubes OS 4.3.2 in a nested KVM lab: stock qubes-core-dom0 4.3.53, the same version rebuilt with
  the three template lines (xen.xml sha256 aecbb127, block.xml unchanged), stock again. A backend qube offers a
  loop device made read-only with blockdev --setro; a frontend qube gets it through a required assignment.
- Result: stock, the device is writable and the write reaches the backing file, with and without
  -o read-only=no. With the change, the running qube's libvirt config has <readonly/> and the write fails with
  "Operation not permitted", backing file unchanged. Stock again: writable again.
- Normal use, same with both packages: attach a writable device, write, detach; attach with --ro; attach
  read-write, backend marks it read-only, detach; required writable device, also after a restart; required
  with --ro; auto-attach at start.
- Unit: test_617 passes on the branch and fails with the template of main (on the page). This lane checked it
  again on the split commits: fails on the base, passes with the fix, fails with the fix reverted, passes on
  the merge into today's main (X: lane record only, not on the page).
- Not covered: real hardware in this run, HVM qubes, a package built from main (the run used 4.3.53 with the
  same three lines).

## References

- No qubes-issues ticket, so no Fixes line.

## Disclosure facts (the sentence is added by the lane)

An AI model found the bug during the audit; Claude Fable 5.2 wrote the fix and the test, Claude Opus 5.5 split
them into two commits; an AI model ran the test on a Qubes OS 4.3.2 lab and the unit runs.
