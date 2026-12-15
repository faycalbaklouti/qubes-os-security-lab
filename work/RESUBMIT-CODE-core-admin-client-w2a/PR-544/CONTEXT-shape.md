# Context for the shape review: QubesOS/qubes-core-admin-client#544, final tree

The artifact is 0001-qvm-start-daemon-skip-stubdom-GUI-on-audio-only-spawn.patch: the PR's one commit 9b36a8a3 as posted, on 9bd168a. The decision is to keep it: no new commit, no push. Its tree is 50ac34fd3e5b3bd89eaf53f1debbb82d4d5e9895; this is the tree that would ship. qubesadmin/tools/qvm_start_daemon.py and its test file are the same on main e0746d6 as on 9bd168a, and the commit merges into main without conflict.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/wt-544 (detached at 9b36a8a). Main: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/wt-main (e0746d6). Don't edit either.
- The touched function: DAEMONLauncher.on_domain_spawn() in qubesadmin/tools/qvm_start_daemon.py lines 879-901. Its siblings check the service before GUI work: on_domain_start() 903-932 ("guivm" in self.enabled_services and the qube's guivm is this qube), on_connection_established() 934-972, on_property_preload_set() 991-1013. The service list comes from main() lines 1118-1129.
- The tests: TC_00_qvm_start_gui in qubesadmin/tests/tools/qvm_start_daemon.py, new test_043_domain_spawn_audiovm_only (line 768) and test_044_domain_spawn_guivm (line 794). On main no test calls on_domain_spawn().

## The problem

In a qube that runs only the audiovm service (sys-audio), every qube start fires domain-spawn. on_domain_spawn() returns early only when the guivm service is enabled and the qube's guivm is another qube; with the guivm service off that check is false, so the audio-only daemon goes on to admin.vm.feature.CheckWithTemplate+gui, which the qvm.sys-audio policy doesn't allow, and for an HVM it may start a stubdomain qubes-guid there. Each such start logs a denied call in dom0, and 4.3 shows it as a notification. User report: QubesOS/qubes-issues#10534 (open, by 3hhh, "Audio VM causes many failed qrexec policy notifications"; the fix in on_domain_spawn() was suggested there by @adromanov). The PR fixes the CheckWithTemplate+gui denial; the issue lists other denials too, so the commit says "Related to".

## What the diff contains

qubesadmin/tools/qvm_start_daemon.py: 2 lines changed (and -> or, in -> not in). Tests: 59 added lines, two methods. git diff --shortstat against 9bd168a: 2 files changed, 61 insertions(+), 2 deletions(-).

## Results on this tree

- GitLab CI on the merge with main (pipeline 3199843637, 15 Dec 03:05 UTC, after marmarek's PipelineRetry): checks:pylint success, checks:tests success. devel:repro:host-fc41 fails on main as well.
- Live, bare-metal Qubes OS 4.3.2, AudioVM set up like qvm.sys-audio, stock python3-qubesadmin 4.3.36 vs the commit on release4.3: denied CheckWithTemplate+gui 1 vs 0, notification shown vs not, pacat-simple-vchan started in both: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e392257d67b81fdb0526be7d68ebc96d0f5c3e0b/proofs/QubesOS__qubes-core-admin-client__544/README.md
