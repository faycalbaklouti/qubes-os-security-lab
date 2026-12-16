# QubesOS/qubes-core-admin#1017: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1017 ("api/admin: reject unknown +options on CheckWithTemplate"),
head `fc22566c79dda2d4b018a840ba1472f38733bf3f`, base `main`. Tested 2026-12-12 09:21-09:22 UTC.

Evidence tier: live, bare metal. The `+deferred` option exists only on `main` (4.4), so the test runs the whole
`main` qubes-core-dom0 package on a Qubes OS 4.3.2 dom0: before = `main` at `d6f47cb4` (the PR's merge base),
after = the PR head, both built as RPMs. Before installing `main`, `qubes.xml` from this dom0 was loaded and saved
by `main` and then by 4.3.53 offline; both saves were identical, so switching back to 4.3.53 is safe.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run

A throwaway management qube `e2e-l1-mgmt` calls `admin.vm.feature.CheckWithTemplate` on another throwaway qube
through qrexec, allowed by a temporary policy line
`admin.vm.feature.CheckWithTemplate * e2e-l1-mgmt e2e-l1-a allow target=dom0`
(file `/etc/qubes/policy.d/30-e2e-l1.policy`, removed after each arm). The target has feature `e2e-l1-feat=on-vm`.
Command in the management qube: `qrexec-client-vm e2e-l1-a admin.vm.feature.CheckWithTemplate+<arg>`.

| argument | main `d6f47cb4` | PR head `fc22566c` |
|---|---|---|
| `e2e-l1-feat` | `0` + `on-vm` | `0` + `on-vm` |
| `e2e-l1-feat+deferred` | `0` + `on-vm` | `0` + `on-vm` |
| `e2e-l1-feat+bogus` | `0` + `on-vm` (unknown option ignored) | `2` `ProtocolError` "Invalid feature option" |
| `e2e-l1-feat+deferred+x` | `0` + `on-vm` | `2` `ProtocolError` |
| `e2e-l1-feat+` | `0` + `on-vm` | `2` `ProtocolError` |

qubesd logs the rejected calls as `failed call ... due to ProtocolError('Invalid feature option')`.

Regression (both arms): `qvm-features` from dom0 reads the feature, `qvm-ls` works, `e2e-l1-a` starts, runs a
command and shuts down.

Restore: the signed `qubes-core-dom0-4.3.53-1.fc41` was reinstalled, qubesd restarted, `rpm -V qubes-core-dom0`
reports only the `/var/run/qubes` mode difference that was there before the run.

## Not covered

The real caller of `+deferred` (`main`'s client code paths that ask for deferred template features) was not run;
the test calls the Admin API method directly from a qube, which is the path the PR changes.

Files: `raw/run-1017.log` (complete log), `traces.md` (the same, split per run, ready for the PR body).

<!-- models: QubesOS/qubes-issues#11374 -->
## Models used for each step of QubesOS/qubes-issues#11374

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no session record of the finder) |
| verification | Claude Opus 5.5 (unit tests and the bare-metal run with main packages, 12 Dec) |
| review | unknown (earlier, no pre-posting review recorded); this rework: plan and prose council by GPT 6.3 Astra (rounds 1 and 2) |
| text | Claude Opus 5.5 (prose_writer.py clean-context writer, then lane edits by Claude Opus 5.5), cuts by GPT 6.3 Astra; earlier versions Claude Opus 5.5 and Gemini 4 Neon |
| kind judgement | sweep GPT 6.3 Astra and Gemini 4 Neon; cross-family check Claude Opus 5.5 (SEC-KIND-XFAM: stays bug) |
<!-- /models: QubesOS/qubes-issues#11374 -->
