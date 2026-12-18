# QubesOS/qubes-core-admin#1017: CheckWithTemplate rejects unknown options (bare-metal test)

The Admin API method that reads a qube's feature or falls back to its template ignored unknown options after the feature name. On `main`, it returned the feature for `+bogus` or any other unknown option. With the PR head of 12 Dec 2026, qubesd refused those calls with `ProtocolError`, and calls without an option or with `+deferred` still answered. The test ran on bare-metal Qubes OS 4.3.2 with the whole `main` dom0 package, and the log is [raw/run-1017.log](raw/run-1017.log).

The pull request is still open on 18 Dec 2026, for QubesOS/qubes-issues#11374. Its description now links [the live test of the revision](../QubesOS__qubes-core-admin__1017-r2/README.md) instead of this page. This page tested an earlier head of the PR.

## Result

A management qube called `admin.vm.feature.CheckWithTemplate` on a target qube with each argument below. The target has the feature `e2e-l1-feat=on-vm`. In the table, `F` means `e2e-l1-feat`. The columns are main at `d6f47cb4` and the PR head `fc22566c`.

| Argument | `main` | PR head |
|---|---|---|
| `F` | `0` + `on-vm` | `0` + `on-vm` |
| `F+deferred` | `0` + `on-vm` | `0` + `on-vm` |
| `F+bogus` | `0` + `on-vm` (unknown option ignored) | `2`, refused |
| `F+deferred+x` | `0` + `on-vm` | `2`, refused |
| `F+` | `0` + `on-vm` | `2`, refused |

Each refusal is a `ProtocolError`. For `F+bogus` the message is "Invalid feature option".

qubesd logs the rejected calls as `failed call ... due to ProtocolError('Invalid feature option')`.

Regression, with both packages: `qvm-features` in dom0 reads the feature, and `qvm-ls` works. The target qube starts, runs a command and shuts down.

## What was run

Both were throwaway qubes based on `fedora-44-xfce`. A temporary policy line allowed the call, with the management qube first and the target second. It was in `/etc/qubes/policy.d/30-e2e-l1.policy`, which was removed after each run:

```text
admin.vm.feature.CheckWithTemplate * e2e-l1-mgmt e2e-l1-a allow target=dom0
```

The command in the management qube, with the argument from the table:

```text
qrexec-client-vm e2e-l1-a admin.vm.feature.CheckWithTemplate+<arg>
```

## What was tested

PR head `fc22566c79dda2d4b018a840ba1472f38733bf3f`, base `main`, tested on 12 Dec 2026 from 09:21 to 09:22 UTC. The `+deferred` option exists only on `main`, which is Qubes OS 4.4. So the whole `main` package `qubes-core-dom0` ran in dom0, built as RPMs. The "before" build is `main` at `d6f47cb4`, the merge base of the PR, and the "after" build is the PR head.

Before the `main` build was installed, the `qubes.xml` of this dom0 was loaded and saved offline, first by that build and then by 4.3.53. Both saves were identical, so switching back to 4.3.53 is safe.

| | |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2, Xen 4.19.6, 32 GiB |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| Stock packages | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0` 4.3.15 |
| Client | `python3-qubesadmin` and `qubes-core-admin-client` 4.3.36 |

Afterwards the signed `qubes-core-dom0-4.3.53-1.fc41` was installed again and qubesd restarted. `rpm -V qubes-core-dom0` reports only the mode difference of `/var/run/qubes` that was there before the run.

## Not covered

The `main` client that requests deferred template features with `+deferred` was not run. The test calls the changed Admin API method directly from a qube.

## Files

- [raw/run-1017.log](raw/run-1017.log): the complete log.
- [traces/](traces/): the same log split into the build, the setup, the run on `main`, the run with the PR and the restore.
- [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the traces per run and test summary for the PR.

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

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
