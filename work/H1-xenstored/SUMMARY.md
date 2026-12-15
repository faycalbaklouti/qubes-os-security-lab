# Lane H1: C xenstored bundle 03 split, and the mailed patches 04..08 and 11

Bundle 03 holds two real use-after-free fixes that a guest can reach. Everything else in it is dropped. The two fixes are now a two-patch RFC kit for xen-devel with security@xenproject.org on Cc. The mailed patches 04..08 and 11 don't depend on 03. Each applies and builds on plain `staging` by itself.

Nothing was sent. All work is on xen.git `staging` `fd1959f8f6f5` (2026-12-12).

## Verdicts for bundle 03

| Part | Bug on staging | Least privileged trigger | Verdict |
|---|---|---|---|
| `do_release()` uses `talloc_free()` on a connection a stubdomain references | yes | HVM guest with a stubdomain, via soft reset (upstream libxl) | public RFC, Cc security@ (kit patch 1) |
| `domain_conn_reset()` leaves `conn->in` dangling | yes | alone: dom0. With the bug above: the same guest | public RFC, Cc security@ (kit patch 2) |
| `do_check_domain()` rewrite | no (mode 5 passes) | n/a | drop |
| retarget in `do_set_target()` | no (mode 7 passes) | dom0 | drop |
| target cycle in `do_set_target()` | yes, leak (mode 8) | dom0 only | drop |
| delayed requests on an ignored connection | yes (mode 9) | guest, during an admin live update | drop: no effect beyond its own connection |
| `lu_abort_for_conn()` | no | dom0 | drop |
| `memcpy(NULL, 0)` guards | UB only | anyone | drop: no effect |
| `fd >= 0` guards | only needed by 03's design | n/a | drop |

## Harness results

The harness links the real `tools/xenstored/*.c` with ASan/UBSan and mocks only the Xen libraries. Columns: staging, staging + patch 1, staging + patch 2, the whole kit, and the old bundle 03.

| Mode | staging | +1 | +2 | kit | 03 |
|---|---|---|---|---|---|
| 1 soft reset with stubdom, guest writes | UAF write | pass | pass | pass | pass |
| 2 dom0 re-introduces a live domain | UAF write | UAF write | pass | pass | pass |
| 3 release, guest dies, stubdom request | UAF read | pass | UAF read | pass | pass |
| 4 release really frees the connection | fail | pass | fail | pass | fail (by design) |
| 5 guest dies before stubdom (control) | pass | pass | pass | pass | pass |
| 8 dom0 target cycle | leak | leak | leak | leak | pass |
| 9 delayed request on ignored connection | fail | fail | fail | fail | pass |

Mode 7 (dom0 retarget) passes everywhere. Evidence tier: harness, plus source reading for the libxl side (guest soft reset, then `XS_RELEASE`, then `XS_INTRODUCE`). No end-to-end soft reset was run on a Xen host. On Qubes 4.3, Qubes' libxl patches make the soft reset fail before `XS_INTRODUCE`. That comes from an earlier source-level check, not a live test.

Builds: `tools/xenstored` with the normal tools flags (configure, tools/libs, then `debug=y` and `debug=n`, `-Werror`), gcc 13.3.0, x86_64. Pre-fix and post-fix both build.

## Mailed patches 04..08 and 11

Each one passes `git am --3way` on a clean `staging` worktree by itself, and the touched tool builds. They also apply on top of the new kit. None uses anything from 03, so no dependency follow-up is needed.

Two of those threads, 05 (watch-event stall: any guest freezes xenstored for every domain) and 08 (XSA-514 pad: any guest breaks the next live update, in 4.22.1 and staging), went out without security@ on Cc. Xen's triage rules would class both as security issues. Short Cc follow-ups are drafted but not sent.

## Outputs (AWS `/srv/qubes-lab/runs/completion-20261212/H1-xenstored/`)

- `kits/01-xenstored-release-stubdom-uaf/` has the cover letter and patches 1 and 2. They have no `Signed-off-by:`, have a takeover note and AI-assistance note below `---`, and Cc the maintainers and security@.
- `publish/xenstored-release-stubdom-reference.md`, `publish/xenstored-conn-reset-dangling-in.md`, `publish/xenstored-bundle-03-parts-not-sent.md`
- `followups/05-watch-stall-cc-security.txt`, `followups/08-xsa514-pad-cc-security.txt`
- `harness/` has `build.sh`, `stubs.c`, `core_wrap.c`, `test.c`, `run-harness.sh` and `logs/` (`matrix.txt` plus one log per variant and mode).
- `build/` has the build logs, `am-check.log` and `sent-vs-tracker.txt`.
- `verdicts.json`
- The worktrees `xen` (pristine staging), `xen-post` (kit branch `h1/xenstored-split`) and `xen-am` belong to this lane and can be removed with `git worktree remove`.

## Caveats

The cover letter says the analysis has been public since 2 December 2026, based on the tracker commit date of advisory 26. The orchestrator should check that against when it was pushed. The mailed xenconsoled file (11) wasn't found on disk, and lore's bot check blocked fetching it. The tracker copy was tested instead, and the ledger says the two are the same. The tracker's advisory 26 and advisory 60 still describe 03 as one bundle. They should point to the kit and to the publish notes.

## Send gate (added after the 2026-12-12 end-to-end rule)

The kit is ready but **on hold**. The new rule requires an end-to-end proof before any mailed patch goes out, and this lane has only harness evidence.

The run that would satisfy it:

1. Build upstream Xen `staging` with C xenstored and a Linux stubdomain.
2. Boot it nested in a throwaway KVM VM on AWS.
3. Start an HVM guest with `device_model_stubdomain_override=1`.
4. Have the guest leave a partial xenstore request, call `SHUTDOWN_soft_reset`, and write to its ring after the soft reset.
5. Run xenstored under ASan, or watch for a crash, before and after the kit.
6. Normal-use checks: create and destroy the guest, and do a soft reset without a stubdomain.

The Qubes lab can't stand in for this, because Qubes libxl stops the soft reset before `XS_INTRODUCE`.

The 05 and 08 Cc follow-ups don't add a new patch, so the rule doesn't block them.
