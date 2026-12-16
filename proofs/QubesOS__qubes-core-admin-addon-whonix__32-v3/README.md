# QubesOS/qubes-core-admin-addon-whonix#32: end-to-end test, 16 Dec 2026

Whonix app qubes, disposables and StandaloneVMs can no longer read dom0's timezone from QubesDB once [PR #32](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32) sets the `anon-timezone` feature on Whonix templates. Without it, a Whonix app qube reads `America/New_York` from `/qubes-timezone`. I tested the fresh-install path, the qubesd restart path, inheritance, a template switch, the opt-out and the Kicksecure skip on a Qubes OS 4.3.2 dom0.

## What was installed

`main` requires `qubes-core-dom0 >= 4.4.1`, and Qubes OS 4.3.2 ships 4.3.53, so the test used the add-on version 4.3.2 actually ships (4.3.7) with and without the PR's patch. The patch applies unchanged to 4.3.7 and to `main` (`cc2b3689`). The three commits between them change the active-template lookup, the package dependency and the version. None of them touches the lines the patch changes.

| Build | RPM SHA-256 | installed `qubeswhonix/__init__.py` SHA-256 |
|---|---|---|
| Stock `qubes-core-admin-addon-whonix-4.3.7-1.fc41` (shipped) | `8f3de9cc...a75c69` | `f99d12da...a1bcad` (4.3.7 tag `a844012`) |
| `4.3.7-1.pr32.fc41`: 4.3.7 plus the PR #32 diff (head `94a3dc3d`, tree `a19caf6a`) | `6e7e8795...bf73f26` | `7a233c24...1d1352` (same as `git apply` of the PR diff on `a844012`) |

The 13 Dec record in [`../QubesOS__qubes-core-admin-addon-whonix__32/`](../QubesOS__qubes-core-admin-addon-whonix__32/README.md) used these same two RPMs. Its README says they were built from `cc2b3689` and `94a3dc3d`, but the installed file hashes show the 4.3.7 code. This page replaces that statement.

## Environment

Nested Qubes OS 4.3.2 dom0 under KVM: `xen-4.19.6-7.fc41`, kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`. The outer KVM host has KSM on for capacity. This is a functional test with no timing or memory measurements. The dom0 timezone was set to `America/New_York` for the test and set back to `UTC` afterwards.

Throwaway qubes: `r32-wst` (a clone of `whonix-workstation-18`), the app qube `r32-ws`, the disposable template `r32-dvm` and the StandaloneVM `r32-sa`, all based on it.

## Results

| Check | Stock 4.3.7 | 4.3.7 + PR #32 |
|---|---|---|
| Template feature after `systemctl restart qubesd` (domain-load) | `anon-timezone` unset | `anon-timezone=1` |
| Fresh install: flags removed, then `qvm-run --service r32-wst qubes.PostInstall`, no qubesd restart | `whonix-ws=1` comes back, `anon-timezone` unset | `whonix-ws=1`, `anon-timezone=1` |
| `qubesdb-read /qubes-timezone` in app qube `r32-ws` | `America/New_York`, rc 0 | `Failed to read /qubes-timezone`, rc 2 |
| Same in a disposable from `r32-dvm` | not run | rc 2 |
| StandaloneVM `r32-sa` created from the template | not run | own `anon-timezone=1`, rc 2 |
| `r32-ws` switched to `fedora-44-xfce`, then back | not run | Fedora: `America/New_York`, rc 0, `EST`; back on Whonix: rc 2 |
| Opt-out `qvm-features r32-wst anon-timezone ''`, then qubesd restart | not run | stays `''`; `r32-ws` reads `America/New_York` again |
| `kicksecure=1` on `r32-sa` (feature removed first), qubesd restart | not run | not set; set to `1` again once `kicksecure` is removed |

Whonix keeps its own clock in UTC either way: `date` in `r32-ws` printed UTC with both builds. `qvm-features r32-ws anon-timezone` prints nothing on the app qube, because the value sits on its template and is read through `check_with_template()`.

The Whonix-Gateway side was covered on 13 Dec with the same PR RPM: a `whonix-gateway-18` clone got `anon-timezone=1` after a qubesd restart, its app qube read rc 2, and Tor bootstrapped to 100% ([log](../QubesOS__qubes-core-admin-addon-whonix__32/logs/regressions-and-restore.log)).

Lint on the PR head (tree `a19caf6a`): pylint 4.2.0 with the repository's `.pylintrc` and `PYTHONPATH=test-packages` rated it 10.00/10, and `black -l80 --check` reported no changes. The repository has no unit tests.

Afterwards: the stock 4.3.7-1.fc41 RPM was reinstalled (`rpm -V` clean), dom0 was set back to `UTC`, all `r32-*` qubes were removed, and `sys-whonix` was left halted, as it was before.

## Not tested

- `qvm-template install` of a downloaded Whonix template. The run used `qubes.PostInstall` on a clone, which is the step `qvm-template install` runs after unpacking.
- The `main` branch build on Qubes OS 4.4.

## Files

- [`logs/full-run.log`](logs/full-run.log): the whole dom0 session, with commands, return codes and hashes.
- [`logs/lint.log`](logs/lint.log): pylint and black output on `94a3dc3d`.
- [`r32-e2e.sh`](r32-e2e.sh): the script that ran in dom0.

## Who did what

The bug was reported by emanruse, a Qubes user, in [QubesOS/qubes-issues#11308](https://github.com/QubesOS/qubes-issues/issues/11308). An earlier AI session wrote the patch on 10 Dec without recording its model. On 16 Dec the patch was derived again from the code and checked line by line. The result is the same, so the patch is unchanged.

Models used: Claude Opus 5.5 for the patch check, this run, lint, this page and the PR description. GPT 6.3 Astra for the plan, shape and prose reviews. Gemini 4 Carbon for the 13 Dec run.

Written with AI assistance: an AI wrote and checked the patch, ran both end-to-end tests and wrote this page, and every result above is copied from the logs.

<!-- models: QubesOS/qubes-core-admin-addon-whonix#32 -->
## Models used for each step of QubesOS/qubes-core-admin-addon-whonix#32

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | original 10 Dec patch by an earlier AI orchestrator session (model and transcript not recorded); re-derived identical and taken over by claude-opus-5-5 in lane RESUBMIT-V3-core-admin-addon-whonix (/srv/lanes/RESUBMIT-V3-core-admin-addon-whonix/out.jsonl) |
| text | claude-opus-5-5 (prose_writer.py clean context; disclosure line by this lane, claude-opus-5-5); proof README claude-opus-5-5 |
| review | openai/gpt-6.3-astra: plan round 1 (blocking, answered), shape round 2 (ship) on tree a19caf6a, prose round 3 (clean), openai/gpt-6.3-astra: prose round 2 under item -PR-32-body (clean) |
| tests | 16 Dec end-to-end run and lint: claude-opus-5-5 (this lane); 13 Dec run: google/gemini-4-carbon (lane L5b) |
<!-- /models: QubesOS/qubes-core-admin-addon-whonix#32 -->
