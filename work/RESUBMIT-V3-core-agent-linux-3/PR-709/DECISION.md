# QubesOS/qubes-core-agent-linux#709: decision

**Rewrite (same behaviour, every changed line written again), split into a fix commit and a test commit.**
Decided and written by Claude Opus 5.5 in lane RESUBMIT-V3-core-agent-linux-3 on 16 Dec 2026 (writer gate: Fable 5.2
constrained; this lane ran on Opus 5.5).

## Why a rewrite

The attribution record (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB) has no transcript for the session that wrote
the posted commit 594b7e6f (`patch: unknown`). Under the brief, code without a readable transcript is written again in
this lane, keeping the behaviour. The posted commit also put the test into the fix commit and carried a tool
`Co-authored-by` trailer.

## Owner note

1. Owner: `vm-systemd/mount-dirs.sh`; the reload is its own last line.
2. Existing pieces: `disable_persistent_home()` and `disable_persistent_usrlocal()` in `init/functions` only create
   flag files since 0a8274b; `ConditionPathExists=` in `home.mount` and `usr-local.mount` reads them when those units
   start, after `qubes-mount-dirs.service`. No other code needs the reload.
3. Siblings: `setup-minimal-vm` reloads for minimal net and USB qubes on its own; untouched.
4. Places changed: `mount-dirs.sh` line 50 only. `exit 0` stays: under sysvinit the previous command returns 1 and
   `vm-init.d/qubes-core-early` checks the exit status.

## The branch

| Commit | Content |
|---|---|
| 43222acd `mount-dirs: do not reload systemd configuration` | `under_systemd && systemctl daemon-reload \|\| exit 0` -> `exit 0` |
| 975371f6 `mount-dirs: add a test for the custom-persist path` | `qubesagent/test_mount_dirs.py` (new, 64 lines, 2 tests) and its `%files` line |

Tree 2ef9fb6adc65f0f519e533ba7a97f137c43d933f. Author and committer faycalbaklouti, unsigned, no trailers.

- `mount-dirs.sh` has the same git blob as in the posted head (62c58926e67f), and the spec line is the same. Only the
  test module is new code: 64 lines instead of 85, one setUp and two numbered tests in the style of `test_tools.py`.
- `git diff --shortstat` against main: posted head 3 files, 87 insertions, 1 deletion; this branch 3 files,
  66 insertions, 1 deletion.
- Duplication: `daemon-reload` in `vm-systemd/`: 1 on base, 0 on head.
- Packaging: the RPM lists each test module; Debian's `usr/lib/python3/dist-packages/qubesagent/*` and setup.py
  (used by the Makefile for Arch) cover the new file.

## Checks (ci-logs/)

- `./run-tests` and CI's shellcheck line in the Fedora 44 CI container (privileged, as w2b's run-ci.sh): main 35 OK,
  commit 1 35 OK, commit 2 37 OK; shellcheck 113 files clean on all three.
- Three arms (`arms-709.txt`): test on main: `test_00` FAIL; fix + test: OK; fix reverted: `test_00` FAIL.
  `test_01` passes in all three: it guards the kept `exit 0`.
- `style-check --kind commit-msg`: 0 failures; WARN `mount-dirs:` prefix not in the checker's list: the file's own
  history uses it (a89634aa "mount-dirs: bail out custom-persist for TemplateVMs").
- `style-check --kind shape`: 0 failures, 0 warnings (2 changed non-test lines, 45 test code lines).

## End-to-end proof

Not run again. The shipped behaviour is the posted head's: same `mount-dirs.sh` blob, same spec line; the rewritten
test module is installed but never run at boot. The 12 Dec bare-metal run (Qubes OS 4.3.2, the change cherry-picked
onto v4.3.48, RPMs in a Fedora 44 template clone, normal and custom-persist boots) still describes it: reload requests
during boot 1 -> 0 in both, `qubes-mount-dirs` success, unit states and mounts identical to stock. Not covered there:
Debian templates, a unit linked into /rw, boot time.

## For the judge

- Plan council round 1 (GPT 6.3 Astra) recommended withdrawing the PR: no user report, and the gain is one fewer
  manager reload per boot with no measured boot-time change. I prepared it as the user asked for every submitted
  PR; whether to keep it open is the orchestrator's decision.
- The reload exists only since R4.3.0 (91d312a); v4.2.0 had none. Units that a template links into /rw were loaded
  by this reload on 4.3 and are not loaded at boot without it, as on 4.2. The body says so.
