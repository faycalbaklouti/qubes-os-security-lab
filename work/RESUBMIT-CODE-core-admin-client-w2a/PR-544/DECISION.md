# QubesOS/qubes-core-admin-client#544: decision

Decision: rewrite the tests and the commit message. The two production lines stay byte-identical. One new commit on current main replaces the posted one.

| | Posted | Revision |
|---|---|---|
| Commit | 9b36a8a3 on 9bd168a | bc34b852 on main e0746d6, tree e9e9d5701270ed319e38af2f4f062c027726e681 |
| `git diff --shortstat` against its base | 2 files changed, 61 insertions(+), 2 deletions(-) | 2 files changed, 50 insertions(+), 2 deletions(-) |
| qvm_start_daemon.py | 2 lines changed | the same 2 lines |
| test_043 | patches `asyncio.ensure_future` and `start_gui_for_stubdomain`, which no arm reaches, and lists an unused qube | relies on the expected_calls fixture, which fails on any GUI lookup |
| test_044 | own launcher; `start_gui_for_stubdomain` patched by an AsyncMock whose coroutine is never awaited (RuntimeWarning) | `self.launcher` from setUp; a plain `unittest.mock.Mock()`, as test_039 patches `start_gui` |
| Commit message | says `on_domain_stopped()` checks the service (it doesn't); `Related to` line | says what `on_domain_start()` checks; bare `QubesOS/qubes-issues#10534` line |

Why: the shape round of the posted tree (GPT 6.3 Astra and Gemini 4 Neon "shrink", Gemini 4 Carbon "ship") found no production hunk to remove, but two defects that would ship with it: the never-awaited coroutine and the false sentence about `on_domain_stopped()`. Code in `DAEMONLauncher.on_domain_spawn()` owns the decision; the fix is the user's own suggestion in QubesOS/qubes-issues#10534. The issue also lists denials this change doesn't touch (`admin.vm.property.GetAll`, `admin.vm.device.block.Available`, `admin.vm.property.Get+klass`), so the commit ends with a bare issue reference, not `Fixes`.

style-check --kind shape WARN on the tree (test-copy, test_044's expected calls): the file's GUI tests set their expected calls inline (lines 311, 364, 419, 588, 651, 718 on main); its one helper, `setup_common_args()`, sets the calls of a full GUI daemon start, which `on_domain_spawn()` doesn't make, so `assertAllCalled()` would fail with it, and a new helper would change other tests.

Live proof: the production lines are byte-identical, so the posted bare-metal run (stock 4.3.36 against the same two lines on release4.3) still covers the shipped code; no new live run.

Maintainer comments: none (marmarek's PipelineRetry of 15 Dec 03:05 UTC only), so no reply goes with the revision.

Who wrote what: the plan, the test changes and the commit message by Claude Opus 5.5 (the writer gate's choice; Fable 5.2 and 5.1 were unavailable). The posted commit 9b36a8a3, whose production lines stay, was also written by Claude Opus 5.5. Council critics: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (round-by-round in the council record).
