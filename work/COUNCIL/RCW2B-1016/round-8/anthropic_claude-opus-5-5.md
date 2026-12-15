BLOCKING: none

NON-BLOCKING:
- The unit-test log names commit 078eacb3, but the commit being judged is 0348828e. `unit-arms-r7.txt` says "commit 078eacb377a4… (tree 2be08f44…)". The tree is the same, so the code result holds. A reviewer who compares hashes in the PR fold will still trip over it. | Re-run the three arms and two mutations on 0348828e itself, or head the fold with the tree hash and say both commits share it.
- The full-suite run (`ci.txt`, "14 failed, 1075 passed" against main's 14 failed) is on e92e5710's tree a77cfdf7, not 2be08f44. The new skip condition makes the module run in every source checkout, git or not, so the unit/CI fold should show the shipped tree. | Run CI's `./run-tests` on 2be08f44 and diff the failing test IDs against main again before the push.
- `installed-tests.txt` shows the old module's skip reason ("skipped (outside git tree)"). In dom0 the new module would print "outside the source tree". CONTEXT-r8 says "In dom0 both versions are skipped", but only the copy of `qubes/` in a container was run with the new module. | Re-run `python3 -m qubes.tests.run … qubes.tests.rpc_getdate` in dom0 with the new module, or label that fold as the earlier module and point to the container run for the new one.
- The test-module comment `# the scripts sit beside the tests only in a source tree` is slightly off: the scripts sit at the module's `../..`, beside the package, not beside the tests. | `# qubes-rpc/ and qvm-tools/ are next to the package only in a source tree`.
- The script comment `# allow for the 10-second connection timeout of qrexec-client and the answer` puts two objects after "allow for", and "and the answer" reads as part of the timeout (S7, parallel structure). It appears twice, once per script. | `# qrexec-client gives up after 10 s if it can't connect; leave as long again for the answer`.
- Commit message, checked sentence by sentence against the code and the runs:
  - Paragraph 1 holds on stock: case 7, case 7a, and case 11 (29 clients still in dom0 after the first call).
  - "Kill qrexec-client after 20 seconds, which leaves room for its own 10-second connection timeout" holds: case 10 ends at 10.1 to 10.2 s on both packages, and both scripts kill on `TimeoutExpired`.
  - "waits with that limit before it reads, because the read itself has no limit" matches `p.wait(timeout=…)` before `read(36)`, and mutation 2 catches the old order.
  - "On a timeout it exits without setting the clock" holds: case 7 and 7b rc=1 after 20.1 s with the clock unchanged, and `check_call` is asserted not called. "it" picks up qvm-sync-clock from the previous sentence (W7, T2), and the claim stays inside qvm-sync-clock, which answers round 4's scope point.
  - No D0 objection: W11 has at most two identifiers per sentence, S5 imperative is fine, and T6 is clean. | No change.
- Skip condition, checked:
  - `os.path.isfile(os.path.join(SOURCE_DIR, "qubes-rpc/qubes.GetDate"))` is evaluated at import, from the same `SOURCE_DIR` that `load_script()` uses, so the decision to run and the script lookup can no longer differ. That closes round 7's blocking point.
  - It follows the repository's own path idiom: `rpc_import.py` builds `RPC_FILE_PATH` from `os.path.dirname(__file__), "../../qubes-rpc/…"`, and `storage_file.py` does the same for `linux/system-config`.
  - It is stricter than `rpc_import.py`, which has no skip at all.
  - It checks only one of the two scripts. Both sit in the same tree, so that is enough. | No change.
- Remaining decisions, all acceptable:
  - The limit sits at the two wait sites, not in a helper. The two scripts share no module, so this follows C3.7, with the reason recorded.
  - `Popen.wait(timeout=)` and `kill()` are used instead of qubesadmin's `run_service_for_stdio(timeout=)`, which reads without a size limit and doesn't kill the client.
  - Parenthesized `with (…)` matches `qubes/tests/vm/appvm.py:115` and `vm/mix/net.py:127`.
  - Names (`TC_00_`, `test_000_`), the LGPL header, the `load_tests` entry and the `%files` entry all follow the norms file, sections 2 to 4.
  - Fix and tests share one commit, which the norms file allows ("in the same commit or in a `tests:` commit beside it").
  - The bare `QubesOS/qubes-issues#11373` line is right, because the fix doesn't fully close the issue (norms file, section 5).
  - The subject is 45 characters, unprefixed and imperative. | No change.
- Trade-offs and the side maintainers would pick:
  - A time limit instead of the lock: the limit. Marek's c421dc2a aborted rather than queued, and 6da06d42 dropped that lock.
  - 20 s instead of 10 s, so qrexec-client can clean up after its own connection timeout: 20 s.
  - Waiting before the read means a reply bigger than a pipe buffer now times out. Accepted: the clockvm's service prints one line, and it is listed for the PR text.
  - A duplicated four-line handler instead of a shared module for two standalone scripts: duplication.
  - Skip on the file being present instead of `skipUnlessGit`: the file check, because it tests exactly what the test needs. | No change; keep the pipe-buffer case and the "doesn't limit concurrent calls" point in the PR text as planned.

CHOICE: n/a. The artifact offers no options. For the skip condition already chosen, checking that the file exists is better than `skipUnlessGit`, because the decision and the script lookup now come from one place.

VERDICT: ready after the non-blocking changes
