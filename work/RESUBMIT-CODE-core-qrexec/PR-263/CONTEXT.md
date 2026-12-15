# Context for the critics (QubesOS/qubes-core-qrexec#263)

Read-only material on this host:

- Upstream checkout at main af105736920a (the PR's base): /srv/lanes/RESUBMIT-CODE-core-qrexec/repo-main . The posted PR head is the ref origin/pr/263 in the same repository (`git -C /srv/lanes/RESUBMIT-CODE-core-qrexec/repo-main show origin/pr/263`). Do not edit or check out anything there.
- The code in question: qrexec/policy/parser.py, class AllowResolution (lines 748-875), RemoteVM branch at 839-862; Allow.evaluate at 1184-1237; AskResolution.handle_user_response at 912-944; uuid_to_name and get_system_info in qrexec/utils.py:143-173.
- The tests next to it: qrexec/tests/policy/parser.py, class TC_40_evaluate; execute() tests are test_120 to test_134 (lines 2239-2731), prompt tests test_110 to test_115 (2108-2237), redirect tests test_080 to test_089 (2003-2106). The fixture is _SYSTEM_INFO and patch_system_info() at the top of that file.
- How the relay uses the argument: doc/qrexec-remotevm.rst. How the daemon uses the answer: daemon/qrexec-daemon.c:1198-1275.
- The posted PR as a patch, the lane's decision note and the issue text are the other context files next to this one.

Facts checked by the author before this plan (commands were run in that checkout):

- No other code builds the transport service: `grep -rn "transport_rpc" --include=*.py qrexec | grep -v /tests/` lists only parser.py:843-849.
- Every system-info entry has "name": the three callers of get_system_info() are qrexec_policy_daemon.py:246, qrexec_policy_exec.py:361 and qrexec_policy_graph.py:171, and get_system_info() sets it (utils.py:171).
- The one-line form with target_info['name'] is 80 columns.
- The PR has no review and no comment by a person (14 Dec 2026, 13:51 UTC); CI on the posted head is green.
- State of the rules that apply to us since 14 Dec: patches are written by Claude Fable 5.2; non-security submissions are stopped, this PR is a security item ([sec:mid]) for a maintainer-reported issue; a revision that answers size or duplication must not grow.
