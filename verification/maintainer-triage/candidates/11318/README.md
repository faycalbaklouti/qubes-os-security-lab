# Review-only candidate: save inherited firewall for new disposables (#11318)

**Status: NOT a verified installed fix or an approval-seeking PR.** The named-disposable **pre-fix** HTTP leak after restarting `qubesd` is recorded in [Trace 10](../../../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt). The patch below has an offline, real `qubes.xml` + `firewall.xml` save/close/reload test that fails before and passes after, **plus an open `expire=` timer cleanup blocker on deleted unnamed DispVMs caught in review**. Live `dom0` `qubes-core-dom0-4.3.53-1.fc41` freshness was verified on 2 December 2026 before AWS host SSH went offline, so **no patched Qubes OS 4.3.2 package was installed or retested live with packets**. Pre-existing disposables whose `firewall.xml` is already missing are not repaired by this code. Independent Fable review was not completed.

## Changes and exact bases

| Target | Upstream base checked 2 Dec 2026 16:53 UTC | Candidate commit | Patch SHA-256 |
|---|---|---|---|
| `qubes-core-admin` `main` | `afb194637fe579a7dd7802dd99d2202230ebbac5` | `1c845d6d7b13ca2b6e4171afa71e1704986d1fcf` | [`main.patch`](main.patch): `117a58efd853706dfbe9be9da03bc4b4dabe115dc157f591405ef3e90ee592d8` |
| `qubes-core-admin` `release4.3` | `16d5a7333423497c0dcfd4ced50a69e958b0743b` | `9f684bba1647209446d4d43af63557f3fbe563db` | [`release4.3.patch`](release4.3.patch): `aa3e07f6f00cd077a85e11766efd610f128cce1eb05c255b1c9a872c4c105ada` |

The production hunk adds a `domain-create-on-disk` handler to persist firewall rules **after** a disposable's VM directory is created. The tests instantiate a real offline `qubes.Qubes`, create both named and unnamed disposables, save and reopen `qubes.xml`, lazily reload `firewall.xml`, and check a NetVM QubesDB-write spy and backup inclusion. These are real in-tree unit tests, **not** a system reboot, Xen VM, or `tcpdump` capture. Full source patch includes 14 added production lines and new tests; no old combined patch 03 is used. Both candidate commits have the required coauthor trailer; `release4.3` is a backport with adjusted test context, not a literal clean cherry-pick.

The exported git-format patches and raw logs are kept **byte-for-byte**. `git diff --check` on the *container files* may flag embedded diff-context whitespace; this is not a compiler/test pass, and the patch hashes above must not be changed merely to silence that formatting warning.

## Re-run in a throwaway development checkout (not dom0)

Run with the project's Python/Qubes test dependencies installed. **Do not run the two `git show > file` steps in a worktree containing your own changes**; they intentionally swap only the candidate's production file to measure test polarity. For `main`:

```bash
git clone https://github.com/QubesOS/qubes-core-admin.git review-11318
cd review-11318
git checkout afb194637fe579a7dd7802dd99d2202230ebbac5
git am /path/to/this/directory/main.patch
git show HEAD^:qubes/vm/dispvm.py > qubes/vm/dispvm.py
python3 -m pytest -p no:cacheprovider -q -rfE qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py
# Expected on a configured test host: SIX new test failures (pre-fix); the command exits nonzero.
git show HEAD:qubes/vm/dispvm.py > qubes/vm/dispvm.py
python3 -m pytest -p no:cacheprovider -q -rfE qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py
# Expected on the same host: zero new test failures (post-fix); output was 107 passed, 2 xfailed.
```

For `release4.3`, check out the exact second base, apply [`release4.3.patch`](release4.3.patch), and repeat the same temporary production-file swap and focused command. The AWS host recorded **six new failures before, zero after**: `main` pre `6 failed, 101 passed, 2 xfailed` → post `107 passed, 2 xfailed`; `release4.3` pre `6 failed, 83 passed, 1 skipped, 2 xfailed` → post `89 passed, 1 skipped, 2 xfailed`. Different environments can lack Qubes test dependencies; record such errors rather than counting them as a passing test.

## Recorded logs and incomplete gates

The focused [`main` pre](logs/main-prefix-focused-pytest.log) / [post](logs/main-postfix-focused-pytest.log) and [`release4.3` pre](logs/r43-prefix-focused-pytest.log) / [post](logs/r43-postfix-focused-pytest.log) logs are preserved verbatim. [`v3 notes`](logs/README.md) record the test isolation (private remote `/tmp` and `/var/tmp`), branch commits, and raw 20-run stability logs still held in the remote scratch. Full upstream suites **did not pass** on the Ubuntu test host: `main` 21 failures/65 errors and `release4.3` 25 failures/59 errors on both unchanged base and patched trees. These [base/post failure lists](logs/) are included only to make “no new failures” checkable, **not** to call the full suite green. Earlier non-isolated run logs were overwritten and are not offered as evidence.

**Remaining before approval (including a regression caught in adversarial review):**
1. **`expire=` timer lifecycle regression on unnamed DispVMs (must fix before upstream PR):** In `qubes/firewall.py:554-560`, `Firewall.save()` schedules `loop.call_later(expire_when.total_seconds(), self._expire_rules)` whenever a cloned rule has an active `expire=` timestamp and `not offline_mode`. Because `Firewall` has no `domain-remove-from-disk` cleanup hook, calling `self.firewall.save()` on a short-lived unnamed disposable (`auto_cleanup=True`) whose template carries an `expire=` rule leaves `_expire_rules()` pending after `remove_from_disk()` deletes `/var/lib/qubes/appvms/dispXXXX`, raising an unhandled `QubesException` (`FileNotFoundError`) in `qubesd`'s asyncio loop when the timer fires (and writing unnecessary `firewall.xml` files when `self.auto_cleanup and not self.template.has_firewall()`). Cancel pending `_expire_rules` handles on `domain-remove-from-disk` (and guard `_expire_rules()`) before submitting upstream.
2. Independent adversarial review from the unavailable Fable family; a clean package build in the supported Qubes/Fedora environment; a deployed patched `qubesd` test on fully updated Qubes OS 4.3.2; and HTTP/DNS packet capture showing the inherited blocking policy still enforced after restart. This patch addresses *newly created* disposables only; use the tested direct-save workaround in [WORKAROUNDS.md](../../../../advisories/WORKAROUNDS.md) until a real fix is installed.
