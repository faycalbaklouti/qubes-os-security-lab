# qubes-issues#11374: the steps of the issue, run as written

On the main branch of qubes-core-admin, two feature calls of the Admin API accept any unknown option after the feature name. This folder holds one run of the steps from [QubesOS/qubes-issues#11374](https://github.com/QubesOS/qubes-issues/issues/11374), made on 14 Dec 2026.

## What ran

The commands are the ones in the issue, in two fresh clones:

```sh
git clone https://github.com/QubesOS/qubes-core-admin
git clone https://github.com/QubesOS/qubes-core-qrexec
cd qubes-core-admin
git fetch origin pull/1017/head && git checkout FETCH_HEAD
git checkout origin/main -- qubes/api/admin.py
./run-tests qubes/tests/api_admin.py -k test_313_feature_checkwithtemplate_options
```

The git commands ran on the host. `./run-tests` ran in a Fedora 41 container that has the test dependencies of the repository (Python 3.13.9, pytest 8.3.4) and no network.

## Result

| `qubes/api/admin.py` taken from | `test_313_feature_checkwithtemplate_options` |
|---|---|
| `main` (a9419362) | fails with `AssertionError: ProtocolError not raised` |
| the fix branch of [QubesOS/qubes-core-admin#1017](https://github.com/QubesOS/qubes-core-admin/pull/1017) (fc22566c) | passes |

Revisions:

- qubes-core-admin, fix branch: fc22566c79dda2d4b018a840ba1472f38733bf3f
- qubes-core-admin, `main`: a9419362d5b9acfb72f855c8037f8d7323180505
- qubes-core-qrexec: af105736920a03d5ad1baa4c0406c67578404d20

## Not covered

This is a unit test. Nothing here ran on a Qubes OS system, and no qrexec policy was involved.

## Files

- `run.log`: the commands and their output. For the control run with the fix, only the last lines of the output were kept. Each test run starts with a few lines about package repositories: `run-tests` tries to install its dependencies first and has no network in the container.

Models used: finding by unknown, verification by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
