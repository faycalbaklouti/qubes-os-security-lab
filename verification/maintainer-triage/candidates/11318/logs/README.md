# v3 (2026-12-02): polish of the qubes-issues #11318 fix - in-tree unit tests only

NOT a live test. No tracker, lab VM, push or mail changes. Production code unchanged since v1
(identical domain-create-on-disk handler hunk on both branches).

Changes from v2 (test file only, both branches):
  - fixture sets app.default_template (removes the "Required property default_template" warning)
  - legacy backup test docstring/comment reworded without "before this fix"
  - release4.3 commit trailer now names the current main commit and says it is a backport
    (the v2 trailer named superseded main commit 2954c5f; v2 cherry-pick needed test-file conflict
    resolution, so "cherry picked" was not accurate)

Commits
  main        fix/security-hardening             1c845d6d7b13ca2b6e4171afa71e1704986d1fcf  (parent afb194637fe5)
  release4.3  fix/security-hardening-release4.3  9f684bba1647209446d4d43af63557f3fbe563db  (parent 16d5a733)
Patches (git apply --check clean on their base; secret scan clean)
  /srv/qubes-lab/runs/2026-12-02-maintainer-triage/dispvm-fix.patch             sha256 117a58efd853706dfbe9be9da03bc4b4dabe115dc157f591405ef3e90ee592d8
  /srv/qubes-lab/runs/2026-12-02-maintainer-triage/dispvm-fix-release4.3.patch  sha256 aa3e07f6f00cd077a85e11766efd610f128cce1eb05c255b1c9a872c4c105ada
Superseded: v1 2954c5f4 / 23ffd430, v2 4c34ec51 / 2176ff84 (not exported any more).

All runs in a private mount namespace (../../runcmd-isolated.sh): tmpfs /tmp and /var/tmp, run as ubuntu.
prefix = commit with qubes/vm/dispvm.py from the parent (new tests kept); base = parent commit.

Focused (qubes.tests.vm.dispvm, qubes.tests.vm.mix.dvmtemplate, qubes.tests.firewall):
  runner  python3 -m qubes.tests.run --no-kmsg <modules>      (*-focused-unittest.log)
          python3 -m pytest -p no:cacheprovider -q -rfE <files> (*-focused-pytest.log)
  main  base     unittest OK                    pytest 100 passed, 2 xfailed
  main  prefix   unittest FAILED (failures=6)   pytest 6 failed, 101 passed, 2 xfailed
  main  postfix  unittest OK                    pytest 107 passed, 2 xfailed
  r43   base     unittest OK (skipped=1)        pytest 82 passed, 1 skipped, 2 xfailed
  r43   prefix   unittest FAILED (failures=6)   pytest 6 failed, 83 passed, 1 skipped, 2 xfailed
  r43   postfix  unittest OK (skipped=1)        pytest 89 passed, 1 skipped, 2 xfailed
  The 6 prefix failures (both runners, both branches): TC_00_DispVM.test_000_from_appvm,
  TC_10_DispVMFirewall test_000_named_limited, test_001_named_empty, test_002_unnamed_limited,
  test_003_unnamed_empty, test_020_backup_includes_firewall.
  test_010_own_firewall_kept and test_021_legacy_backup_lacks_firewall pass on prefix too (by design).

Stability: stability-20x/{main,r43}-runNN.log, raw logs for 20 runs of TC_10 per branch: 20/20 OK each.

Full suite (python3 -m qubes.tests.run --no-kmsg qubes.tests), *-full.log / *.fails:
  main base     1211 tests  failures=21 errors=65
  main patched  1218 tests  failures=21 errors=65  identical FAIL/ERROR set to base
  r43  base     1037 tests  failures=25 errors=59
  r43  patched  1044 tests  failures=25 errors=59  identical FAIL/ERROR set to base
  Pre-existing failures come from this host (devices KeyError testclass, missing libqubes-pure.so.0,
  relaxng compile error, flaky storage_reflink copy_file_shrink0 on release4.3). The full suite does
  NOT pass; only "no new failures" is claimed.

Provenance caveats for earlier rounds:
  - v2: the first NON-isolated full run of the patched main tree was disturbed by another process on
    this host running qubes-core-admin tests on the same /tmp/qubes-test-* paths. Its log
    (logs/v2/main-patched-full.log) was overwritten by the isolated rerun, so that disturbed run is
    not independently verifiable; only the isolated reruns are recorded.
  - v2: logs/v2/main-tc10-stability-20x.log is only a summary ("20 OK"), without raw per-run logs.
    v3 replaces it with raw logs in stability-20x/.
  - v1 logs (logs/*.log) are non-isolated runs of superseded commits.
