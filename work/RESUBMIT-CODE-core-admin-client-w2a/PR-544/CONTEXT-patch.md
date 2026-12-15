# Context for the patch and shape rounds: QubesOS/qubes-core-admin-client#544, revised commit

- The artifact is commit bc34b852 (tree e9e9d5701270ed319e38af2f4f062c027726e681) on main e0746d6, as `git format-patch`. Its message answers GPT 6.3 Astra's note in the shape round of this tree (round 4: "ship", with "Drop 'only' and 'every'. Unwatched and preloaded qubes already return at lines 882-883."): the first paragraph no longer says the handler returns early only in one case, nor that every domain-spawn event falls through. The tree is the one that shape round reviewed; only the message changed (previous commit 80ef264b). It replaces the posted commit 9b36a8a3 on 9bd168a (0001-qvm-start-daemon-skip-stubdom-GUI-on-audio-only-spawn.patch here). Written by Claude Opus 5.5 (Fable 5.2 and 5.1 were unavailable). Upstream main is still e0746d6.
- The plan is PLAN.md here (option B); the author's answers to the posted tree's shape round are RESPONSES.md here.
- Read-only checkouts on this host: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/wt-544r (the commit) and /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/wt-main (main e0746d6). Don't edit them.
- The production lines are byte-identical to the posted commit: in `DAEMONLauncher.on_domain_spawn()` (qubesadmin/tools/qvm_start_daemon.py lines 879-901) `"guivm" in` and `and` become `"guivm" not in` and `or`. Siblings: on_domain_start() lines 903-932, on_connection_established(), on_property_preload_set().
- Tests in TC_00_qvm_start_gui (qubesadmin/tests/tools/qvm_start_daemon.py): test_043_domain_spawn_audiovm_only (line 768) and test_044_domain_spawn_guivm. The helper of the file, setup_common_args() (line 79), sets the calls of a full GUI daemon start; on_domain_spawn() doesn't make them.
- Size: `git diff --shortstat e0746d6 HEAD`: 2 files changed, 50 insertions(+), 2 deletions(-) (posted: 61 insertions, 2 deletions). 4 changed non-test lines.

## CI results on tree e9e9d570 (CI image, digest 01037ac482d8, the commands of .gitlab-ci.yml)

| Run | Result |
|---|---|
| TC_00_qvm_start_gui on main with the new tests | test_043 FAIL (it reaches `vm.features.check_with_template("gui", True)`, an unexpected call), test_044 ok |
| TC_00_qvm_start_gui on the commit | 30 tests OK (2 skipped, as on main) |
| the commit with the qvm_start_daemon.py hunk reverted | test_043 FAIL, as on main |
| RuntimeWarning in the module run | 2 lines, both from the existing test_080_connection_established ("Task was destroyed but it is pending", an AsyncMock coroutine); main's full suite shows the same one. The posted tree had 2 more, from test_044 |
| checks:pylint | 10.00/10 |
| checks:tests (ENABLE_SLOW_TESTS=1) | 895 tests; 2 errors, both test_300_r4_no_space (sudo mount inside the container), the same 2 as on main (893 tests) |
| style-check --kind commit-msg | 0 failures, 0 warnings |
| style-check --kind shape | 0 failures, 1 warning: test-copy on test_044's expected calls. The file's GUI tests set their expected calls inline (lines 311, 364, 419, 588, 651, 718 on main); setup_common_args() would add calls on_domain_spawn() doesn't make, so assertAllCalled() would fail, and a new helper would change other tests |

Logs: /srv/lanes/RESUBMIT-CODE-core-admin-client-w2a/work/PR-544/ci/r-*.txt.

Live proof: the posted bare-metal run (Qubes OS 4.3.2, an AudioVM set up like qvm.sys-audio, stock python3-qubesadmin 4.3.36 against the same two lines on release4.3: denied CheckWithTemplate+gui 1 vs 0, notification shown vs not, pacat-simple-vchan started in both) covers the unchanged production lines: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e392257d67b81fdb0526be7d68ebc96d0f5c3e0b/proofs/QubesOS__qubes-core-admin-client__544/README.md
