# R1: review-response sweep, QubesOS core repos

Lane dir: /srv/qubes-lab/runs/completion-20261212/R1/ (aws). Resumed 2026-12-12 23:13Z after the OpenCode stop at 22:07Z;
finished 2026-12-13 00:20Z. All work by this session's model, claude-opus-5-5; no refusals, no other model involved.

## Result

58 PRs by faycalbaklouti in the 8 repos, read from the GitHub API at 2026-12-12T23:17:29Z
(`github-snapshot-20261212T2317Z.json`): 51 open and 7 closed since 2026-12-08. No open issues by us in this repo set.
One row per PR with class, evidence link and action: `sweep.md`.

| Class | Count | PRs |
|---|---|---|
| (a) maintainer asked for a change | 1 | qubes-core-admin-linux#254 |
| (b) unanswered question | 0 | |
| (c) CI failure caused by our change | 0 | |
| (d) merge conflict | 0 | (all 51 open PRs mergeable when read) |
| (e) rejected, closed or redirected | 3 | qubes-core-qrexec#260, qubes-core-agent-linux#706, qubes-core-qrexec#258 (all closed by us earlier; recorded only) |
| (f) nothing pending | 50 | |
| merged since 2026-12-08 | 4 | qubes-core-admin#1009, #1008, #1005, qubes-linux-utils#155 |

## (a) qubes-core-admin-linux#254: revision prepared, tested, queued

- Request: marmarek, 2026-12-12T17:53:53Z, https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7656897383
  (keyring of the enabled repos exported by qubes-dom0-update, verified and locked by qubes-receive-updates, removed after
  receiving). Re-read live at 2026-12-13T00:18Z (`evidence/pr254-live-recheck.txt`): no newer comment, head still fd8c338.
- Revision: commit bd41250882bd7213b620cf16d86a16117a1db14e on main f2120f6, replacing fd8c338 (`254/` holds the bundle,
  the patch and `push.md`). Maintainer-view review: `254/review-254.md`.
- Tested in a private nested Qubes OS 4.3.2 lab (aws3, KSM on at L0) with qubes-core-dom0-linux RPMs built from main and
  from the revision (`rpms/`, `logs/podman-r1*.log`, `proof/QubesOS__qubes-core-admin-linux__254-keyring/logs/built.txt`)
  plus stock 4.3.26. Raw logs: `lab/logs/`, copied to `proof/.../logs/`.

| The UpdateVM sends | stock 4.3.26 and main | revision |
|---|---|---|
| a Qubes-signed package while no update runs | accepted | refused: `No dom0 update in progress` |
| during an update, a devel-signed package | accepted, dnf downloads it as an upgrade | refused: `digests SIGNATURES NOT OK` |
| during an update, an unstable-signed package | accepted | refused; accepted with `--enablerepo=qubes-dom0-unstable` |
| during an update, 4 transfers at once | 4 unpackers, `FileNotFoundError` tracebacks | 1 unpacker, 3 x `Another update transfer is in progress` |

  Regression with the revision (real download script): download, install from the cache, `--check-only`
  (`e2e-revision.log`), `qubes-vm-update --targets dom0` (`e2e-revision-gui-path.log`), and the 4.3 updater GUI's two
  dom0 calls with a real tzdata update (`e2e-revision-gui-update.log`). Key selection checked in a Fedora 41 container
  (`build/test-export-repo-keys.log`). shellcheck/pyflakes: no new findings (`build/lint-254.log`). Not run: real hardware; the 4.4 progress-reporting path; release4.3 needs a manual merge.
- Proof (tracker): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64a5a151e906cba389b9a8b83fc2c156ae0b9aef/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md
  (first publish without the container check: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c91badedcd50ac02045e2658d730c252a577b7f5/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md)
- Planned texts: `254/pr-title.txt` (proposed suffix [sec:mid], was [bug:low]; for the priority judge),
  `254/pr-body.md` (new body, 39 KB with folded traces), `254/reply-254.md`.
- Manifest: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/R1-254-keyring-revision.json (kind pr-revision,
  not_before 2026-12-13T17:53:53Z).

## Why the red checks are not class (c)

- qubes-core-admin-client #540, #541, #543, #544, #545: only `checks:pylint` (W1508 in untouched
  `qubesadmin/tests/backup/backupcompatibility.py`, pylint 4.2 on main code) plus the allow-failure repro jobs; #542 is
  the fix and passes `checks:pylint` (`evidence/*checks_pylint*`).
- qubes-core-admin-client #546: `devel:prep:sources` could not resolve the GitLab registry CDN (`evidence/*546*`).
- qubes-core-qubesdb #88, #89: `r4.3:build:vm-win10` failed with QubesMemoryError starting the CI builder disposable
  (`evidence/*qubesdb*`).
- qubes-core-admin #1018 (base release4.3): Read the Docs fails on the missing `qubes-api` toctree page
  (`evidence/qubes-core-admin-1018-rtd-36592482.json`); merged #1005 on the same base had the same red check.
- codecov/project drops of 0.01-0.06% (qubes-core-admin) with codecov/patch green: #1020 by another author on the same
  base shows -0.05% (`evidence/codecov-other-authors.txt`).

## Not queued, on purpose

- qubes-core-agent-linux#703: valpackett's review body (2026-12-08) doubts the premise of a >2k-line program, with the
  aside "(we could fix them though maybe?)". All 11 inline comments got answers and code changes on 2026-12-09; the
  aside did not. It isn't a request, and an answer about other tools would need claims this lane didn't verify. Needs a
  decision from the orchestrator or the user if a reply is wanted.
- qubes-core-admin#999: CHANGES_REQUESTED (2026-12-11) stays until marmarek re-reviews; both points are in the head
  (`evidence/qubes-core-admin-999-head.diff`: `_expire_rules()` returns `(expired, nearest_expire)`,
  `on_domain_load_firewall()` always loads).
- qubes-core-admin#1006: ben-grande's review was answered and the split pushed on 2026-12-10/11; waiting.
- `Low priority` labels on qubes-linux-utils#156 and qubes-core-qrexec#257: not answered (skill 0b.2).

## Lab and state

- Predecessor state: an empty lane dir, the stale local `/tmp/opencode/R1/open.json` (replaced by the snapshot), no lab,
  builds or locks. No R1 items existed in the judge queue.
- Private lab r1 on aws3: booted 2026-12-12T23:30Z from base-20261212 (6 vCPU, 14 GiB); lab fix as in
  /srv/e2e/README.md (sys-net eth0 scatter-gather off). In-lab package changes: qubes-utils and qubes-utils-libs 4.3.20
  and python3-libdnf5 from current-testing (needed by the 4.4.1 builds; `lab/logs/deps-update.log`), then the builds
  under test. Destroyed 2026-12-13T00:10Z: `lab-teardown.log`.
- Public actions by this lane: two tracker pushes of the proof folder (c91bade, 64a5a15), logged in ACTIONS.md. Nothing
  posted on GitHub PRs/issues, mailing lists or Matrix.

## Follow-ups outside this lane

- `log_action.sh` hardcodes the date `2026-12-12`; this lane's entries at 00:10 and 00:14 UTC on 13 Dec read
  "2026-12-12 00:10/00:14 UTC" in ACTIONS.md.
- A first install attempt of the 4.4.1 builds failed on qubes-utils-libs >= 4.3.20 and python-libdnf5, which a plain
  4.3.2 dom0 lacks (`lab/logs/attempt1-install-failed/`; those runs exercised 4.3.26 again and are not used).
