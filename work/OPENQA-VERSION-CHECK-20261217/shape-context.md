# Shape round context, item OPENQA-VERSION-CHECK-20261217-pr

Exact tree under review: 8949581ddab7ec82cc163d067075dce4ea4658b5 (head 7d1ab0e6397929c21bff4824cd6e7696c25871e1, one commit on origin/main b80457c18ce36feb0384f6674c42d19f8e8bcaf0). Diff: final.diff (3 files changed, 70 insertions). Commit message: commit-message-final.txt. Mechanical shape check (style-check --kind shape): 0 failures, 0 warnings.

Changes since round 2 (patch): the failure-marker regex also rejects an empty payload (`<qube>: `, which upload_packages_versions writes when an uploaded list is empty); the Debian version comment now matches the code; the README line no longer promises that the system isn't booted; new commit subject and body. Round-2 answers: round-2/RESPONSES.md.

Verification on this exact tree:
- Private openQA (openQA 5.1797311333, os-autoinst 5.1797266970), scratch parent replaying a real sut_packages.txt, the new job chained with START_AFTER:
  - job 209510's list (17 Dec): BACKEND=null job 65 failed, BACKEND=qemu (QEMU_NO_KVM=1, no disk) job 70 failed; both show the step "versions" with
    core-admin-client (python3-qubesadmin, qubes-core-admin-client):
      4.3.35: debian-13-xfce, whonix-gateway-18, whonix-workstation-18
      4.3.36: Dom0, fedora-44-xfce
    then "# Test died: some components have different versions in different qubes". With qemu the module is "failed"; with null it is "canceled" (os-autoinst then reads the missing serial0), the job is "failed" either way.
  - job 204519's list (12 Nov): job 67 (null) and job 71 (qemu) passed, every module passed.
  - synthetic lists (split-ssh bumped, Dom0 failed, Dom0 empty, debian-13-xfce empty, dom0 only, empty): run 5 jobs 74-84; the same module replayed outside openQA gives: app-linux-split-ssh flagged; "the parent job failed to list packages of Dom0" (failed and empty); "... of debian-13-xfce"; "no component found in more than one qube" (dom0 only, empty).
  - base b80457c and the revert commit 32ee73e (tree equal to base) with job 209510's list: main.pm schedules startup, fetch_packages_list, shutdown; no version check exists.
- Module replay over the 35 real lists: 24 pass, 11 fail on core-admin-client only.
- Schedule harness (real os-autoinst autotest): with the variable unset, all 73 test suites in templates.json schedule the same modules on main and on this tree.
