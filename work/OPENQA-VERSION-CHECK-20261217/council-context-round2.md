# Context for round 2 (patch), item OPENQA-VERSION-CHECK-20261217-pr

Plan and round-1 answers: PLAN.md and round-1/RESPONSES.md (option A with option 2, plus the incomplete-list guards).

Evidence so far (scratch, not part of the patch):
- Module replayed (real file, only record_info and get_required_var stubbed) over the 35 update jobs whose sut_packages.txt openqa.qubes-os.org still keeps: 24 pass (64bit runs 20 Aug - 12 Nov), 11 fail (64bit runs from 19 Nov, hw1/hw7/hw13 of 10 and 17 Dec), always only:
  core-admin-client (python3-qubesadmin, qubes-core-admin-client):
    4.3.35: debian-13-xfce, whonix-gateway-18, whonix-workstation-18
    4.3.36: Dom0, fedora-44-xfce
- Synthetic inputs: "Dom0: failed" -> dies "the parent job failed to list packages of Dom0"; dom0-only and empty lists -> dies "no component found in more than one qube"; job 209510's list with only qubes-split-ssh-dom0 bumped to 1.1.1 -> also lists app-linux-split-ssh (qubes-split-ssh, qubes-split-ssh-dom0).
- Private openQA (openQA 5.1797311333, os-autoinst 5.1797266970, BACKEND=null), a scratch parent replaying a real list, the new job chained with START_AFTER: 17 Dec list -> job failed, step "versions" shows the block above, then "Test died"; 12 Nov list -> job passed; the four synthetic lists -> failed with the messages above. Under BACKEND=null os-autoinst marks a failing module "canceled" (it then reads the missing serial0 file); the job result is "failed". README therefore no longer suggests BACKEND=null.
- Schedule harness with the real os-autoinst autotest: with CHECK_PACKAGES_VERSIONS=1, main schedules startup, fetch_packages_list, shutdown; the branch schedules fetch_packages_list, check_packages_versions, shutdown. With the variable unset, all 73 test suites in templates.json schedule the same modules on main and on the branch.
- shutdown.pm does nothing unless STORE_HDD_1, PUBLISH_HDD_1 or BACKEND=generalhw is set.
